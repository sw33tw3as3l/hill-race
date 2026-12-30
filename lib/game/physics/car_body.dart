import 'dart:math';

import '../models/vehicle.dart';
import 'terrain.dart';

class CarControls {
  bool gas = false;
  bool brake = false;
}

class Wheel {
  Wheel(this.offsetX);

  /// Position of the axle on the car, from the centre of the body.
  final double offsetX;
  double x = 0;
  double y = 0;
  double turn = 0;
  bool onGround = false;
  bool slipping = false;
}

/// A rigid body with two wheels on springs.
///
/// The y axis goes up and a positive angle lifts the nose.
class CarBody {
  CarBody({required this.spec, required this.terrain, double startX = 5})
    : x = startX,
      rear = Wheel(-spec.wheelBase / 2),
      front = Wheel(spec.wheelBase / 2) {
    y =
        terrain.contactFor(startX, spec.wheelRadius).centerY +
        _restLength -
        _axleY;
    angle = atan(terrain.slopeAt(startX));
    _placeWheels();
  }

  static const gravity = 9.81;
  static const _axleY = -0.2;
  static const _restLength = 0.38;
  static const _travel = 0.34;
  static const _brakeDeceleration = 9.0;
  static const _reverseSpeed = 5.0;
  static const _nitroAcceleration = 7.0;
  static const roofY = 0.95;

  final VehicleSpec spec;
  final Terrain terrain;
  final Wheel rear;
  final Wheel front;

  double x;
  late double y;
  late double angle;
  double vx = 0;
  double vy = 0;
  double spin = 0;

  bool nitroOn = false;
  bool roofOnGround = false;

  double _forceX = 0;
  double _forceY = 0;
  double _torque = 0;

  double get speed => vx * cos(angle) + vy * sin(angle);
  bool get onGround => rear.onGround || front.onGround;

  double get _inertia =>
      spec.mass * (spec.wheelBase * spec.wheelBase + 1.5) / 9;

  void step(double dt, CarControls controls, {required bool hasFuel}) {
    _forceX = 0;
    _forceY = -spec.mass * gravity;
    _torque = 0;

    final gas = controls.gas && hasFuel;
    _wheelForces(rear, 1 - spec.frontDrive, gas, controls.brake, hasFuel, dt);
    _wheelForces(front, spec.frontDrive, gas, controls.brake, hasFuel, dt);
    _bodyCollision();

    if (!onGround) {
      if (gas) _torque += spec.airControl * _inertia;
      if (controls.brake) _torque -= spec.airControl * _inertia;
    }

    // Nitro pushes the body like a rocket, so it also helps on ice and mud.
    if (nitroOn && speed < spec.maxSpeed * 1.35) {
      _forceX += spec.mass * _nitroAcceleration * cos(angle);
      _forceY += spec.mass * _nitroAcceleration * sin(angle);
    }

    // Air drag, small enough that the engine still sets the top speed.
    _forceX -= 0.35 * vx * vx.abs();

    vx += _forceX / spec.mass * dt;
    vy += _forceY / spec.mass * dt;
    spin += _torque / _inertia * dt;
    spin *= exp(-0.7 * dt);
    x += vx * dt;
    y += vy * dt;
    angle += spin * dt;

    if (x < 1.5) {
      x = 1.5;
      vx = max(0, vx);
    }
    _placeWheels();
  }

