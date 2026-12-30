import 'dart:math';

import 'package:flutter/widgets.dart';

import '../game/ghost.dart';
import '../game/models/vehicle.dart';
import '../game/physics/car_body.dart';
import '../game/race.dart';
import 'car_painter.dart';
import 'dust.dart';
import 'stage_painter.dart';

/// Another car on the road: a ghost or an online player.
class OtherCar {
  const OtherCar(this.vehicle, this.color, this.pose, {this.opacity = 1});

  final VehicleId vehicle;
  final Color color;
  final CarPose pose;
  final double opacity;
}

class RacePainter extends CustomPainter {
  RacePainter({
    required this.race,
    required this.color,
    required this.dust,
    required this.others,
    required super.repaint,
  });

  final Race race;
  final Color color;
  final Dust dust;
  final List<OtherCar> Function() others;

  @override
  void paint(Canvas canvas, Size size) {
    final car = race.car;
    // Shows a little more of the road at high speed.
    final metres = 13 + min(car.speed.abs(), 28) * 0.11;
    final camera = Camera(car.x, car.y, size.height / metres);

    canvas.clipRect(Offset.zero & size);
    paintSky(canvas, size, race.stage.id, camera.x);
    canvas.save();
    camera.apply(canvas, size);
    _paintFinish(canvas);
    paintGround(canvas, size, race.terrain, camera);
    _paintPickups(canvas, camera.left(size) - 2, camera.right(size) + 2);
    for (final other in others()) {
      _paintOther(canvas, other);
    }
    dust.paint(canvas);
    paintCar(canvas, car, color);
    canvas.restore();
  }

  static void paintCar(Canvas canvas, CarBody car, Color color) {
    canvas.save();
    canvas.translate(car.x, car.y);
    canvas.rotate(car.angle);
    // The wheels are saved in world positions, so turn them back to the body.
    Offset local(Wheel wheel) {
      final dx = wheel.x - car.x, dy = wheel.y - car.y;
      final c = cos(car.angle), s = sin(car.angle);
      return Offset(dx * c + dy * s, -dx * s + dy * c);
    }

    CarDrawing(car.spec.id, color).paint(
      canvas,
      rearWheel: local(car.rear),
      frontWheel: local(car.front),
      wheelTurn: car.rear.turn,
      nitro: car.nitroOn,
    );
    canvas.restore();
  }

  void _paintOther(Canvas canvas, OtherCar other) {
    final spec = vehicles[other.vehicle]!;
    final pose = other.pose;
    canvas.save();
    canvas.translate(pose.x, pose.y);
    canvas.rotate(pose.angle);
    if (other.opacity < 1) {
      canvas.saveLayer(
        const Rect.fromLTRB(-3, -2, 3, 2.5),
        Paint()..color = Color.fromRGBO(0, 0, 0, other.opacity),
      );
    }
    CarDrawing(other.vehicle, other.color).paint(
      canvas,
      rearWheel: Offset(-spec.wheelBase / 2, -0.5),
      frontWheel: Offset(spec.wheelBase / 2, -0.5),
      wheelTurn: pose.x / spec.wheelRadius,
    );
    if (other.opacity < 1) canvas.restore();
    canvas.restore();
  }

  void _paintPickups(Canvas canvas, double left, double right) {
    final gold = Paint()..color = const Color(0xFFF2B134);
    final goldDark = Paint()
      ..color = const Color(0xFFB97A16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.09;
    for (final pickup in race.pickups) {
      if (pickup.taken || pickup.x < left || pickup.x > right) continue;
      final center = Offset(pickup.x, pickup.y);
      if (pickup.type == PickupType.coin) {
        final width = 0.35 + 0.65 * cos(race.time * 3 + pickup.x).abs();
        final oval = Rect.fromCenter(
          center: center,
          width: 0.8 * width,
          height: 0.8,
        );
        canvas.drawOval(oval, gold);
        canvas.drawOval(oval.deflate(0.05), goldDark);
      } else {
        _paintFuelCan(canvas, center);
      }
    }
  }

  void _paintFuelCan(Canvas canvas, Offset center) {
    final red = Paint()..color = const Color(0xFFD23B2B);
    final white = Paint()
      ..color = const Color(0xFFF6F1E7)
      ..strokeWidth = 0.1
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.drawRRect(
      RRect.fromLTRBR(-0.45, -0.55, 0.45, 0.45, const Radius.circular(0.12)),
      red,
    );
    canvas.drawRect(const Rect.fromLTRB(0.12, 0.45, 0.36, 0.66), red);
    canvas.drawRect(const Rect.fromLTRB(-0.36, 0.55, 0, 0.66), red);
    canvas.drawRect(const Rect.fromLTRB(-0.36, 0.42, -0.26, 0.6), red);
    canvas.drawLine(
      const Offset(-0.24, -0.34),
      const Offset(0.24, 0.24),
      white,
    );
    canvas.drawLine(
      const Offset(0.24, -0.34),
      const Offset(-0.24, 0.24),
      white,
    );
    canvas.restore();
  }

  void _paintFinish(Canvas canvas) {
    final x = race.stage.length;
    final y = race.terrain.heightAt(x);
    final pole = Paint()
      ..color = const Color(0xFFF6F1E7)
      ..strokeWidth = 0.16;
    canvas.drawLine(Offset(x, y), Offset(x, y + 5.2), pole);
    const cell = 0.42;
    for (var row = 0; row < 4; row++) {
      for (var column = 0; column < 6; column++) {
        canvas.drawRect(
          Rect.fromLTWH(x + column * cell, y + 3.5 + row * cell, cell, cell),
          Paint()
            ..color = (row + column).isEven
                ? const Color(0xFF20262B)
                : const Color(0xFFF6F1E7),
        );
      }
    }
  }

  @override
  bool shouldRepaint(RacePainter oldDelegate) => true;
}
