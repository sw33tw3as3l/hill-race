import 'dart:math';

import 'package:flutter/widgets.dart';

import '../game/models/vehicle.dart';

/// Draws a car in metres, with the y axis up and the body centre at zero.
class CarDrawing {
  CarDrawing(this.vehicle, this.color);

  final VehicleId vehicle;
  final Color color;

  static const _dark = Color(0xFF20262B);
  static const _metal = Color(0xFF8D979D);
  static const _glass = Color(0xFFBFE3EE);
  static const _skin = Color(0xFFE9B384);

  Paint _fill(Color color) => Paint()..color = color;
  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Color get _shade => Color.lerp(color, _dark, 0.35)!;

  /// Wheels are given in the same axes as the body.
  void paint(
    Canvas canvas, {
    required Offset rearWheel,
    required Offset frontWheel,
    required double wheelTurn,
    bool nitro = false,
  }) {
    final radius = vehicles[vehicle]!.wheelRadius;
    if (nitro) _paintFlame(canvas, wheelTurn);
    switch (vehicle) {
      case VehicleId.offroad:
        _paintOffroad(canvas);
      case VehicleId.racer:
        _paintRacer(canvas);
      case VehicleId.rover:
        _paintRover(canvas, rearWheel, frontWheel);
    }
    _paintWheel(canvas, rearWheel, radius, wheelTurn);
    _paintWheel(canvas, frontWheel, radius, wheelTurn);
  }

  void _paintFlame(Canvas canvas, double seed) {
    final length = 1.2 + 0.4 * sin(seed * 9);
    final back = -vehicles[vehicle]!.wheelBase / 2 - 0.4;
    Path flame(double size) => Path()
      ..moveTo(back, 0.12 * size)
      ..quadraticBezierTo(
        back - length * 0.5 * size,
        0.2 * size,
        back - length * size,
        0,
      )
      ..quadraticBezierTo(
        back - length * 0.5 * size,
        -0.2 * size,
        back,
        -0.12 * size,
      )
      ..close();
    canvas.drawPath(flame(1), _fill(const Color(0xFF4FB3D9)));
    canvas.drawPath(flame(0.55), _fill(const Color(0xFFEAF8FD)));
  }

  void _paintDriver(Canvas canvas, Offset head, {bool helmet = false}) {
    canvas.drawCircle(head, 0.2, _fill(helmet ? _dark : _skin));
    if (helmet) {
      canvas.drawRect(
        Rect.fromLTWH(head.dx + 0.02, head.dy - 0.05, 0.18, 0.11),
        _fill(_glass),
      );
    } else {
      // A simple cap.
      canvas.drawArc(
        Rect.fromCircle(center: head, radius: 0.21),
        0,
        pi,
        true,
        _fill(_shade),
      );
    }
  }

  void _paintOffroad(Canvas canvas) {
    final cabin = Path()
      ..moveTo(-1.45, 0.2)
      ..lineTo(-1.38, 0.95)
      ..lineTo(0.35, 0.95)
      ..lineTo(0.72, 0.2)
      ..close();
    canvas.drawPath(cabin, _fill(_shade));
    canvas.drawPath(
      Path()
        ..moveTo(-0.4, 0.26)
        ..lineTo(-0.4, 0.82)
        ..lineTo(0.27, 0.82)
        ..lineTo(0.55, 0.26)
        ..close(),
      _fill(_glass),
    );
    _paintDriver(canvas, const Offset(-0.08, 0.46));
    canvas.drawRect(
      const Rect.fromLTRB(-1.27, 0.32, -0.55, 0.8),
      _fill(_glass),
    );
    // Roof rack with a bag.
    canvas.drawLine(
      const Offset(-1.3, 1.04),
      const Offset(0.3, 1.04),
      _stroke(_dark, 0.07),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(-1.1, 1.06, -0.35, 1.3, const Radius.circular(0.08)),
      _fill(const Color(0xFFB98B5A)),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(-1.7, -0.4, 1.75, 0.3, const Radius.circular(0.12)),
      _fill(color),
    );
    canvas.drawRect(const Rect.fromLTRB(-1.7, -0.4, 1.75, -0.24), _fill(_dark));
    canvas.drawLine(
      const Offset(-0.45, 0.25),
      const Offset(-0.45, -0.2),
      _stroke(_shade, 0.04),
    );
    canvas.drawRect(
      const Rect.fromLTRB(1.6, 0.02, 1.78, 0.2),
      _fill(const Color(0xFFFFE9A8)),
    );
    // Spare wheel on the back.
    canvas.drawRRect(
      RRect.fromLTRBR(-1.95, -0.2, -1.7, 0.65, const Radius.circular(0.1)),
      _fill(_dark),
    );
  }

