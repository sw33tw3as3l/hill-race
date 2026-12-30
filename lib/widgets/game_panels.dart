import 'package:material_ui/material_ui.dart';

import '../app/app_colors.dart';
import '../app/app_scope.dart';
import '../game/race.dart';
import '../online/race_client.dart';
import '../services/share_service.dart';
import 'common.dart';

/// Dark layer over the game with a box in the middle.
class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.night.withValues(alpha: 0.65),
      child: SafeArea(
        minimum: const EdgeInsets.all(12),
        // Small phones show the same panel a bit smaller.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
  );
}

class PausePanel extends StatelessWidget {
  const PausePanel({
    super.key,
    required this.onResume,
    required this.onRestart,
    required this.onExit,
  });

  final VoidCallback onResume;

  /// Null in an online race, because it cannot start again alone.
  final VoidCallback? onRestart;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    return _Panel(
      children: [
        _Title(onRestart == null ? strings.online : strings.paused),
        const SizedBox(height: 18),
        Row(
          children: [
            GameButton(
              label: strings.exit,
              icon: Icons.close,
              onPressed: onExit,
            ),
            const SizedBox(width: 10),
            if (onRestart != null) ...[
              GameButton(
                label: strings.restart,
                icon: Icons.replay,
                onPressed: onRestart,
              ),
              const SizedBox(width: 10),
            ],
            GameButton(
              label: strings.resume,
              icon: Icons.play_arrow,
              primary: true,
              onPressed: onResume,
            ),
          ],
        ),
      ],
    );
  }
}

class CountdownPanel extends StatelessWidget {
  const CountdownPanel({
    super.key,
    required this.frame,
    required this.secondsLeft,
  });

  final ValueNotifier<int> frame;
  final double Function() secondsLeft;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    return IgnorePointer(
      child: Center(
        child: ListenableBuilder(
          listenable: frame,
          builder: (context, _) => Text(
            strings.number(secondsLeft().ceil().clamp(1, 3)),
            style: const TextStyle(
              fontSize: 110,
              fontWeight: FontWeight.bold,
              color: AppColors.night,
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown when the connection to the room is gone for good.
class LostPanel extends StatelessWidget {
  const LostPanel({super.key, required this.error, required this.onExit});

  final OnlineError error;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    return _Panel(
      children: [
        _Title(strings.onlineError(error)),
        const SizedBox(height: 18),
        GameButton(label: strings.exit, primary: true, onPressed: onExit),
      ],
    );
  }
}

class ResultPanel extends StatefulWidget {
  const ResultPanel({
    super.key,
    required this.race,
    required this.color,
    required this.newRecord,
    required this.client,
    required this.onRestart,
    required this.onExit,
  });

  final Race race;
  final Color color;
  final bool newRecord;
  final RaceClient? client;
  final VoidCallback onRestart;
  final VoidCallback onExit;

  @override
  State<ResultPanel> createState() => _ResultPanelState();
}

class _ResultPanelState extends State<ResultPanel> {
  final _cardKey = GlobalKey();
  bool _sharing = false;

  Future<void> _share() async {
    final strings = AppScope.read(context).strings;
    setState(() => _sharing = true);
    final opened = await shareResult(_cardKey, strings.shareText(widget.race));
    if (!mounted) return;
    setState(() => _sharing = false);
    if (!opened) showMessage(context, strings.shareFailed);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    final client = widget.client;
    final results = client?.results;
    return _Panel(
      children: [
        Row(
          children: [
            // A slow player has no own result when the room closes the race.
            if (widget.race.isOver)
              RepaintBoundary(
                key: _cardKey,
                child: ResultCard(
                  race: widget.race,
                  color: widget.color,
                  newRecord: widget.newRecord,
                ),
              ),
            if (client != null) ...[
              const SizedBox(width: 12),
              _Standings(players: results, myId: client.myId),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            GameButton(
              label: results != null ? strings.backToRoom : strings.exit,
              icon: Icons.close,
              onPressed: widget.onExit,
            ),
            if (widget.race.isOver) ...[
              const SizedBox(width: 10),
              GameButton(
                label: strings.share,
                icon: Icons.share,
                onPressed: _sharing ? null : _share,
              ),
            ],
            if (client == null) ...[
              const SizedBox(width: 10),
              GameButton(
                label: strings.restart,
                icon: Icons.replay,
                primary: true,
                onPressed: widget.onRestart,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// The part of the result that is also shared as a picture.
class ResultCard extends StatelessWidget {
  const ResultCard({
    super.key,
    required this.race,
    required this.color,
    required this.newRecord,
  });

  final Race race;
  final Color color;
  final bool newRecord;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    final rows = [
      (strings.car, strings.vehicleName(race.vehicle.id)),
      (strings.stage, strings.stageName(race.stage.id)),
      (strings.distance, strings.metres(race.distance)),
      (strings.timeLabel, strings.time(race.time)),
      (strings.earned, strings.coins(race.earnedCoins)),
    ];
    return Container(
      width: 430,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.resultTitle(race.status),
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: race.won ? AppColors.good : AppColors.danger,
                  ),
                ),
                const SizedBox(height: 8),
                for (final (label, value) in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 104,
                          child: Text(
                            label,
                            style: const TextStyle(color: AppColors.faded),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            value,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 140,
            child: Column(
              children: [
                SizedBox(
                  width: 140,
                  height: 92,
                  child: CarPreview(vehicle: race.vehicle.id, color: color),
                ),
                const SizedBox(height: 6),
                Text(
                  newRecord ? strings.newRecord : strings.appName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: newRecord ? AppColors.accent : AppColors.faded,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Standings extends StatelessWidget {
  const _Standings({required this.players, required this.myId});

  /// Null while somebody is still driving.
  final List<OnlinePlayer>? players;
  final int myId;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    final order = players;
    return Container(
      width: 270,
      constraints: const BoxConstraints(minHeight: 200),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.raceResult,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (order == null)
            Text(
              strings.waitingForOthers,
              style: const TextStyle(color: AppColors.faded),
            )
          else
            for (final (index, player) in order.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(width: 24, child: Text(strings.number(index + 1))),
                    Expanded(
                      child: Text(
                        player.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: player.id == myId ? AppColors.accent : null,
                        ),
                      ),
                    ),
                    Text(switch (player.result) {
                      null => strings.isOffline,
                      final r when r.finished => strings.time(r.time),
                      final r => strings.metres(r.distance),
                    }),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