  void _wheelForces(
    Wheel wheel,
    double driveShare,
    bool gas,
    bool brake,
    bool hasFuel,
    double dt,
  ) {
    final compression = _compressionOf(wheel);
    wheel.onGround = compression > 0;
    wheel.slipping = false;
    if (!wheel.onGround) {
      wheel.turn += (gas ? spec.maxSpeed : speed) / spec.wheelRadius * dt;
      return;
    }

    final contact = terrain.contactFor(wheel.x, spec.wheelRadius);
    final nx = contact.normalX;
    final ny = contact.normalY;
    final armX = wheel.x - nx * spec.wheelRadius - x;
    final armY = wheel.y - ny * spec.wheelRadius - y;
    final pointVx = vx - spin * armY;
    final pointVy = vy + spin * armX;

    // Spring and damper push along the ground normal.
    final omega = 2 * pi * spec.suspensionRate;
    final halfMass = spec.mass / 2;
    final stiffness = halfMass * omega * omega;
    final damping = 2 * spec.suspensionDamping * halfMass * omega;
    var normal =
        stiffness * compression - damping * (pointVx * nx + pointVy * ny);
    if (compression > _travel) {
      normal += stiffness * 6 * (compression - _travel);
    }
    normal = normal.clamp(0, spec.mass * gravity * 8);

    // Along the ground, pointing forward.
    final tx = ny;
    final ty = -nx;
    final along = pointVx * tx + pointVy * ty;
    var push = 0.0;
    if (gas) {
      final left = (1 - along / spec.maxSpeed).clamp(0.0, 1.0);
      push += spec.mass * spec.acceleration * driveShare * left;
    }
    if (brake) {
      if (along > 0.6) {
        push -= halfMass * _brakeDeceleration;
      } else if (hasFuel && !gas) {
        final left = (1 + along / _reverseSpeed).clamp(0.0, 1.0);
        push -= spec.mass * spec.acceleration * 0.5 * driveShare * left;
      }
    }

    final limit = terrain.stage.friction * spec.grip * normal;
    if (push.abs() > limit) {
      wheel.slipping = true;
      push = limit * 0.88 * push.sign;
    }

    final resistance = terrain.stage.rollingResistance * spec.sink * normal;
    push -= resistance * (along / 0.5).clamp(-1, 1);

    final fx = nx * normal + tx * push;
    final fy = ny * normal + ty * push;
    _forceX += fx;
    _forceY += fy;
    _torque += armX * fy - armY * fx;

    final rolling = wheel.slipping && gas ? spec.maxSpeed : along;
    wheel.turn += rolling / spec.wheelRadius * dt;
  }

  double _compressionOf(Wheel wheel) {
    final c = cos(angle);
    final s = sin(angle);
    final restX = x + wheel.offsetX * c - (_axleY - _restLength) * s;
    final restY = y + wheel.offsetX * s + (_axleY - _restLength) * c;
    final contact = terrain.contactFor(restX, spec.wheelRadius);
    // Springs only work when the car is more or less upright.
    final upright = -s * contact.normalX + c * contact.normalY;
    if (upright < 0.2) return 0;
    return (contact.centerY - restY) * contact.normalY / max(upright, 0.5);
  }

  /// Roof and bumpers hit the ground with a stiff spring and some friction.
  void _bodyCollision() {
    final half = spec.wheelBase / 2 + 0.45;
    roofOnGround = _bodyPoint(0.1, roofY);
    _bodyPoint(half, 0.05);
    _bodyPoint(-half, 0.05);
  }

  bool _bodyPoint(double localX, double localY) {
    final c = cos(angle);
    final s = sin(angle);
    final armX = localX * c - localY * s;
    final armY = localX * s + localY * c;
    final px = x + armX;
    final depth = terrain.heightAt(px) - (y + armY);
    if (depth <= 0) return false;

    final slope = terrain.slopeAt(px);
    final length = sqrt(1 + slope * slope);
    final nx = -slope / length;
    final ny = 1 / length;
    final pointVx = vx - spin * armY;
    final pointVy = vy + spin * armX;
    final into = pointVx * nx + pointVy * ny;
    final normal = max(0.0, spec.mass * (260 * depth * ny - 11 * into));
    final along = pointVx * ny - pointVy * nx;
    final friction =
        -0.5 * terrain.stage.friction * normal * (along / 0.5).clamp(-1, 1);
    final fx = nx * normal + ny * friction;
    final fy = ny * normal - nx * friction;
    _forceX += fx;
    _forceY += fy;
    _torque += armX * fy - armY * fx;
    return true;
  }

  void _placeWheels() {
    final c = cos(angle);
    final s = sin(angle);
    for (final wheel in [rear, front]) {
      final length = _restLength - _compressionOf(wheel).clamp(0, _travel);
      wheel.x = x + wheel.offsetX * c - (_axleY - length) * s;
      wheel.y = y + wheel.offsetX * s + (_axleY - length) * c;
    }
  }
}