  void _paintRacer(Canvas canvas) {
    canvas.drawPath(
      Path()
        ..moveTo(-0.75, 0.15)
        ..lineTo(-0.5, 0.9)
        ..lineTo(-0.3, 0.9)
        ..lineTo(-0.2, 0.15),
      _stroke(_metal, 0.08),
    );
    _paintDriver(canvas, const Offset(-0.02, 0.44), helmet: true);
    final body = Path()
      ..moveTo(-1.75, 0.22)
      ..quadraticBezierTo(-1.0, 0.36, -0.4, 0.2)
      ..lineTo(0.35, 0.18)
      ..quadraticBezierTo(1.3, 0.12, 1.85, -0.2)
      ..lineTo(1.8, -0.4)
      ..lineTo(-1.65, -0.4)
      ..close();
    canvas.drawPath(body, _fill(color));
    canvas.drawPath(
      Path()
        ..moveTo(0.3, 0.18)
        ..lineTo(0.55, 0.16)
        ..lineTo(0.28, 0.48)
        ..close(),
      _fill(_glass),
    );
    canvas.drawRect(
      const Rect.fromLTRB(-0.75, -0.22, 0.75, -0.1),
      _fill(const Color(0xFFF6F1E7)),
    );
    // Rear wing.
    canvas.drawLine(
      const Offset(-1.55, 0.25),
      const Offset(-1.65, 0.62),
      _stroke(_dark, 0.07),
    );
    canvas.drawLine(
      const Offset(-1.95, 0.6),
      const Offset(-1.35, 0.68),
      _stroke(_shade, 0.1),
    );
  }

  void _paintRover(Canvas canvas, Offset rear, Offset front) {
    // Bent legs hold the wheels, like a crab.
    for (final wheel in [rear, front]) {
      final side = wheel.dx.sign;
      canvas.drawPath(
        Path()
          ..moveTo(side * 0.7, -0.1)
          ..lineTo(side * 1.35, 0.22)
          ..lineTo(wheel.dx, wheel.dy),
        _stroke(_metal, 0.13),
      );
    }
    canvas.drawCircle(const Offset(0, 0.3), 0.64, _fill(_glass));
    _paintDriver(canvas, const Offset(0.02, 0.36), helmet: true);
    canvas.drawCircle(
      const Offset(0, 0.3),
      0.64,
      _stroke(const Color(0xFFF6F1E7), 0.06),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(-1.15, -0.4, 1.15, 0.12, const Radius.circular(0.24)),
      _fill(color),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(-0.8, -0.27, 0.35, -0.12, const Radius.circular(0.07)),
      _fill(_shade),
    );
    canvas.drawCircle(
      const Offset(0.85, -0.14),
      0.11,
      _fill(const Color(0xFFFFE9A8)),
    );
    // Antenna.
    canvas.drawLine(
      const Offset(-0.95, 0.1),
      const Offset(-1.1, 1.0),
      _stroke(_metal, 0.05),
    );
    canvas.drawCircle(const Offset(-1.1, 1.03), 0.09, _fill(color));
  }

  void _paintWheel(Canvas canvas, Offset center, double radius, double turn) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-turn);
    canvas.drawCircle(Offset.zero, radius, _fill(_dark));
    if (vehicle != VehicleId.racer) {
      for (var i = 0; i < 12; i++) {
        final angle = i * pi / 6;
        final way = Offset(cos(angle), sin(angle));
        canvas.drawLine(
          way * radius * 0.86,
          way * radius,
          _stroke(const Color(0xFF414A51), radius * 0.12),
        );
      }
    }
    canvas.drawCircle(Offset.zero, radius * 0.58, _fill(_metal));
    for (var i = 0; i < 5; i++) {
      final angle = i * 2 * pi / 5;
      canvas.drawLine(
        Offset.zero,
        Offset(cos(angle), sin(angle)) * radius * 0.5,
        _stroke(const Color(0xFF59646B), radius * 0.13),
      );
    }
    canvas.drawCircle(Offset.zero, radius * 0.16, _fill(_dark));
    canvas.restore();
  }
}
