import 'dart:math';

import 'package:flutter/widgets.dart';

import '../game/physics/car_body.dart';
import '../game/race.dart';
import 'stage_painter.dart';

class _Bit {
  _Bit(this.x, this.y, this.vx, this.vy, this.size);

  double x;
  double y;
  double vx;
  double vy;
  final double size;
  double age = 0;
}

/// Small pieces of ground that fly away from slipping wheels.
class Dust {
  Dust(this._race);

  static const _life = 0.6;
  static const _maxBits = 80;

  final Race _race;
  final List<_Bit> _bits = [];
  final Random _random = Random();

  void update(double dt) {
    for (final bit in _bits) {
      bit
        ..age += dt
        ..vy -= 6 * dt
        ..x += bit.vx * dt
        ..y += bit.vy * dt;
    }
    _bits.removeWhere((bit) => bit.age > _life);
    final car = _race.car;
    for (final wheel in [car.rear, car.front]) {
      if (wheel.onGround && wheel.slipping && _bits.length < _maxBits) {
        _addFrom(wheel, car);
      }
    }
  }

  void _addFrom(Wheel wheel, CarBody car) {
    _bits.add(
      _Bit(
        wheel.x,
        wheel.y - car.spec.wheelRadius * 0.8,
        car.vx * 0.3 - 2 - _random.nextDouble() * 3,
        1 + _random.nextDouble() * 2.5,
        0.06 + _random.nextDouble() * 0.12,
      ),
    );
  }

  void paint(Canvas canvas) {
    final color = stageLooks[_race.stage.id]!.surface;
    for (final bit in _bits) {
      canvas.drawCircle(
        Offset(bit.x, bit.y),
        bit.size,
        Paint()..color = color.withValues(alpha: 1 - bit.age / _life),
      );
    }
  }
}
