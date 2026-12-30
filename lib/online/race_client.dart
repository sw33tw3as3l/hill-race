import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../game/ghost.dart';
import '../game/models/stage.dart';
import '../game/models/vehicle.dart';

enum OnlineStatus {
  offline,
  connecting,
  lobby,
  countdown,
  racing,
  reconnecting,
}

enum OnlineError { unreachable, notFound, started, full, lost }

class OnlineResult {
  const OnlineResult(this.finished, this.time, this.distance);

  final bool finished;
  final double time;
  final double distance;
}

class OnlinePlayer {
  OnlinePlayer.fromJson(Map<String, dynamic> data)
    : id = data['id'] as int,
      name = data['name'] as String,
      vehicle =
          VehicleId.values.asNameMap()[data['vehicle']] ?? VehicleId.offroad,
      paint = data['paint'] as int,
      ready = data['ready'] as bool,
      online = data['online'] as bool,
      result = _resultFrom(data['result']);

  final int id;
  final String name;
  final VehicleId vehicle;
  final int paint;
  final bool ready;
  final bool online;
  final OnlineResult? result;

  static OnlineResult? _resultFrom(Object? data) => data is Map
      ? OnlineResult(
          data['finished'] as bool,
          (data['time'] as num).toDouble(),
          (data['distance'] as num).toDouble(),
        )
      : null;
}

/// The connection of this phone to a race room.
class RaceClient extends ChangeNotifier {
  RaceClient({this.retryDelay = const Duration(seconds: 1)});

  static const _connectTimeout = Duration(seconds: 6);
  static const _maxRetries = 8;

  final Duration retryDelay;

  OnlineStatus status = OnlineStatus.offline;
  OnlineError? error;
  String code = '';
  int myId = 0;
  StageId stage = StageId.hills;
  List<OnlinePlayer> players = [];

  /// Final order of the last race, or null before the first result.
  List<OnlinePlayer>? results;

  /// Last known position of the other cars.
  final Map<int, CarPose> poses = {};

  WebSocket? _socket;
  Uri? _address;
  String _token = '';
  Timer? _startTimer;
  bool _closed = false;
  Map<String, Object?>? _unsentResult;

  OnlinePlayer? get me {
    for (final player in players) {
      if (player.id == myId) return player;
    }
    return null;
  }

  Iterable<OnlinePlayer> get rivals => players.where((p) => p.id != myId);

  Future<void> createRoom(
    Uri server, {
    required String name,
    required VehicleId vehicle,
    required int paint,
    required StageId stage,
  }) => _open(server, {
    'type': 'create',
    'name': name,
    'vehicle': vehicle.name,
    'paint': paint,
    'stage': stage.name,
  });

  Future<void> joinRoom(
    Uri server,
    String code, {
    required String name,
    required VehicleId vehicle,
    required int paint,
  }) => _open(server, {
    'type': 'join',
    'code': code,
    'name': name,
    'vehicle': vehicle.name,
    'paint': paint,
  });

  void setReady(bool value) => _send({'type': 'ready', 'value': value});

  void sendPose(CarPose pose) =>
      _send({'type': 'state', 'x': pose.x, 'y': pose.y, 'a': pose.angle});

  void sendResult(OnlineResult result) {
    final message = {
      'type': 'done',
      'finished': result.finished,
      'time': result.time,
      'distance': result.distance,
    };
    // Kept until the server answers, because the connection may be lost now.
    _unsentResult = message;
    _send(message);
  }

  void leave() {
    _send({'type': 'leave'});
    _close();
  }

  Future<void> _open(Uri server, Map<String, Object?> hello) async {
    if (status != OnlineStatus.offline) return;
    _address = server;
    error = null;
    results = null;
    _setStatus(OnlineStatus.connecting);
    if (!await _connect(hello)) {
      _close(OnlineError.unreachable);
    }
  }

  Future<bool> _connect(Map<String, Object?> hello) async {
    try {
      final pending = WebSocket.connect('$_address');
      final socket = await pending.timeout(
        _connectTimeout,
        onTimeout: () {
          pending.then((late) => late.close(), onError: (_) {});
          throw TimeoutException('connect');
        },
      );
      if (_closed || status == OnlineStatus.offline) {
        await socket.close();
        return true;
      }
      socket.pingInterval = const Duration(seconds: 5);
      _socket = socket;
      socket.listen(
        (message) {
          // A message can still arrive after this phone left the room.
          if (socket == _socket) _onMessage(message as String);
        },
        onDone: () => _onLost(socket),
        onError: (_) {},
      );
      _send(hello);
      return true;
    } on Exception {
      return false;
    }
  }

  void _onMessage(String text) {
    final data = jsonDecode(text) as Map<String, dynamic>;
    switch (data['type']) {
      case 'joined':
        code = data['code'] as String;
        myId = data['id'] as int;
        _token = data['token'] as String;
        stage = StageId.values.asNameMap()[data['stage']] ?? StageId.hills;
        if (status == OnlineStatus.reconnecting) {
          status = OnlineStatus.racing;
          if (_unsentResult != null) _send(_unsentResult!);
        } else {
          status = OnlineStatus.lobby;
        }
      case 'players':
        players = _playersFrom(data);
        if (me?.result != null) _unsentResult = null;
      case 'start':
        results = null;
        poses.clear();
        status = OnlineStatus.countdown;
        _startTimer = Timer(Duration(milliseconds: data['delay'] as int), () {
          if (status == OnlineStatus.countdown) {
            _setStatus(OnlineStatus.racing);
          }
        });
      case 'state':
        poses[data['id'] as int] = CarPose(
          (data['x'] as num).toDouble(),
          (data['y'] as num).toDouble(),
          (data['a'] as num).toDouble(),
        );
        // The game reads poses in every frame, so no rebuild is needed.
        return;
      case 'results':
        results = _playersFrom(data);
        _unsentResult = null;
        status = OnlineStatus.lobby;
      case 'error':
        _close(
          OnlineError.values.asNameMap()[data['reason']] ?? OnlineError.lost,
        );
        return;
    }
    notifyListeners();
  }

  static List<OnlinePlayer> _playersFrom(Map<String, dynamic> data) => [
    for (final player in data['players'] as List)
      OnlinePlayer.fromJson(player as Map<String, dynamic>),
  ];

  Future<void> _onLost(WebSocket socket) async {
    if (socket != _socket || status == OnlineStatus.offline) return;
    _socket = null;
    _startTimer?.cancel();
    final inRace =
        status == OnlineStatus.racing || status == OnlineStatus.countdown;
    if (!inRace) {
      _close(OnlineError.lost);
      return;
    }
    _setStatus(OnlineStatus.reconnecting);
    for (var i = 0; i < _maxRetries; i++) {
      await Future<void>.delayed(retryDelay);
      if (status != OnlineStatus.reconnecting) return;
      if (await _connect({'type': 'rejoin', 'code': code, 'token': _token})) {
        return;
      }
    }
    if (status == OnlineStatus.reconnecting) _close(OnlineError.lost);
  }

  void _send(Map<String, Object?> data) {
    if (_socket?.readyState == WebSocket.open) _socket!.add(jsonEncode(data));
  }

  void _setStatus(OnlineStatus value) {
    status = value;
    if (!_closed) notifyListeners();
  }

  void _close([OnlineError? reason]) {
    _startTimer?.cancel();
    final socket = _socket;
    _socket = null;
    socket?.close();
    players = [];
    poses.clear();
    _unsentResult = null;
    error = reason;
    _setStatus(OnlineStatus.offline);
  }

  @override
  void dispose() {
    _closed = true;
    leave();
    super.dispose();
  }
}
