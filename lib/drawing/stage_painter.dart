import 'dart:math';

import 'package:flutter/widgets.dart';

import '../game/models/stage.dart';
import '../game/physics/terrain.dart';

class StageLook {
  const StageLook({
    required this.sky,
    required this.skyLow,
    required this.farHills,
    required this.nearHills,
    required this.surface,
    required this.ground,
    required this.deepGround,
  });

  final Color sky;
  final Color skyLow;
  final Color farHills;
  final Color nearHills;
  final Color surface;
  final Color ground;
  final Color deepGround;
}

const stageLooks = <StageId, StageLook>{
  StageId.hills: StageLook(
    sky: Color(0xFF8CC7DB),
    skyLow: Color(0xFFF7E3B5),
    farHills: Color(0xFFD8B98A),
    nearHills: Color(0xFFB98D5C),
    surface: Color(0xFF7E9B47),
    ground: Color(0xFF9A6A3F),
    deepGround: Color(0xFF77502F),
  ),
  StageId.ice: StageLook(
    sky: Color(0xFF35506B),
    skyLow: Color(0xFFB9D7E3),
    farHills: Color(0xFF8FB2C6),
    nearHills: Color(0xFF6A92AB),
    surface: Color(0xFFF4FBFD),
    ground: Color(0xFFA9D3E2),
    deepGround: Color(0xFF7FB2C8),
  ),
  StageId.swamp: StageLook(
    sky: Color(0xFF5E7467),
    skyLow: Color(0xFFCBC99A),
    farHills: Color(0xFF7E8F6D),
    nearHills: Color(0xFF55694F),
    surface: Color(0xFF5B4A2F),
    ground: Color(0xFF443822),
    deepGround: Color(0xFF332A1A),
  ),
};

/// Where the camera looks, in metres, and how many pixels one metre has.
class Camera {
  const Camera(this.x, this.y, this.scale);

  final double x;
  final double y;
  final double scale;

  /// The car stands a bit behind the middle, to show more of the road ahead.
  static const anchor = Offset(0.32, 0.62);

  void apply(Canvas canvas, Size size) {
    canvas.translate(size.width * anchor.dx, size.height * anchor.dy);
    canvas.scale(scale, -scale);
    canvas.translate(-x, -y);
  }

  double left(Size size) => x - size.width * anchor.dx / scale;
  double right(Size size) => x + size.width * (1 - anchor.dx) / scale;
  double bottom(Size size) => y - size.height * (1 - anchor.dy) / scale;
}

void paintSky(Canvas canvas, Size size, StageId stage, double cameraX) {
  final look = stageLooks[stage]!;
  final area = Offset.zero & size;
  canvas.drawRect(
    area,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [look.sky, look.skyLow],
        stops: const [0, 0.75],
      ).createShader(area),
  );
  canvas.drawCircle(
    Offset(size.width * 0.76, size.height * 0.26),
    size.height * 0.085,
    Paint()..color = const Color(0xCCFFF6DC),
  );
  _paintHills(canvas, size, look.farHills, cameraX * 1.2, 0.56, 0.12, 330);
  _paintHills(canvas, size, look.nearHills, cameraX * 3.2, 0.68, 0.09, 210);
}

void _paintHills(
  Canvas canvas,
  Size size,
  Color color,
  double shift,
  double level,
  double height,
  double length,
) {
  final path = Path()..moveTo(0, size.height);
  for (var px = 0.0; px <= size.width + 8; px += 8) {
    final p = (px + shift) / length;
    final wave = sin(p * 2 * pi) * 0.6 + sin(p * 4.6 + 1) * 0.4;
    path.lineTo(px, size.height * (level - height * wave));
  }
  path
    ..lineTo(size.width, size.height)
    ..close();
  canvas.drawPath(path, Paint()..color = color);
}

