import 'package:material_ui/material_ui.dart';

import '../app/app_colors.dart';
import '../app/app_scope.dart';
import '../services/sound_service.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final profile = scope.profile;
    final strings = scope.strings;
    return GamePage(
      title: strings.settings,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              _VolumeRow(
                label: strings.music,
                value: profile.musicVolume,
                onChanged: profile.muted
                    ? null
                    : (value) => profile.changeSettings(musicVolume: value),
              ),
              _VolumeRow(
                label: strings.effects,
                value: profile.effectsVolume,
                onChanged: profile.muted
                    ? null
                    : (value) => profile.changeSettings(effectsVolume: value),
                onChangeEnd: () => scope.sound.play(Sfx.coin),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings.mute),
                value: profile.muted,
                onChanged: (value) => profile.changeSettings(muted: value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings.ghost),
                subtitle: Text(
                  strings.ghostHint,
                  style: const TextStyle(color: AppColors.faded),
                ),
                value: profile.showGhost,
                onChanged: (value) => profile.changeSettings(showGhost: value),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.language,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'fa', label: Text('فارسی')),
                      ButtonSegment(value: 'en', label: Text('English')),
                    ],
                    selected: {profile.language},
                    onSelectionChanged: (value) =>
                        profile.changeSettings(language: value.single),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _VolumeRow extends StatelessWidget {
  const _VolumeRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
  });

  final String label;
  final double value;
  final ValueChanged<double>? onChanged;
  final VoidCallback? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    final percent = strings.number((value * 100).round());
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(label, style: const TextStyle(fontSize: 16)),
        ),
        Expanded(
          child: Slider(
            value: value,
            divisions: 20,
            onChanged: onChanged,
            onChangeEnd: (_) => onChangeEnd?.call(),
          ),
        ),
        SizedBox(width: 36, child: Text(percent, textAlign: TextAlign.end)),
      ],
    );
  }
}
