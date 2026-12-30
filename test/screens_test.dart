import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hill_race/app/hill_race_app.dart';
import 'package:hill_race/data/player_profile.dart';
import 'package:hill_race/game/models/upgrade.dart';
import 'package:hill_race/game/models/vehicle.dart';
import 'package:hill_race/online/server_address.dart';
import 'package:hill_race/services/sound_service.dart';
import 'package:hill_race/widgets/game_hud.dart';
import 'package:hill_race/widgets/game_panels.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<PlayerProfile> openApp(WidgetTester tester, {int coins = 0}) async {
  // A small phone in landscape.
  tester.view
    ..physicalSize = const Size(640, 360)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final profile = await PlayerProfile.open();
  profile.coins = coins;
  await tester.pumpWidget(
    HillRaceApp(profile: profile, sound: SoundService(profile, enabled: false)),
  );
  return profile;
}

Future<void> drive(WidgetTester tester, double seconds) async {
  for (var i = 0; i < seconds * 30; i++) {
    await tester.pump(const Duration(milliseconds: 33));
  }
}

double carPosition(WidgetTester tester) =>
    tester.widget<GameHud>(find.byType(GameHud)).race.car.x;

void main() {
  // The default test font is much wider than the real one.
  setUpAll(() async {
    final font = FontLoader('Vazirmatn')
      ..addFont(rootBundle.load('assets/fonts/Vazirmatn-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Vazirmatn-Bold.ttf'));
    await font.load();
  });

  testWidgets('gas pedal moves the car and pause stops the race', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(find.text('شروع'));
    await drive(tester, 1);
    final start = carPosition(tester);
    expect(start, closeTo(5, 0.5));

    final finger = await tester.startGesture(
      tester.getCenter(find.text('گاز')),
    );
    await drive(tester, 2);
    await finger.up();
    expect(carPosition(tester), greaterThan(start + 5));

    await tester.tap(find.byIcon(Icons.pause));
    await tester.pump();
    expect(find.text('توقف'), findsOneWidget);
    await tester.tap(find.text('ادامه'));
    await tester.pump();
    expect(find.text('توقف'), findsNothing);
  });

  testWidgets('nitro button takes one nitro from the profile', (tester) async {
    final profile = await openApp(tester);
    final before = profile.nitro;
    await tester.tap(find.text('شروع'));
    await drive(tester, 1);
    await tester.tap(find.byIcon(Icons.local_fire_department));
    await drive(tester, 0.5);
    expect(profile.nitro, before - 1);
  });

  testWidgets('a race without fuel ends with a result and can restart', (
    tester,
  ) async {
    await openApp(tester);
    await tester.tap(find.text('شروع'));
    // The engine uses fuel even when the car stands still.
    await drive(tester, 135);
    expect(find.byType(ResultCard), findsOneWidget);
    expect(find.text('سوخت تمام شد'), findsOneWidget);
    await tester.tap(find.text('شروع دوباره'));
    await tester.pump();
    expect(find.byType(ResultCard), findsNothing);
  });

  testWidgets('garage buys an upgrade and refuses without coins', (
    tester,
  ) async {
    final profile = await openApp(tester, coins: 130);
    await tester.tap(find.text('گاراژ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('۱۲۰'));
    await tester.pump();
    expect(profile.levelOf(VehicleId.offroad, UpgradeType.engine), 1);
    expect(profile.coins, 10);

    await tester.tap(find.text('۲۶۰'));
    await tester.pump();
    expect(find.text('سکهٔ کافی ندارید'), findsOneWidget);
    expect(profile.coins, 10);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('language changes the texts and the direction', (tester) async {
    await openApp(tester);
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('English'), 100);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Settings'))),
      TextDirection.ltr,
    );
  });

  testWidgets('online form explains a wrong address', (tester) async {
    await openApp(tester);
    await tester.tap(find.text('مسابقهٔ آنلاین'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ساخت اتاق'));
    await tester.pump();
    expect(find.text('نشانی سرور درست نیست'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  test('server address can be written in short form', () {
    expect('${parseServerAddress('192.168.1.5')}', 'ws://192.168.1.5:8080');
    expect('${parseServerAddress('10.0.0.2:99')}', 'ws://10.0.0.2:99');
    expect('${parseServerAddress('https://a.ir')}', 'wss://a.ir');
    expect(parseServerAddress(''), isNull);
    expect(parseServerAddress('ftp://a.ir'), isNull);
  });
}
