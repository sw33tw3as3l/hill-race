import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// Keeps race rooms and passes messages between the players of a room.
///
/// The phone app also uses this class to host a race on the local network.
class RaceServer {
  RaceServer._(this._http, this.rejoinTime) {
    _http.listen(_onRequest);
  }

  static Future<RaceServer> start(
    InternetAddress address,
    int port, {
    Duration rejoinTime = const Duration(seconds: 12),
  }) async => RaceServer._(await HttpServer.bind(address, port), rejoinTime);

  static const maxPlayers = 4;
  static const _maxMessageLength = 2000;

  final HttpServer _http;

  /// How long a lost player can come back to the same race.
  final Duration rejoinTime;
  final Map<String, _Room> _rooms = {};
  final Random _random = Random.secure();

  int get port => _http.port;
  int get roomCount => _rooms.length;

  Future<void> stop() async {
    for (final room in _rooms.values.toList()) {
      room.close();
    }
    _rooms.clear();
    await _http.close(force: true);
  }

  Future<void> _onRequest(HttpRequest request) async {
    if (!WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.write('ok');
      await request.response.close();
      return;
    }
    final socket = await WebSocketTransformer.upgrade(request);
    // A phone that disappears without closing is noticed by the ping.
    socket.pingInterval = const Duration(seconds: 5);
    _Player? player;
    socket.listen(
      (message) {
        final data = _parse(message);
        if (data == null) return;
        if (player == null) {
          player = _enter(socket, data);
        } else {
          player!.room.onMessage(player!, data);
        }
      },
      onDone: () => player?.room.onLost(player!, socket),
      onError: (_) {},
    );
  }

  Map<String, dynamic>? _parse(Object? message) {
    if (message is! String || message.length > _maxMessageLength) return null;
    try {
      final data = jsonDecode(message);
      return data is Map<String, dynamic> ? data : null;
    } on FormatException {
      return null;
    }
  }

  _Player? _enter(WebSocket socket, Map<String, dynamic> data) {
    switch (data['type']) {
      case 'create':
        final room = _Room(this, _newCode(), '${data['stage']}');
        _rooms[room.code] = room;
        return room.add(socket, data, _newToken());
      case 'join':
        final room = _rooms['${data['code']}'];
        if (room == null) return _refuse(socket, 'notFound');
        if (room.isRacing) return _refuse(socket, 'started');
        if (room.players.length >= maxPlayers) return _refuse(socket, 'full');
        return room.add(socket, data, _newToken());
      case 'rejoin':
        final player = _rooms['${data['code']}']?.rejoin(
          socket,
          '${data['token']}',
        );
        return player ?? _refuse(socket, 'notFound');
    }
    return null;
  }

  _Player? _refuse(WebSocket socket, String reason) {
    socket.add(jsonEncode({'type': 'error', 'reason': reason}));
    return null;
  }

  String _newCode() {
    while (true) {
      final code = '${1000 + _random.nextInt(9000)}';
      if (!_rooms.containsKey(code)) return code;
    }
  }

  String _newToken() => List.generate(
    4,
    (_) => _random.nextInt(1 << 30).toRadixString(36),
  ).join();
}

class _Player {
  _Player(
    this.room,
    this.id,
    this.token,
    this.socket,
    Map<String, dynamic> data,
  ) : name = _shortName(data['name']),
      vehicle = '${data['vehicle']}',
      paint = data['paint'] is int ? data['paint'] as int : 0;

  final _Room room;
  final int id;
  final String token;
  final String name;
  final String vehicle;
  final int paint;
  WebSocket? socket;
  Timer? lostTimer;
  bool ready = false;
  Map<String, Object?>? result;

  static String _shortName(Object? value) {
    final name = '${value ?? ''}'.trim();
    return name.length > 16 ? name.substring(0, 16) : name;
  }

  void send(Map<String, Object?> data) {
    // The socket can already be closing before the room hears about it.
    if (socket?.readyState == WebSocket.open) socket!.add(jsonEncode(data));
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'vehicle': vehicle,
    'paint': paint,
    'ready': ready,
    'online': socket != null,
    'result': result,
  };
}

class _Room {
  _Room(this.server, this.code, this.stage);

  static const startDelay = Duration(seconds: 3);

  /// Slow players do not keep the winner waiting forever.
  static const maxWaitAfterFinish = Duration(seconds: 60);

