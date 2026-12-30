import 'package:material_ui/material_ui.dart';

import '../app/app_colors.dart';
import '../app/app_scope.dart';
import '../drawing/car_painter.dart';
import '../game/models/vehicle.dart';
import '../services/sound_service.dart';

class GameButton extends StatelessWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.primary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final sound = AppScope.of(context).sound;
    final color = primary ? AppColors.night : AppColors.text;
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: primary ? AppColors.accent : AppColors.line,
        foregroundColor: color,
        minimumSize: const Size(48, 46),
        padding: const EdgeInsets.symmetric(horizontal: 18),
      ),
      onPressed: onPressed == null
          ? null
          : () {
              sound.play(Sfx.button);
              onPressed!();
            },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

class CoinBadge extends StatelessWidget {
  const CoinBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CoinIcon(),
          const SizedBox(width: 8),
          Text(
            scope.strings.number(scope.profile.coins),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 16});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFFFD465),
        border: Border.all(color: const Color(0xFF9A6210), width: size / 8),
      ),
    );
  }
}

/// A screen with a back button, a title and the number of coins.
class GamePage extends StatelessWidget {
  const GamePage({
    super.key,
    required this.title,
    required this.child,
    this.onBack,
  });

  final String title;
  final Widget child;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: strings.back,
                    onPressed: onBack ?? () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const CoinBadge(),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class CarPreview extends StatelessWidget {
  const CarPreview({super.key, required this.vehicle, required this.color});

  final VehicleId vehicle;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      // The tires are dark, so they need a lighter background.
      DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF64798A),
          borderRadius: BorderRadius.circular(14),
        ),
        child: CustomPaint(painter: _CarPreviewPainter(vehicle, color)),
      );
}

class _CarPreviewPainter extends CustomPainter {
  _CarPreviewPainter(this.vehicle, this.color);

  final VehicleId vehicle;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final spec = vehicles[vehicle]!;
    // The biggest car needs about 4.4 x 2.6 metres.
    final scale = (size.width / 4.4).clamp(0.0, size.height / 2.6);
    canvas.translate(size.width / 2, size.height * 0.6);
    canvas.scale(scale, -scale);
    CarDrawing(vehicle, color).paint(
      canvas,
      rearWheel: Offset(-spec.wheelBase / 2, -0.45),
      frontWheel: Offset(spec.wheelBase / 2, -0.45),
      wheelTurn: 0.3,
    );
  }

  @override
  bool shouldRepaint(_CarPreviewPainter old) =>
      old.vehicle != vehicle || old.color != color;
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(text, textAlign: TextAlign.center),
        behavior: SnackBarBehavior.floating,
        width: 340,
        duration: const Duration(seconds: 2),
      ),
    );
}
