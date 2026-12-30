import 'dart:math';

import 'package:hill_race/game/models/stage.dart';
import 'package:hill_race/game/models/upgrade.dart';
import 'package:hill_race/game/models/vehicle.dart';
import 'package:hill_race/game/race.dart';

/// A careful driver: gas, and brake when the nose is too high.
void drive(Race race) {
  final ground = atan(race.terrain.slopeAt(race.car.x + 1));
  final lean = race.car.angle - ground + race.car.spin * 0.25;
  race.controls
    ..gas = lean < 0.45
    ..brake = lean > 0.75;
}

Race runStage(
  VehicleId vehicle,
  StageId stage, {
  Map<UpgradeType, int> upgrades = const {},
  double frame = 1 / 60,
  double maxTime = 240,
}) {
  final race = Race(
    vehicle: applyUpgrades(vehicles[vehicle]!, upgrades),
    stage: stages[stage]!,
  );
  while (!race.isOver && race.time < maxTime) {
    drive(race);
    race.update(frame);
  }
  return race;
}
