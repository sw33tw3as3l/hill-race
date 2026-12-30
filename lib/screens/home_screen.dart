import 'package:material_ui/material_ui.dart';

import '../app/app_colors.dart';
import '../app/app_scope.dart';
import '../data/paints.dart';
import '../drawing/race_painter.dart';
import '../drawing/stage_painter.dart';
import '../game/models/stage.dart';
import '../game/physics/car_body.dart';
import '../game/physics/terrain.dart';
import '../widgets/common.dart';
import 'game_screen.dart';
import 'garage_screen.dart';
import 'online_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    final scope = AppScope.read(context);
    if (scope.profile.wasDamaged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showMessage(context, scope.strings.damagedSave);
      });
    }
  }

  void _open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final profile = scope.profile;
    final strings = scope.strings;
    final car = CarBody(
      spec: profile.specOf(profile.vehicle),
      terrain: Terrain(stages[profile.stage]!),
    );
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _HomePainter(
              car,
              Color(paints[profile.paintOf(profile.vehicle)]),
            ),
          ),
          SafeArea(
            minimum: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.panel,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        strings.appName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const CoinBadge(),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.panel,
                        foregroundColor: AppColors.text,
                      ),
                      tooltip: strings.settings,
                      onPressed: () => _open(const SettingsScreen()),
                      icon: const Icon(Icons.settings),
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  children: [
                    for (final stage in StageId.values) ...[
                      if (stage.index > 0) const SizedBox(width: 10),
                      Expanded(child: _StageCard(stage)),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: GameButton(
                        label: strings.garage,
                        icon: Icons.build,
                        onPressed: () => _open(const GarageScreen()),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GameButton(
                        label: strings.online,
                        icon: Icons.people,
                        onPressed: () => _open(const OnlineScreen()),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GameButton(
                        label: strings.start,
                        icon: Icons.play_arrow,
                        primary: true,
                        onPressed: () => _open(const GameScreen()),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StageCard extends StatelessWidget {
  const _StageCard(this.stage);

  final StageId stage;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final strings = scope.strings;
    final record = scope.profile.recordOf(stage);
    final selected = scope.profile.stage == stage;
    final recordText = record.time != null
        ? strings.time(record.time!)
        : record.distance > 0
        ? strings.metres(record.distance)
        : strings.noRecord;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: AppColors.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? AppColors.accent : Colors.transparent,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => scope.profile.selectStage(stage),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.stageName(stage),
                  maxLines: 1,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  strings.stageHint(stage),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.faded, fontSize: 12),
                ),
                Text(
                  recordText,
                  maxLines: 1,
                  style: const TextStyle(color: AppColors.accent, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The selected car, standing at the start of the selected stage.
class _HomePainter extends CustomPainter {
  _HomePainter(this.car, this.color);

  final CarBody car;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    paintSky(canvas, size, car.terrain.stage.id, 0);
    // Keeps the car above the stage cards.
    final camera = Camera(car.x - 1.5, car.y - 1.6, size.height / 9);
    camera.apply(canvas, size);
    paintGround(canvas, size, car.terrain, camera);
    RacePainter.paintCar(canvas, car, color);
  }

  @override
  bool shouldRepaint(_HomePainter old) =>
      old.color != color ||
      old.car.spec.id != car.spec.id ||
      old.car.terrain.stage != car.terrain.stage;
}
