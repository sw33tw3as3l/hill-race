import 'package:flutter_test/flutter_test.dart';
import 'package:hill_race/data/paints.dart';
import 'package:hill_race/data/player_profile.dart';
import 'package:hill_race/game/ghost.dart';
import 'package:hill_race/game/models/stage.dart';
import 'package:hill_race/game/models/upgrade.dart';
import 'package:hill_race/game/models/vehicle.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  late PlayerProfile profile;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    profile = await PlayerProfile.open();
  });

  test('cannot buy without enough coins', () {
    profile.coins = 10;
    expect(profile.buyVehicle(VehicleId.racer), PurchaseResult.notEnoughCoins);
    expect(profile.owns(VehicleId.racer), isFalse);
    expect(profile.coins, 10);
  });

  test('two fast taps buy only one upgrade level', () {
    profile.coins = 1000;
    const car = VehicleId.offroad;
    expect(profile.buyUpgrade(car, UpgradeType.engine, 0), PurchaseResult.done);
    expect(
      profile.buyUpgrade(car, UpgradeType.engine, 0),
      PurchaseResult.notAvailable,
    );
    expect(profile.levelOf(car, UpgradeType.engine), 1);
    expect(profile.coins, 1000 - nextUpgradePrice(UpgradeType.engine, 0)!);
  });

  test('upgrades stop at the last level', () {
    profile.coins = 5000;
    for (var level = 0; level < maxUpgradeLevel; level++) {
      profile.buyUpgrade(VehicleId.offroad, UpgradeType.tires, level);
    }
    final coins = profile.coins;
    expect(
      profile.buyUpgrade(VehicleId.offroad, UpgradeType.tires, maxUpgradeLevel),
      PurchaseResult.notAvailable,
    );
    expect(profile.coins, coins);
  });

  test('nitro is bought and used one by one', () {
    profile.coins = 60;
    final before = profile.nitro;
    profile.buyNitro();
    expect(profile.nitro, before + 1);
    expect(profile.coins, 60 - PlayerProfile.nitroPrice);
    profile.spendNitro();
    expect(profile.nitro, before);
  });

  test('a paint is paid once and can be selected again for free', () {
    profile.coins = 10;
    const car = VehicleId.offroad;
    profile.buyPaint(car, 2);
    expect(profile.buyPaint(car, 2), PurchaseResult.notAvailable);
    profile.selectPaint(car, 0);
    profile.selectPaint(car, 2);
    expect(profile.paintOf(car), 2);
    expect(profile.coins, 10 - paintPrice);
    profile.selectPaint(car, 4);
    expect(profile.paintOf(car), 2);
  });

  test('everything is there after opening the app again', () async {
    profile.coins = 2000;
    profile.buyVehicle(VehicleId.racer);
    profile.buyUpgrade(VehicleId.racer, UpgradeType.engine, 0);
    profile.buyPaint(VehicleId.racer, 3);
    profile.changeSettings(musicVolume: 0.2, muted: true, language: 'en');
    final race = runStage(VehicleId.offroad, StageId.hills);
    final ghost = Ghost(VehicleId.offroad)..record(0, const CarPose(1, 2, 0.5));
    expect(profile.saveResult(race, ghost), isTrue);

    final again = await PlayerProfile.open();
    expect(again.coins, profile.coins);
    expect(again.vehicle, VehicleId.racer);
    expect(again.levelOf(VehicleId.racer, UpgradeType.engine), 1);
    expect(again.paintOf(VehicleId.racer), 3);
    expect(again.musicVolume, 0.2);
    expect(again.muted, isTrue);
    expect(again.language, 'en');
    expect(again.recordOf(StageId.hills).time, race.time);
    expect(again.ghostOf(StageId.hills)!.poses.single.angle, 0.5);
  });

  test('damaged data starts a new profile and is not thrown away', () async {
    SharedPreferences.setMockInitialValues({'profile': '{"coins": "x"'});
    final fresh = await PlayerProfile.open();
    expect(fresh.wasDamaged, isTrue);
    expect(fresh.coins, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('profile_damaged'), '{"coins": "x"');
  });

  test('ghost moves smoothly between two records', () {
    final ghost = Ghost(VehicleId.racer)
      ..record(0, const CarPose(0, 0, 0))
      ..record(0.05, const CarPose(9, 9, 9))
      ..record(0.1, const CarPose(2, 4, 0.2));
    expect(ghost.poses, hasLength(2));
    expect(ghost.poseAt(0.05)!.x, closeTo(1, 1e-9));
    expect(Ghost.decode('broken'), isNull);
  });
}
