import 'dart:math';

import '../models/stage.dart';

/// Where a wheel rests on the ground.
class WheelContact {
  const WheelContact(this.centerY, this.normalX, this.normalY);

  /// Lowest possible height of the wheel centre.
  final double centerY;
  final double normalX;
  final double normalY;
}

/// Ground heights of a stage. The same stage always gives the same ground.
class Terrain {
  Terrain(this.stage) {
    final random = Random(stage.seed);
    final phases = [for (final _ in stage.waves) random.nextDouble() * 2 * pi];
    final count = ((stage.length + _before + _after) / _step).ceil() + 1;
    _heights = List.generate(
      count,
      (i) => _wavesAt(i * _step - _before, phases),
    );
    if (stage.rockHeight > 0) _addRocks(random);
  }

  /// A test ground with one fixed slope.
  Terrain.slope(this.stage, double slope) {
    final count = ((stage.length + _before + _after) / _step).ceil() + 1;
    _heights = List.generate(count, (i) => (i * _step - _before) * slope);
  }

  static const _step = 0.25;
  static const _before = 20.0;
  static const _after = 80.0;
  static const _contactSamples = 8;

  final StageSpec stage;
  late final List<double> _heights;

  double _wavesAt(double x, List<double> phases) {
    // Flat start, and hills that grow towards the end.
    final start = _smooth((x - 14) / 30);
    final end = 1 - _smooth((x - stage.length + 25) / 25);
    final growth = 0.65 + 0.35 * (x / stage.length).clamp(0, 1);
    var y = 0.0;
    for (var i = 0; i < phases.length; i++) {
      final wave = stage.waves[i];
      y += wave.height * sin(2 * pi * x / wave.length + phases[i]);
    }
    return y * start * end * growth;
  }

  void _addRocks(Random random) {
    var x = 45 + random.nextDouble() * stage.rockGap;
    while (x < stage.length - 30) {
      final height = stage.rockHeight * (0.6 + 0.4 * random.nextDouble());
      const halfWidth = 0.7;
      final first = ((x - halfWidth + _before) / _step).ceil();
      final last = ((x + halfWidth + _before) / _step).floor();
      for (var i = first; i <= last; i++) {
        final distance = (i * _step - _before - x) / halfWidth;
        _heights[i] += height * pow(cos(distance * pi / 2), 2);
      }
      x += stage.rockGap * (0.6 + 0.8 * random.nextDouble());
    }
  }

  static double _smooth(double t) {
    final v = t.clamp(0.0, 1.0);
    return v * v * (3 - 2 * v);
  }

  double heightAt(double x) {
    final position = ((x + _before) / _step).clamp(0, _heights.length - 1.001);
    final index = position.floor();
    final t = position - index;
    return _heights[index] * (1 - t) + _heights[index + 1] * t;
  }

  double slopeAt(double x) => (heightAt(x + 0.3) - heightAt(x - 0.3)) / 0.6;

  /// Finds the first point of the ground that a round wheel touches.
  /// A big wheel cannot fall into small holes, so it rolls more smoothly.
  WheelContact contactFor(double x, double radius) {
    var best = double.negativeInfinity;
    var bestDx = 0.0;
    for (var i = -_contactSamples; i <= _contactSamples; i++) {
      final dx = radius * 0.95 * i / _contactSamples;
      final y = heightAt(x + dx) + sqrt(radius * radius - dx * dx);
      if (y > best) {
        best = y;
        bestDx = dx;
      }
    }
    return WheelContact(
      best,
      -bestDx / radius,
      sqrt(radius * radius - bestDx * bestDx) / radius,
    );
  }
}
