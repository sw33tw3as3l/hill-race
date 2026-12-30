import 'dart:convert';

import 'models/vehicle.dart';

class CarPose {
  const CarPose(this.x, this.y, this.angle);

  final double x;
  final double y;
  final double angle;
}

/// A recorded run. It keeps the car position ten times per second.
class Ghost {
  Ghost(this.vehicle, [List<CarPose>? poses]) : poses = poses ?? [];

  static const interval = 0.1;

  final VehicleId vehicle;
  final List<CarPose> poses;

  void record(double time, CarPose pose) {
    if (time >= poses.length * interval) poses.add(pose);
  }

  /// Position at a time, mixed from the two nearest records.
  CarPose? poseAt(double time) {
    if (poses.isEmpty) return null;
    final position = time / interval;
    final index = position.floor();
    if (index >= poses.length - 1) return poses.last;
    final a = poses[index];
    final b = poses[index + 1];
    final t = position - index;
    return CarPose(
      a.x + (b.x - a.x) * t,
      a.y + (b.y - a.y) * t,
      a.angle + (b.angle - a.angle) * t,
    );
  }

  /// Saved as whole numbers (centimetres and milliradians) to stay small.
  String encode() => jsonEncode({
    'vehicle': vehicle.name,
    'poses': [
      for (final p in poses) ...[
        (p.x * 100).round(),
        (p.y * 100).round(),
        (p.angle * 1000).round(),
      ],
    ],
  });

  /// Returns null when there is no ghost or the text is damaged.
  static Ghost? decode(String? text) {
    if (text == null) return null;
    try {
      final data = jsonDecode(text) as Map<String, dynamic>;
      final values = (data['poses'] as List).cast<int>();
      return Ghost(VehicleId.values.byName(data['vehicle'] as String), [
        for (var i = 0; i + 2 < values.length; i += 3)
          CarPose(values[i] / 100, values[i + 1] / 100, values[i + 2] / 1000),
      ]);
    } catch (_) {
      return null;
    }
  }
}
