import 'package:material_ui/material_ui.dart';

import '../data/player_profile.dart';
import '../screens/home_screen.dart';
import '../services/sound_service.dart';
import 'app_colors.dart';
import 'app_scope.dart';

class HillRaceApp extends StatefulWidget {
  const HillRaceApp({super.key, required this.profile, required this.sound});

  final PlayerProfile profile;
  final SoundService sound;

  @override
  State<HillRaceApp> createState() => _HillRaceAppState();
}

class _HillRaceAppState extends State<HillRaceApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: widget.sound.pauseAll,
      onShow: widget.sound.resumeAll,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      profile: widget.profile,
      sound: widget.sound,
      child: Builder(
        builder: (context) {
          final strings = AppScope.of(context).strings;
          return MaterialApp(
            title: strings.appName,
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              fontFamily: 'Vazirmatn',
              scaffoldBackgroundColor: AppColors.night,
              colorScheme: ColorScheme.fromSeed(
                seedColor: AppColors.accent,
                brightness: Brightness.dark,
              ).copyWith(primary: AppColors.accent, surface: AppColors.panel),
            ),
            builder: (context, child) =>
                Directionality(textDirection: strings.direction, child: child!),
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
