import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../data/paints.dart';
import '../data/player_profile.dart';
import '../drawing/dust.dart';
import '../drawing/race_painter.dart';
import '../game/ghost.dart';
import '../game/models/stage.dart';
import '../game/race.dart';
import '../online/race_client.dart';
import '../services/sound_service.dart';
import '../widgets/game_hud.dart';
import '../widgets/game_panels.dart';

/// The race itself. With a [client] it is an online race.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.client});

  final RaceClient? client;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  static const _sendInterval = 1 / 15;

  late final PlayerProfile _profile;
  late final SoundService _sound;
  late final Ticker _ticker;
  late final AppLifecycleListener _lifecycle;

  /// Changes in every frame and repaints the road and the numbers.
  final ValueNotifier<int> _frame = ValueNotifier(0);

  late Race _race;
  late Dust _dust;
  late Ghost _recording;
  Ghost? _ghost;
  bool _newRecord = false;
  bool _menuOpen = false;

  Duration _lastTick = Duration.zero;
  double _clock = 0;
  double _untilSend = 0;
  late bool _started = widget.client == null;

  /// Online cars are drawn a little behind the news, so they move smoothly.
  final Map<int, CarPose> _shownRivals = {};

  RaceClient? get _client => widget.client;

  @override
  void initState() {
    super.initState();
    final scope = AppScope.read(context);
    _profile = scope.profile;
    _sound = scope.sound;
    _client?.addListener(_onClientChange);
    _lifecycle = AppLifecycleListener(onHide: _onHide);
    _newRace();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _client?.removeListener(_onClientChange);
    _lifecycle.dispose();
    _ticker.dispose();
    _frame.dispose();
    _sound.stopEngine();
    super.dispose();
  }

  void _newRace() {
    final stage = _client?.stage ?? _profile.stage;
    _race = Race(
      vehicle: _profile.specOf(_profile.vehicle),
      stage: stages[stage]!,
      nitroCount: _profile.nitro,
    );
    _dust = Dust(_race);
    _recording = Ghost(_profile.vehicle);
    _ghost = _client == null && _profile.showGhost
        ? _profile.ghostOf(stage)
        : null;
    _newRecord = false;
    _menuOpen = false;
    _sound.startEngine();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    _clock += dt;
    if (_started && _race.status == RaceStatus.running) {
      _race.update(dt);
      _dust.update(dt);
      _recording.record(_race.time, _myPose);
      final speed = _race.car.speed.abs() / _race.vehicle.maxSpeed;
      _sound.setEnginePower(_race.controls.gas ? max(speed, 0.45) : speed);
      _sendPose(dt);
      _handleEvents();
    }
    _moveRivals(dt);
    _frame.value++;
  }

  CarPose get _myPose => CarPose(_race.car.x, _race.car.y, _race.car.angle);

  void _sendPose(double dt) {
    _untilSend -= dt;
    if (_client == null || _untilSend > 0) return;
    _untilSend = _sendInterval;
    _client!.sendPose(_myPose);
  }

  void _moveRivals(double dt) {
    final client = _client;
    if (client == null) return;
    final part = 1 - exp(-12 * dt);
    for (final MapEntry(key: id, value: target) in client.poses.entries) {
      final old = _shownRivals[id] ?? target;
      _shownRivals[id] = CarPose(
        old.x + (target.x - old.x) * part,
        old.y + (target.y - old.y) * part,
        old.angle + (target.angle - old.angle) * part,
      );
    }
  }

  void _handleEvents() {
    final events = [..._race.events];
    _race.events.clear();
    for (final event in events) {
      switch (event) {
        case RaceEvent.coin:
          _sound.play(Sfx.coin);
        case RaceEvent.fuel:
          _sound.play(Sfx.fuel);
        case RaceEvent.nitro:
          _sound.play(Sfx.nitro);
          _profile.spendNitro();
        case RaceEvent.finished:
          _sound.play(Sfx.win);
          _finish();
        case RaceEvent.failed:
          _sound.play(Sfx.fail);
          _finish();
      }
    }
  }

  void _finish() {
    _sound.stopEngine();
    _client?.sendResult(OnlineResult(_race.won, _race.time, _race.distance));
    final isRecord = _profile.saveResult(_race, _race.won ? _recording : null);
    setState(() {
      _newRecord = isRecord;
      _menuOpen = false;
    });
  }

  void _onClientChange() {
    if (_client!.status == OnlineStatus.racing) _started = true;
    // The room can close the race before a slow player reaches the end.
    if (_client!.results != null || _client!.status == OnlineStatus.offline) {
      _race.pause();
      _sound.stopEngine();
    }
    setState(() {});
  }

  void _onHide() {
    _race.controls
      ..gas = false
      ..brake = false;
    // An online race goes on for the others, so it cannot be paused.
    if (_client == null && !_race.isOver) _openMenu();
  }

  void _openMenu() {
    if (_client == null) {
      _race.pause();
      _sound.stopEngine();
    }
    setState(() => _menuOpen = true);
  }

  void _closeMenu() {
    if (_client == null) {
      _race.resume();
      _sound.startEngine();
    }
    setState(() => _menuOpen = false);
  }

  void _restart() => setState(_newRace);

  void _exit() {
    // Before the shared result, going out means leaving the room.
    if (_client != null && _client!.results == null) _client!.leave();
    Navigator.of(context).pop();
  }

  void _onBack() {
    if (_race.isOver || _client?.results != null || _menuOpen) {
      _exit();
    } else {
      _openMenu();
    }
  }

  List<OtherCar> _otherCars() {
    final ghostPose = _ghost?.poseAt(_race.time);
    final client = _client;
    return [
      if (ghostPose != null)
        OtherCar(
          _ghost!.vehicle,
          const Color(0xFFF6F1E7),
          ghostPose,
          opacity: 0.4,
        ),
      if (client != null)
        for (final rival in client.rivals)
          if (_shownRivals[rival.id] case final pose?)
            OtherCar(
              rival.vehicle,
              Color(paints[rival.paint.clamp(0, paints.length - 1)]),
              pose,
              opacity: rival.online ? 0.85 : 0.35,
            ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final color = Color(paints[_profile.paintOf(_profile.vehicle)]);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: RacePainter(
                  race: _race,
                  color: color,
                  dust: _dust,
                  others: _otherCars,
                  repaint: _frame,
                ),
              ),
            ),
            GameHud(
              race: _race,
              client: _client,
              frame: _frame,
              onMenu: _openMenu,
            ),
            ?_panel(color),
          ],
        ),
      ),
    );
  }

  Widget? _panel(Color color) {
    final client = _client;
    if (client != null && client.error != null) {
      return LostPanel(error: client.error!, onExit: _exit);
    }
    if (_race.isOver || client?.results != null) {
      return ResultPanel(
        race: _race,
        color: color,
        newRecord: _newRecord,
        client: client,
        onRestart: _restart,
        onExit: _exit,
      );
    }
    if (_menuOpen) {
      return PausePanel(
        onResume: _closeMenu,
        onRestart: client == null ? _restart : null,
        onExit: _exit,
      );
    }
    if (!_started) {
      return CountdownPanel(frame: _frame, secondsLeft: () => 3 - _clock);
    }
    return null;
  }
}
