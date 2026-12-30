enum StageId { hills, ice, swamp }

/// One sine wave of the ground shape.
class Wave {
  const Wave(this.height, this.length);

  final double height;
  final double length;
}

class StageSpec {
  const StageSpec({
    required this.id,
    required this.length,
    required this.friction,
    required this.rollingResistance,
    required this.waves,
    required this.rockHeight,
    required this.rockGap,
    required this.seed,
    required this.reward,
  });

  final StageId id;

  /// Distance of the finish line from the start of the road.
  final double length;
  final double friction;

  /// Part of the car weight that works against the wheels.
  final double rollingResistance;
  final List<Wave> waves;
  final double rockHeight;

  /// Average distance between two rocks.
  final double rockGap;
  final int seed;

  /// Coins for reaching the finish line.
  final int reward;
}

const stages = <StageId, StageSpec>{
  StageId.hills: StageSpec(
    id: StageId.hills,
    length: 700,
    friction: 0.95,
    rollingResistance: 0.02,
    waves: [Wave(5, 74), Wave(1.1, 27)],
    rockHeight: 0.12,
    rockGap: 60,
    seed: 11,
    reward: 100,
  ),
  StageId.ice: StageSpec(
    id: StageId.ice,
    length: 650,
    friction: 0.26,
    rollingResistance: 0.008,
    waves: [Wave(5, 118), Wave(0.5, 37)],
    rockHeight: 0,
    rockGap: 60,
    seed: 23,
    reward: 140,
  ),
  StageId.swamp: StageSpec(
    id: StageId.swamp,
    length: 550,
    friction: 0.7,
    rollingResistance: 0.13,
    waves: [Wave(1.5, 63), Wave(0.3, 13)],
    rockHeight: 0.28,
    rockGap: 22,
    seed: 37,
    reward: 160,
  ),
};
