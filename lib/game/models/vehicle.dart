enum VehicleId { offroad, racer, rover }

/// Physical description of a car. Units are metres, seconds and kilograms.
class VehicleSpec {
  const VehicleSpec({
    required this.id,
    required this.price,
    required this.maxSpeed,
    required this.acceleration,
    required this.grip,
    required this.mass,
    required this.wheelRadius,
    required this.wheelBase,
    required this.frontDrive,
    required this.sink,
    required this.airControl,
    required this.fuelUse,
    this.suspensionRate = 1.8,
    this.suspensionDamping = 0.45,
  });

  final VehicleId id;
  final int price;
  final double maxSpeed;
  final double acceleration;
  final double grip;
  final double mass;
  final double wheelRadius;
  final double wheelBase;

  /// Part of the engine force that goes to the front wheel, from 0 to 1.
  final double frontDrive;

  /// How much soft ground slows this car down. 1 is normal.
  final double sink;

  /// Rotation in the air, in radians per second squared.
  final double airControl;
  final double fuelUse;

  /// Spring frequency in hertz.
  final double suspensionRate;
  final double suspensionDamping;

  VehicleSpec copyWith({
    double? maxSpeed,
    double? acceleration,
    double? grip,
    double? sink,
    double? suspensionRate,
    double? suspensionDamping,
  }) {
    return VehicleSpec(
      id: id,
      price: price,
      maxSpeed: maxSpeed ?? this.maxSpeed,
      acceleration: acceleration ?? this.acceleration,
      grip: grip ?? this.grip,
      mass: mass,
      wheelRadius: wheelRadius,
      wheelBase: wheelBase,
      frontDrive: frontDrive,
      sink: sink ?? this.sink,
      airControl: airControl,
      fuelUse: fuelUse,
      suspensionRate: suspensionRate ?? this.suspensionRate,
      suspensionDamping: suspensionDamping ?? this.suspensionDamping,
    );
  }
}

const vehicles = <VehicleId, VehicleSpec>{
  // Big wheels and four wheel drive, but slow.
  VehicleId.offroad: VehicleSpec(
    id: VehicleId.offroad,
    price: 0,
    maxSpeed: 17,
    acceleration: 7.5,
    grip: 1,
    mass: 1400,
    wheelRadius: 0.55,
    wheelBase: 2.6,
    frontDrive: 0.5,
    sink: 0.5,
    airControl: 2.2,
    fuelUse: 1.1,
  ),
  // Fast and light. Small wheels get stuck in mud.
  VehicleId.racer: VehicleSpec(
    id: VehicleId.racer,
    price: 600,
    maxSpeed: 27,
    acceleration: 11,
    grip: 0.88,
    mass: 800,
    wheelRadius: 0.34,
    wheelBase: 2.7,
    frontDrive: 0,
    sink: 1.6,
    airControl: 2.6,
    fuelUse: 1.3,
    suspensionRate: 2.3,
  ),
  // Sticks to ice and turns well in the air, but burns a lot of fuel.
  VehicleId.rover: VehicleSpec(
    id: VehicleId.rover,
    price: 900,
    maxSpeed: 20,
    acceleration: 8,
    grip: 1.35,
    mass: 1000,
    wheelRadius: 0.45,
    wheelBase: 3,
    frontDrive: 0.5,
    sink: 1,
    airControl: 4.5,
    fuelUse: 1.8,
    suspensionRate: 1.5,
  ),
};
