import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:race_server/race_server.dart';
import 'package:test/test.dart';

class TestPlayer {
  TestPlayer(this.socket) {
    socket.listen((text) {
      messages.add(jsonDecode(text as String) as Map<String, dynamic>);
      _changes.add(null);
    });
  }

  static Future<TestPlayer> connect(RaceServer server) async =>
      TestPlayer(await WebSocket.connect('ws://127.0.0.1:${server.port}'));

  final WebSocket socket;
  final List<Map<String, dynamic>> messages = [];
  final StreamController<void> _changes = StreamController.broadcast();

  void send(Map<String, Object?> data) => socket.add(jsonEncode(data));

  Future<Map<String, dynamic>> wait(
    String type, [
    bool Function(Map<String, dynamic>)? where,
  ]) async {
    while (true) {
      for (final message in messages) {
        if (message['type'] == type && (where?.call(message) ?? true)) {
          messages.remove(message);
          return message;
        }
      }
      await _changes.stream.first.timeout(const Duration(seconds: 3));
    }
  }
}

void main() {
  late RaceServer server;
  late TestPlayer ali;
  late TestPlayer sara;

  setUp(() async {
    server = await RaceServer.start(
      InternetAddress.loopbackIPv4,
      0,
      rejoinTime: const Duration(milliseconds: 400),
    );
    ali = await TestPlayer.connect(server);
    sara = await TestPlayer.connect(server);
  });

  tearDown(() => server.stop());

  Future<Map<String, dynamic>> enterRoom() async {
    ali.send({'type': 'create', 'name': 'Ali', 'stage': 'ice'});
    final room = await ali.wait('joined');
    sara.send({'type': 'join', 'code': room['code'], 'name': 'Sara'});
    return sara.wait('joined');
  }

  Future<void> startRace() async {
    ali.send({'type': 'ready', 'value': true});
    sara.send({'type': 'ready', 'value': true});
    await ali.wait('start');
    await sara.wait('start');
  }

  test('two players race and get the same result', () async {
    final joined = await enterRoom();
    expect(joined['stage'], 'ice');
    await startRace();

    ali.send({'type': 'state', 'x': 12.5, 'y': 1, 'a': 0.1});
    expect((await sara.wait('state'))['x'], 12.5);

    ali.send({'type': 'done', 'finished': false, 'time': 20, 'distance': 300});
    sara.send({'type': 'done', 'finished': true, 'time': 41, 'distance': 650});
    final first = await ali.wait('results');
    final second = await sara.wait('results');
    expect(first, second);
    expect((first['players'] as List).first['name'], 'Sara');
  });

  test('race does not start until everyone is ready', () async {
    await enterRoom();
    ali.send({'type': 'ready', 'value': true});
    await ali.wait(
      'players',
      (m) => (m['players'] as List)[0]['ready'] == true,
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(ali.messages.where((m) => m['type'] == 'start'), isEmpty);
  });

  test('wrong code and started race are refused', () async {
    ali.send({'type': 'join', 'code': '1', 'name': 'Ali'});
    expect((await ali.wait('error'))['reason'], 'notFound');
    final room = await enterRoom();
    await startRace();
    final late = await TestPlayer.connect(server);
    late.send({'type': 'join', 'code': room['code'], 'name': 'Late'});
    expect((await late.wait('error'))['reason'], 'started');
  });

  test('a lost player can come back to the race', () async {
    final joined = await enterRoom();
    await startRace();
    await sara.socket.close();
    await ali.wait(
      'players',
      (m) => (m['players'] as List).last['online'] == false,
    );

    final back = await TestPlayer.connect(server);
    back.send({
      'type': 'rejoin',
      'code': joined['code'],
      'token': joined['token'],
    });
    expect((await back.wait('joined'))['id'], joined['id']);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    back.send({'type': 'state', 'x': 99, 'y': 0, 'a': 0});
    expect((await ali.wait('state'))['x'], 99);
  });

  test('a player who does not come back is removed', () async {
    await enterRoom();
    await startRace();
    ali.send({'type': 'done', 'finished': true, 'time': 50, 'distance': 650});
    await sara.socket.close();
    final result = await ali.wait('results');
    expect(result['players'], hasLength(1));
  });

  test('bad messages do not break the room', () async {
    await enterRoom();
    ali.socket.add('not json');
    ali.send({'type': 'state', 'x': 'far'});
    await startRace();
  });

  test('empty rooms are deleted', () async {
    await enterRoom();
    ali.send({'type': 'leave'});
    sara.send({'type': 'leave'});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(server.roomCount, 0);
  });
}