  final RaceServer server;
  final String code;
  final String stage;
  final List<_Player> players = [];
  bool isRacing = false;
  int _nextId = 1;
  Timer? _finishTimer;

  _Player add(WebSocket socket, Map<String, dynamic> data, String token) {
    final player = _Player(this, _nextId++, token, socket, data);
    players.add(player);
    player.send({
      'type': 'joined',
      'code': code,
      'id': player.id,
      'token': token,
      'stage': stage,
    });
    _sendPlayers();
    return player;
  }

  _Player? rejoin(WebSocket socket, String token) {
    for (final player in players) {
      if (player.token != token) continue;
      player.lostTimer?.cancel();
      final old = player.socket;
      player.socket = socket;
      old?.close();
      player.send({
        'type': 'joined',
        'code': code,
        'id': player.id,
        'token': token,
        'stage': stage,
      });
      _sendPlayers();
      return player;
    }
    return null;
  }

  void onMessage(_Player player, Map<String, dynamic> data) {
    if (!players.contains(player)) return;
    switch (data['type']) {
      case 'ready':
        if (isRacing) return;
        player.ready = data['value'] == true;
        _sendPlayers();
        _startWhenReady();
      case 'state':
        if (!isRacing || player.result != null) return;
        final x = data['x'], y = data['y'], angle = data['a'];
        if (x is! num || y is! num || angle is! num) return;
        _sendAll({
          'type': 'state',
          'id': player.id,
          'x': x,
          'y': y,
          'a': angle,
        }, except: player);
      case 'done':
        final time = data['time'], distance = data['distance'];
        if (!isRacing || player.result != null) return;
        if (time is! num || distance is! num) return;
        player.result = {
          'finished': data['finished'] == true,
          'time': time,
          'distance': distance,
        };
        _finishTimer ??= Timer(maxWaitAfterFinish, _finish);
        _sendPlayers();
        _finishWhenDone();
      case 'leave':
        remove(player);
    }
  }

  void onLost(_Player player, WebSocket socket) {
    // The player may already be back with a new connection.
    if (player.socket != socket || !players.contains(player)) return;
    player.socket = null;
    _sendPlayers();
    player.lostTimer = Timer(server.rejoinTime, () => remove(player));
  }

  void remove(_Player player) {
    if (!players.remove(player)) return;
    player.lostTimer?.cancel();
    player.socket?.close();
    if (players.isEmpty) {
      _finishTimer?.cancel();
      server._rooms.remove(code);
      return;
    }
    _sendPlayers();
    if (isRacing) {
      _finishWhenDone();
    } else {
      _startWhenReady();
    }
  }

  void _startWhenReady() {
    if (players.length < 2 || players.any((p) => !p.ready)) return;
    isRacing = true;
    for (final player in players) {
      player.result = null;
    }
    _sendAll({'type': 'start', 'delay': startDelay.inMilliseconds});
  }

  void _finishWhenDone() {
    if (players.every((p) => p.result != null)) _finish();
  }

  void _finish() {
    if (!isRacing) return;
    isRacing = false;
    _finishTimer?.cancel();
    _finishTimer = null;
    final order = [...players]..sort(_compare);
    for (final player in players) {
      player.ready = false;
    }
    _sendAll({
      'type': 'results',
      'players': [for (final player in order) player.toJson()],
    });
    _sendPlayers();
  }

  /// Finished players come first by time, then the others by distance.
  static int _compare(_Player a, _Player b) {
    final first = a.result, second = b.result;
    if (first == null || second == null) {
      return (first == null ? 1 : 0) - (second == null ? 1 : 0);
    }
    if (first['finished'] != second['finished']) {
      return first['finished'] == true ? -1 : 1;
    }
    if (first['finished'] == true) {
      return (first['time'] as num).compareTo(second['time'] as num);
    }
    return (second['distance'] as num).compareTo(first['distance'] as num);
  }

  void _sendPlayers() => _sendAll({
    'type': 'players',
    'players': [for (final player in players) player.toJson()],
  });

  void _sendAll(Map<String, Object?> data, {_Player? except}) {
    for (final player in players) {
      if (player != except) player.send(data);
    }
  }

  void close() {
    _finishTimer?.cancel();
    final all = [...players];
    players.clear();
    for (final player in all) {
      player.lostTimer?.cancel();
      player.socket?.close();
    }
  }
}
