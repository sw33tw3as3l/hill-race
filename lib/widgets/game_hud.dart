import 'package:material_ui/material_ui.dart';

import '../app/app_colors.dart';
import '../app/app_scope.dart';
import '../app/strings.dart';
import '../game/race.dart';
import '../online/race_client.dart';
import 'common.dart';

/// Pedals, fuel, nitro and the numbers of the current race.
class GameHud extends StatelessWidget {
  const GameHud({
    super.key,
    required this.race,
    required this.frame,
    required this.onMenu,
    this.client,
  });

  final Race race;
  final ValueNotifier<int> frame;
  final VoidCallback onMenu;
  final RaceClient? client;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    return SafeArea(
      minimum: const EdgeInsets.all(12),
      child: Stack(
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: ListenableBuilder(
              listenable: frame,
              builder: (context, _) => _topBar(strings),
            ),
          ),
          // Pedals stay in the same place in both languages.
          Align(
            alignment: Alignment.bottomLeft,
            child: _Pedal(
              label: strings.brake,
              icon: Icons.keyboard_double_arrow_left,
              onChanged: (down) => race.controls.brake = down,
            ),
          ),
          Align(
            alignment: Alignment.bottomRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              textDirection: TextDirection.ltr,
              children: [
                ListenableBuilder(
                  listenable: frame,
                  builder: (context, _) => _NitroButton(race: race),
                ),
                const SizedBox(width: 14),
                _Pedal(
                  label: strings.gas,
                  icon: Icons.keyboard_double_arrow_right,
                  onChanged: (down) => race.controls.gas = down,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar(Strings strings) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton.filled(
          style: IconButton.styleFrom(
            backgroundColor: AppColors.night.withValues(alpha: 0.7),
            foregroundColor: AppColors.text,
          ),
          tooltip: strings.paused,
          onPressed: race.isOver ? null : onMenu,
          icon: Icon(client == null ? Icons.pause : Icons.menu),
        ),
        const SizedBox(width: 10),
        _Box(
          child: _FuelBar(fuel: race.fuel, label: strings.fuel),
        ),
        const Spacer(),
        if (client != null) ...[
          _Box(child: _Rivals(client!)),
          const SizedBox(width: 10),
        ],
        _Box(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${strings.metres(race.distance)} / '
                '${strings.number(race.stage.length.round())}',
              ),
              const SizedBox(width: 14),
              Text(strings.time(race.time)),
              const SizedBox(width: 14),
              const CoinIcon(size: 13),
              const SizedBox(width: 5),
              Text(strings.number(race.coins)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.night.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        child: child,
      ),
    );
  }
}

class _FuelBar extends StatelessWidget {
  const _FuelBar({required this.fuel, required this.label});

  final double fuel;
  final String label;

  @override
  Widget build(BuildContext context) {
    final part = fuel / Race.fuelCapacity;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        const SizedBox(width: 10),
        SizedBox(
          width: 100,
          child: LinearProgressIndicator(
            value: part,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            backgroundColor: AppColors.line,
            color: part < 0.25 ? AppColors.danger : AppColors.good,
          ),
        ),
      ],
    );
  }
}

class _Rivals extends StatelessWidget {
  const _Rivals(this.client);

  final RaceClient client;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    if (client.status == OnlineStatus.reconnecting) {
      return Text(
        strings.reconnecting,
        style: const TextStyle(color: AppColors.danger),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final rival in client.rivals)
          Text(
            '${rival.name}: ${_stateOf(rival, strings)}',
            style: const TextStyle(fontSize: 13),
          ),
      ],
    );
  }

  String _stateOf(OnlinePlayer rival, Strings strings) {
    if (!rival.online) return strings.isOffline;
    final distance = rival.result?.distance ?? client.poses[rival.id]?.x ?? 0;
    return strings.metres(distance);
  }
}

class _Pedal extends StatefulWidget {
  const _Pedal({
    required this.label,
    required this.icon,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final ValueChanged<bool> onChanged;

  @override
  State<_Pedal> createState() => _PedalState();
}

class _PedalState extends State<_Pedal> {
  bool _down = false;

  void _set(bool down) {
    widget.onChanged(down);
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: Listener(
        onPointerDown: (_) => _set(true),
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: Container(
          width: 104,
          height: 88,
          decoration: BoxDecoration(
            color: _down
                ? AppColors.accent
                : AppColors.night.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(22),
          ),
          child: IconTheme.merge(
            data: IconThemeData(
              color: _down ? AppColors.night : AppColors.text,
              size: 32,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(widget.icon),
                Text(
                  widget.label,
                  style: TextStyle(
                    color: _down ? AppColors.night : AppColors.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NitroButton extends StatelessWidget {
  const _NitroButton({required this.race});

  final Race race;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    final active = race.nitroLeft > 0;
    final enabled = active || race.nitroCount > 0;
    final text = active
        ? strings.number(race.nitroLeft.toStringAsFixed(1))
        : strings.number(race.nitroCount);
    return Semantics(
      button: true,
      label: strings.nitro,
      child: Listener(
        // Works while the other finger is on the gas.
        onPointerDown: (_) => race.useNitro(),
        child: SizedBox.square(
          dimension: 68,
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.night.withValues(alpha: 0.7),
                ),
              ),
              if (active)
                CircularProgressIndicator(
                  value: race.nitroLeft / Race.nitroSeconds,
                  color: AppColors.nitro,
                  strokeWidth: 5,
                ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.local_fire_department,
                    color: enabled ? AppColors.nitro : AppColors.faded,
                  ),
                  Text(
                    text,
                    style: TextStyle(
                      color: enabled ? AppColors.text : AppColors.faded,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
