import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hill_race/game/ghost.dart';
import 'package:hill_race/game/models/stage.dart';
import 'package:hill_race/game/models/vehicle.dart';
import 'package:hill_race/online/race_client.dart';
import 'package:race_server/race_server.dart';

Future<void> until(bool Function() check) async {
  for (var i = 0; i < 600; i++) {
    if (check()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('waited too long');
}

/// Stands between a phone and the server, so a test can cut the connection.
class CuttableLine {
  CuttableLine._(this._listener, this._serverPort) {
    _listener.listen(_connect);
  }

  static Future<CuttableLine> open(int serverPort) async => CuttableLine._(
    await ServerSocket.bind(InternetAddress.loopbackIPv4, 0),
    serverPort,
  );

  final ServerSocket _listener;
  final int _serverPort;
  final List<Socket> _sockets = [];

  Uri get address => Uri.parse('ws://127.0.0.1:${_listener.port}');

  Future<void> _connect(Socket phone) async {
    final server = await Socket.connect('127.0.0.1', _serverPort);
    _sockets.addAll([phone, server]);
    phone.listen(server.add, onDone: server.destroy, onError: (_) {});
    server.listen(phone.add, onDone: phone.destroy, onError: (_) {});
  }

  void cut() {
    for (final socket in _sockets) {
      socket.destroy();
    }
    _sockets.clear();
  }

  Future<void> close() async {
    cut();
    await _listener.close();
  }
}

void main() {
  late RaceServer server;
  late RaceClient host;
  late RaceClient guest;
  late Uri address;

  setUp(() async {
    server = await RaceServer.start(InternetAddress.loopbackIPv4, 0);
    address = Uri.parse('ws://127.0.0.1:${server.port}');
    host = RaceClient(retryDelay: const Duration(milliseconds: 50));
    guest = RaceClient(retryDelay: const Duration(milliseconds: 50));
  });

  tearDown(() async {
    host.dispose();
    guest.dispose();
    await server.stop();
  });

  test('two phones race from the lobby to the shared result', () async {
    await host.createRoom(
      address,
      name: 'Ali',
      vehicle: VehicleId.racer,
      paint: 1,
      stage: StageId.swamp,
    );
    await until(() => host.status == OnlineStatus.lobby);
    await guest.joinRoom(
      address,
      host.code,
      name: 'Sara',
      vehicle: VehicleId.rover,
      paint: 2,
    );
    await until(() => host.players.length == 2 && guest.players.length == 2);
    expect(guest.stage, StageId.swamp);
    expect(guest.rivals.single.vehicle, VehicleId.racer);

    host.setReady(true);
    guest.setReady(true);
    await until(() => host.status == OnlineStatus.racing);
    await until(() => guest.status == OnlineStatus.racing);

    host.sendPose(const CarPose(40, 2, 0.1));
    await until(() => guest.poses[host.myId]?.x == 40);

    host.sendResult(const OnlineResult(true, 48, 550));
    guest.sendResult(const OnlineResult(true, 44, 550));
    await until(() => host.results != null && guest.results != null);
    expect([for (final p in host.results!) p.name], ['Sara', 'Ali']);
    expect(host.status, OnlineStatus.lobby);
  });

  test(
    'a phone comes back after a lost connection and sends its result',
    () async {
      final line = await CuttableLine.open(server.port);
      addTearDown(line.close);
      await host.createRoom(
        address,
        name: 'Ali',
        vehicle: VehicleId.racer,
        paint: 0,
        stage: StageId.hills,
      );
      await until(() => host.status == OnlineStatus.lobby);
      await guest.joinRoom(
        line.address,
        host.code,
        name: 'Sara',
        vehicle: VehicleId.rover,
        paint: 0,
      );
      await until(() => guest.players.length == 2);
      host.setReady(true);
      guest.setReady(true);
      await until(() => guest.status == OnlineStatus.racing);

      line.cut();
      await until(() => guest.status == OnlineStatus.reconnecting);
      // The race can end while the phone is offline.
      guest.sendResult(const OnlineResult(true, 40, 700));
      await until(() => guest.status == OnlineStatus.racing);
      host.sendResult(const OnlineResult(true, 45, 700));
      await until(() => host.results != null && guest.results != null);
      expect([for (final p in host.results!) p.name], ['Sara', 'Ali']);
      expect(host.results!.first.result!.time, 40);
    },
  );

  test('wrong code shows an error', () async {
    await guest.joinRoom(
      address,
      '1',
      name: 'Sara',
      vehicle: VehicleId.rover,
      paint: 0,
    );
    await until(() => guest.error != null);
    expect(guest.error, OnlineError.notFound);
    expect(guest.status, OnlineStatus.offline);
  });

  test('server that does not answer shows an error', () async {
    await guest.joinRoom(
      Uri.parse('ws://127.0.0.1:1'),
      '1234',
      name: 'Sara',
      vehicle: VehicleId.rover,
      paint: 0,
    );
    expect(guest.error, OnlineError.unreachable);
  });
}
