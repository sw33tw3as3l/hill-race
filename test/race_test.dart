import 'package:flutter_test/flutter_test.dart';
import 'package:hill_race/game/models/stage.dart';
import 'package:hill_race/game/models/upgrade.dart';
import 'package:hill_race/game/models/vehicle.dart';
import 'package:hill_race/game/physics/car_body.dart';
import 'package:hill_race/game/physics/terrain.dart';
import 'package:hill_race/game/race.dart';

import 'helpers.dart';

Race newRace({VehicleId vehicle = VehicleId.offroad, int nitro = 0}) => Race(
  vehicle: vehicles[vehicle]!,
  stage: stages[StageId.hills]!,
  nitroCount: nitro,
);

/// Seconds that a car needs to stop from the same speed on a flat ground.
double brakeTime(StageId stage, {int tires = 0}) {
  final car = CarBody(
    spec: applyUpgrades(vehicles[VehicleId.offroad]!, {
      UpgradeType.tires: tires,
    }),
    terrain: Terrain.slope(stages[stage]!, 0),
  )..vx = 12;
  final controls = CarControls()..brake = true;
  var time = 0.0;
  while (car.speed > 0.6 && time < 30) {
    car.step(Race.timeStep, controls, hasFuel: true);
    time += Race.timeStep;
  }
  return time;
}

void main() {
  group('car', () {
    test('rests on flat ground without moving', () {
      final race = newRace();
      race.update(0.1);
      for (var i = 0; i < 180; i++) {
        race.update(1 / 60);
      }
      expect(race.car.onGround, isTrue);
      expect(race.car.speed.abs(), lessThan(0.05));
      expect(race.car.angle.abs(), lessThan(0.05));
    });

    test('gas moves it forward and brake stops it', () {
      final race = newRace();
      race.controls.gas = true;
      for (var i = 0; i < 90; i++) {
        race.update(1 / 60);
      }
      final fast = race.car.speed;
      expect(fast, greaterThan(5));
      race.controls
        ..gas = false
        ..brake = true;
      for (var i = 0; i < 40; i++) {
        race.update(1 / 60);
      }
      expect(race.car.speed, lessThan(fast * 0.5));
    });

    test('brakes slower on ice and better with new tires', () {
      final dirt = brakeTime(StageId.hills);
      final ice = brakeTime(StageId.ice);
      expect(ice, greaterThan(dirt * 2));
      expect(brakeTime(StageId.ice, tires: 3), lessThan(ice * 0.85));
    });

    test('landing on the roof ends the race', () {
      final race = newRace();
      race.car
        ..angle = 3.1
        ..y += 2;
      for (var i = 0; i < 300 && !race.isOver; i++) {
        race.update(1 / 60);
      }
      expect(race.status, RaceStatus.flipped);
      expect(race.reward, 0);
    });
  });

  group('race', () {
    test('frame rate does not change the result', () {
      final slow = runStage(VehicleId.offroad, StageId.hills, frame: 1 / 30);
      final fast = runStage(VehicleId.offroad, StageId.hills, frame: 1 / 120);
      expect(slow.status, RaceStatus.finished);
      expect(fast.status, RaceStatus.finished);
      // The test driver itself reacts later with fewer frames.
      expect(slow.time, closeTo(fast.time, fast.time * 0.03));
    });

    test('same controls give the same position at 30 and 144 fps', () {
      final a = newRace()..controls.gas = true;
      final b = newRace()..controls.gas = true;
      for (var i = 0; i < 90; i++) {
        a.update(1 / 30);
      }
      for (var i = 0; i < 432; i++) {
        b.update(1 / 144);
      }
      expect(a.car.x, closeTo(b.car.x, 0.2));
    });

    test('pause stops the time and resume continues', () {
      final race = newRace()..controls.gas = true;
      race.update(0.1);
      race.pause();
      final time = race.time;
      race.update(0.1);
      expect(race.time, time);
      race.resume();
      race.update(0.1);
      expect(race.time, greaterThan(time));
    });

    test('ends when the fuel is empty and the car stops', () {
      final race = newRace()..fuel = 0;
      race.controls.gas = true;
      for (var i = 0; i < 300; i++) {
        race.update(1 / 60);
      }
      expect(race.status, RaceStatus.outOfFuel);
      expect(race.car.x, lessThan(7));
    });

    test('finish gives the coins on the road and the reward', () {
      final race = runStage(VehicleId.offroad, StageId.hills);
      expect(race.won, isTrue);
      expect(race.coins, greaterThan(0));
      expect(race.earnedCoins, race.coins + race.stage.reward);
      expect(race.distance, race.stage.length);
    });

    test('nitro works once, for a limited time, and makes the car faster', () {
      final normal = newRace()..controls.gas = true;
      final boosted = newRace(nitro: 1)..controls.gas = true;
      expect(boosted.useNitro(), isTrue);
      expect(boosted.useNitro(), isFalse);
      expect(boosted.nitroCount, 0);
      for (var i = 0; i < 90; i++) {
        normal.update(1 / 60);
        boosted.update(1 / 60);
      }
      expect(boosted.car.x, greaterThan(normal.car.x + 2));
      for (var i = 0; i < 90; i++) {
        boosted.update(1 / 60);
      }
      expect(boosted.nitroLeft, 0);
      expect(boosted.useNitro(), isFalse);
    });
  });

  group('balance', () {
    double timeOf(VehicleId vehicle, StageId stage) {
      final race = runStage(vehicle, stage);
      return race.won ? race.time : double.infinity;
    }

    VehicleId best(StageId stage) => VehicleId.values.reduce(
      (a, b) => timeOf(a, stage) <= timeOf(b, stage) ? a : b,
    );

    test('every stage has a different best car', () {
      expect(best(StageId.hills), VehicleId.racer);
      expect(best(StageId.ice), VehicleId.rover);
      expect(best(StageId.swamp), VehicleId.offroad);
    });

    test('upgrades let the racer cross the swamp', () {
      expect(runStage(VehicleId.racer, StageId.swamp).won, isFalse);
      final upgraded = runStage(
        VehicleId.racer,
        StageId.swamp,
        upgrades: {for (final type in UpgradeType.values) type: 3},
      );
      expect(upgraded.won, isTrue);
    });
  });
}