/// Draws the ground in metres. The camera must already be applied.
void paintGround(Canvas canvas, Size size, Terrain terrain, Camera camera) {
  final look = stageLooks[terrain.stage.id]!;
  final left = camera.left(size) - 1;
  final right = camera.right(size) + 1;
  final bottom = camera.bottom(size) - 1;

  _paintPlants(canvas, terrain, left, right);

  final line = Path();
  const step = 0.25;
  final first = (left / step).floor() * step;
  line.moveTo(first, terrain.heightAt(first));
  for (var x = first + step; x <= right; x += step) {
    line.lineTo(x, terrain.heightAt(x));
  }
  Path below(double depth) => Path.from(line.shift(Offset(0, -depth)))
    ..lineTo(right, bottom - 2)
    ..lineTo(first, bottom - 2)
    ..close();

  canvas.drawPath(below(0), Paint()..color = look.ground);
  canvas.drawPath(below(1.6), Paint()..color = look.deepGround);
  canvas.drawPath(
    line.shift(const Offset(0, -0.12)),
    Paint()
      ..color = look.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.3
      ..strokeJoin = StrokeJoin.round,
  );
  _paintDetails(canvas, terrain, left, right);
}

/// The same position always gets the same plant.
void _forEachSpot(
  double left,
  double right,
  double gap,
  void Function(double x, Random random) draw,
) {
  for (var i = (left / gap).floor() - 1; i * gap < right + gap; i++) {
    final random = Random(i * 7919 + 17);
    draw((i + random.nextDouble() * 0.7) * gap, random);
  }
}

void _paintPlants(Canvas canvas, Terrain terrain, double left, double right) {
  final paint = Paint();
  switch (terrain.stage.id) {
    case StageId.hills:
      _forEachSpot(left, right, 13, (x, random) {
        final y = terrain.heightAt(x);
        final h = 2.2 + random.nextDouble() * 1.6;
        paint.color = const Color(0xFF6B4A2E);
        canvas.drawRect(Rect.fromLTRB(x - 0.1, y - 0.3, x + 0.1, y + h), paint);
        paint.color = random.nextBool()
            ? const Color(0xFF6F8C3E)
            : const Color(0xFF86A34C);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y + h), width: 1.7, height: 2.3),
          paint,
        );
      });
    case StageId.ice:
      _forEachSpot(left, right, 11, (x, random) {
        final y = terrain.heightAt(x) - 0.2;
        final h = 2.4 + random.nextDouble() * 2;
        for (var i = 0; i < 3; i++) {
          final base = y + h * 0.25 * i;
          final half = 1.0 - i * 0.25;
          paint.color = i == 2
              ? const Color(0xFFF4FBFD)
              : const Color(0xFF3F6B74);
          canvas.drawPath(
            Path()
              ..moveTo(x - half, base)
              ..lineTo(x, base + h * 0.5)
              ..lineTo(x + half, base)
              ..close(),
            paint,
          );
        }
      });
    case StageId.swamp:
      _forEachSpot(left, right, 4, (x, random) {
        final y = terrain.heightAt(x);
        paint
          ..color = const Color(0xFF7C8A4C)
          ..strokeWidth = 0.07;
        for (var i = 0; i < 4; i++) {
          final dx = i * 0.22;
          final h = 0.9 + random.nextDouble() * 1.1;
          final lean = (random.nextDouble() - 0.5) * 0.4;
          final top = Offset(x + dx + lean, y + h);
          canvas.drawLine(Offset(x + dx, y - 0.2), top, paint);
          if (i.isEven) {
            canvas.drawOval(
              Rect.fromCenter(center: top, width: 0.16, height: 0.5),
              Paint()..color = const Color(0xFF6B4A2E),
            );
          }
        }
      });
  }
}

void _paintDetails(Canvas canvas, Terrain terrain, double left, double right) {
  final paint = Paint();
  _forEachSpot(left, right, 3, (x, random) {
    final depth = 0.7 + random.nextDouble() * 2.2;
    final center = Offset(x, terrain.heightAt(x) - depth);
    switch (terrain.stage.id) {
      case StageId.hills:
        paint.color = const Color(0x40F7E3B5);
        canvas.drawOval(
          Rect.fromCenter(center: center, width: 0.5, height: 0.28),
          paint,
        );
      case StageId.ice:
        paint
          ..color = const Color(0x80FFFFFF)
          ..strokeWidth = 0.06;
        canvas.drawLine(center, center + const Offset(0.7, 0.45), paint);
        canvas.drawLine(
          center + const Offset(0.4, 0),
          center + const Offset(0.8, 0.25),
          paint,
        );
      case StageId.swamp:
        paint.color = const Color(0x3390A05A);
        canvas.drawCircle(center, 0.12 + random.nextDouble() * 0.16, paint);
    }
  });
}
