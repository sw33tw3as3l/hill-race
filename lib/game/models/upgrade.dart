import 'vehicle.dart';

enum UpgradeType { engine, tires, suspension }

const maxUpgradeLevel = 3;

const _prices = <UpgradeType, List<int>>{
  UpgradeType.engine: [120, 260, 480],
  UpgradeType.tires: [100, 220, 420],
  UpgradeType.suspension: [80, 180, 340],
};

/// Price of the next level, or null when the part is fully upgraded.
int? nextUpgradePrice(UpgradeType type, int level) =>
    level >= maxUpgradeLevel ? null : _prices[type]![level];

/// The car as it really drives, after its upgrades.
VehicleSpec applyUpgrades(VehicleSpec base, Map<UpgradeType, int> levels) {
  final engine = levels[UpgradeType.engine] ?? 0;
  final tires = levels[UpgradeType.tires] ?? 0;
  final suspension = levels[UpgradeType.suspension] ?? 0;
  return base.copyWith(
    maxSpeed: base.maxSpeed * (1 + 0.07 * engine),
    acceleration: base.acceleration * (1 + 0.12 * engine),
    grip: base.grip * (1 + 0.10 * tires),
    sink: base.sink * (1 - 0.12 * tires),
    suspensionRate: base.suspensionRate * (1 + 0.06 * suspension),
    suspensionDamping: base.suspensionDamping + 0.13 * suspension,
  );
}
