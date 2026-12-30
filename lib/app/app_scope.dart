import 'package:flutter/widgets.dart';

import '../data/player_profile.dart';
import '../services/sound_service.dart';
import 'strings.dart';

/// Gives the profile, sounds and texts to every screen.
class AppScope extends InheritedNotifier<PlayerProfile> {
  const AppScope({
    super.key,
    required PlayerProfile profile,
    required this.sound,
    required super.child,
  }) : super(notifier: profile);

  final SoundService sound;

  PlayerProfile get profile => notifier!;
  Strings get strings => Strings(profile.language);

  /// The widget rebuilds when the profile changes.
  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  /// Reads the scope once. This one can be used in initState.
  static AppScope read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!;
}
