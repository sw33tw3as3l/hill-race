import 'dart:math';

import 'models/stage.dart';
import 'models/vehicle.dart';
import 'physics/car_body.dart';
import 'physics/terrain.dart';

enum RaceStatus { running, paused, finished, flipped, outOfFuel }

enum PickupType { coin, fuel }

class Pickup {
  Pickup(this.type, this.x, this.y);

  final PickupType type;
  final double x;
  final double y;
  bool taken = false;
}

/// Things that happened during an update, used for sounds.
enum RaceEvent { coin, fuel, nitro, finished, failed }

/// One run on a stage, from the start until the result.
class Race {
  Race({required this.vehicle, required this.stage, this.nitroCount = 0})
    : terrain = Terrain(stage) {
    car = CarBody(spec: vehicle, terrain: terrain);
    pickups = _placePickups();
  }

  static const timeStep = 1 / 120;
  static const fuelCapacity = 100.0;
  static const nitroSeconds = 2.5;
  static const _coinValue = 5;

  final VehicleSpec vehicle;
  final StageSpec stage;
  final Terrain terrain;
  final CarControls controls = CarControls();
  final List<RaceEvent> events = [];
  late final CarBody car;
  late final List<Pickup> pickups;

  RaceStatus status = RaceStatus.running;
  double time = 0;
  double fuel = fuelCapacity;
  double nitroLeft = 0;
  int nitroCount;
  int coins = 0;
  double distance = 0;

  double _unusedTime = 0;
  double _roofTime = 0;
  double _stoppedTime = 0;

  bool get isOver =>
      status != RaceStatus.running && status != RaceStatus.paused;
  bool get won => status == RaceStatus.finished;
  int get reward => won ? stage.reward : 0;
  int get earnedCoins => coins + reward;

  List<Pickup> _placePickups() {
    final random = Random(stage.seed + 1);
    final result = <Pickup>[];
    for (var x = 35.0; x < stage.length - 25; x += 28 + random.nextInt(14)) {
      final count = 3 + random.nextInt(3);
      for (var i = 0; i < count; i++) {
        final coinX = x + i * 1.6;
        result.add(
          Pickup(PickupType.coin, coinX, terrain.heightAt(coinX) + 1.2),
        );
      }
    }
    for (var x = 130.0; x < stage.length - 30; x += 130) {
      result.add(Pickup(PickupType.fuel, x, terrain.heightAt(x) + 1.2));
    }
    return result;
  }

  void pause() {
    if (status == RaceStatus.running) status = RaceStatus.paused;
  }

  void resume() {
    if (status == RaceStatus.paused) status = RaceStatus.running;
  }

  /// Uses one nitro. Returns false when it cannot be used now.
  bool useNitro() {
    if (status != RaceStatus.running || nitroCount == 0 || nitroLeft > 0) {
      return false;
    }
    nitroCount--;
    nitroLeft = nitroSeconds;
    events.add(RaceEvent.nitro);
    return true;
  }

  /// Runs the physics in equal steps, so the frame rate does not change it.
  void update(double seconds) {
    if (status != RaceStatus.running) return;
    // After a long freeze, continue slowly instead of jumping forward.
    _unusedTime += min(seconds, 0.1);
    while (_unusedTime >= timeStep - 1e-9 && status == RaceStatus.running) {
      _unusedTime -= timeStep;
      _step();
    }
  }

  void _step() {
    time += timeStep;
    nitroLeft = max(0, nitroLeft - timeStep);
    car.nitroOn = nitroLeft > 0;
    car.step(timeStep, controls, hasFuel: fuel > 0);
    distance = max(distance, min(car.x, stage.length));

    final use = 0.7 + (controls.gas ? 3.2 : 0);
    fuel = max(0, fuel - use * vehicle.fuelUse * timeStep);
    _takePickups();
    _checkEnd();
  }

  void _takePickups() {
    for (final pickup in pickups) {
      if (pickup.taken) continue;
      final dx = pickup.x - car.x;
      final dy = pickup.y - car.y;
      if (dx * dx + dy * dy > 1.9 * 1.9) continue;
      pickup.taken = true;
      if (pickup.type == PickupType.coin) {
        coins += _coinValue;
        events.add(RaceEvent.coin);
      } else {
        fuel = min(fuelCapacity, fuel + 60);
        events.add(RaceEvent.fuel);
      }
    }
  }

  void _checkEnd() {
    if (car.x >= stage.length) {
      _end(RaceStatus.finished);
      return;
    }
    _roofTime = car.roofOnGround ? _roofTime + timeStep : 0;
    if (_roofTime > 0.7) {
      _end(RaceStatus.flipped);
      return;
    }
    final stopped = fuel <= 0 && car.speed.abs() < 0.4;
    _stoppedTime = stopped ? _stoppedTime + timeStep : 0;
    if (_stoppedTime > 1.5) _end(RaceStatus.outOfFuel);
  }

  void _end(RaceStatus result) {
    status = result;
    events.add(won ? RaceEvent.finished : RaceEvent.failed);
  }
}
