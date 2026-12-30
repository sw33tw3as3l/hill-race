import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/hill_race_app.dart';
import 'data/player_profile.dart';
import 'services/sound_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final profile = await PlayerProfile.open();
  final sound = SoundService(profile)..load();
  runApp(HillRaceApp(profile: profile, sound: sound));
}
