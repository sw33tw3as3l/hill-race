import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:race_server/race_server.dart';

import '../app/app_colors.dart';
import '../app/app_scope.dart';
import '../app/strings.dart';
import '../data/player_profile.dart';
import '../online/race_client.dart';
import '../online/server_address.dart';
import '../widgets/common.dart';
import 'game_screen.dart';

class OnlineScreen extends StatefulWidget {
  const OnlineScreen({super.key});

  @override
  State<OnlineScreen> createState() => _OnlineScreenState();
}

class _OnlineScreenState extends State<OnlineScreen> {
  final RaceClient _client = RaceClient();
  final TextEditingController _code = TextEditingController();
  late final PlayerProfile _profile = AppScope.read(context).profile;
  late final _name = TextEditingController(text: _profile.playerName);
  late final _address = TextEditingController(text: _profile.serverAddress);

  /// Only used when this phone is the host.
  RaceServer? _server;
  String? _hostAddress;
  bool _preparingHost = false;
  bool _inRace = false;

  Strings get _strings => AppScope.read(context).strings;

  @override
  void initState() {
    super.initState();
    _client.addListener(_onClientChange);
  }

  @override
  void dispose() {
    _client.removeListener(_onClientChange);
    _client.dispose();
    _server?.stop();
    _code.dispose();
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  void _onClientChange() {
    if (_client.status == OnlineStatus.countdown && !_inRace) _openRace();
    if (_client.status == OnlineStatus.offline) _stopHosting();
    setState(() {});
  }

  Future<void> _openRace() async {
    _inRace = true;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => GameScreen(client: _client)),
    );
    _inRace = false;
  }

  void _stopHosting() {
    _server?.stop();
    _server = null;
    _hostAddress = null;
  }

  String _saveName() {
    final name = _name.text.trim();
    _profile.changeSettings(playerName: name);
    return name.isEmpty ? _strings.defaultName : name;
  }

  Uri? _readAddress() {
    final text = Strings.plainDigits(_address.text);
    final uri = parseServerAddress(text);
    if (uri == null) {
      showMessage(context, _strings.serverMissing);
    } else {
      _profile.changeSettings(serverAddress: text.trim());
    }
    return uri;
  }

  Future<void> _create(Uri server) => _client.createRoom(
    server,
    name: _saveName(),
    vehicle: _profile.vehicle,
    paint: _profile.paintOf(_profile.vehicle),
    stage: _profile.stage,
  );

  void _createOnServer() {
    final server = _readAddress();
    if (server != null) _create(server);
  }

  void _join() {
    final server = _readAddress();
    if (server == null) return;
    _client.joinRoom(
      server,
      Strings.plainDigits(_code.text.trim()),
      name: _saveName(),
      vehicle: _profile.vehicle,
      paint: _profile.paintOf(_profile.vehicle),
    );
  }

  Future<void> _hostHere() async {
    setState(() => _preparingHost = true);
    try {
      final address = await findLocalAddress();
      if (address == null) throw const SocketException('no network');
      final server = await RaceServer.start(
        InternetAddress.anyIPv4,
        defaultServerPort,
      );
      if (!mounted) {
        await server.stop();
        return;
      }
      _server = server;
      _hostAddress = '$address:$defaultServerPort';
      await _create(Uri.parse('ws://127.0.0.1:$defaultServerPort'));
    } on SocketException {
      if (mounted) showMessage(context, _strings.hostFailed);
    }
    if (mounted) setState(() => _preparingHost = false);
  }

  void _back() {
    if (_client.status != OnlineStatus.offline) {
      _client.leave();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    final busy = _client.status == OnlineStatus.connecting || _preparingHost;
    final inRoom = !busy && _client.status != OnlineStatus.offline;
    return PopScope(
      canPop: _client.status == OnlineStatus.offline,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: GamePage(
        title: strings.online,
        onBack: _back,
        child: busy
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 14),
                    Text(strings.connecting),
                  ],
                ),
              )
            : inRoom
            ? _Lobby(client: _client, hostAddress: _hostAddress)
            : _form(strings),
      ),
    );
  }

  Widget _form(Strings strings) {
    final error = _client.error;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                strings.onlineError(error),
                style: const TextStyle(color: AppColors.danger),
              ),
            ),
          Row(
            children: [
              Expanded(child: _field(_name, strings.yourName, maxLength: 16)),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: _field(
                  _address,
                  strings.serverAddress,
                  hint: '192.168.1.5:8080',
                  type: TextInputType.url,
                  ltr: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _field(
                  _code,
                  strings.roomCode,
                  type: TextInputType.number,
                  ltr: true,
                ),
              ),
              const SizedBox(width: 12),
              GameButton(
                label: strings.joinRoom,
                primary: true,
                onPressed: _join,
              ),
              const SizedBox(width: 12),
              GameButton(label: strings.createRoom, onPressed: _createOnServer),
            ],
          ),
          const Divider(height: 28, color: AppColors.line),
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.hostHint,
                  style: const TextStyle(color: AppColors.faded),
                ),
              ),
              const SizedBox(width: 12),
              GameButton(
                label: strings.hostHere,
                icon: Icons.wifi_tethering,
                onPressed: _hostHere,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    TextInputType? type,
    int? maxLength,
    bool ltr = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: type,
      maxLength: maxLength,
      textDirection: ltr ? TextDirection.ltr : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        counterText: '',
        isDense: true,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class _Lobby extends StatelessWidget {
  const _Lobby({required this.client, required this.hostAddress});

  final RaceClient client;
  final String? hostAddress;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    final ready = client.me?.ready ?? false;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Text(
                    strings.roomCode,
                    style: const TextStyle(color: AppColors.faded),
                  ),
                  SelectableText(
                    strings.number(client.code),
                    style: const TextStyle(
                      fontSize: 46,
                      height: 1.3,
                      fontWeight: FontWeight.bold,
                      color: AppColors.accent,
                    ),
                  ),
                  Text(
                    strings.stageName(client.stage),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  if (hostAddress != null)
                    Text(
                      strings.hostAddress(hostAddress!),
                      textAlign: TextAlign.center,
                    ),
                  if (client.players.length < 2)
                    Text(
                      strings.waitingForPlayers,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.faded),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    children: [
                      for (final player in client.players)
                        _PlayerRow(player, isMe: player.id == client.myId),
                    ],
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: GameButton(
                        label: strings.leave,
                        onPressed: client.leave,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GameButton(
                        label: ready ? strings.notReady : strings.ready,
                        primary: !ready,
                        onPressed: () => client.setReady(!ready),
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

class _PlayerRow extends StatelessWidget {
  const _PlayerRow(this.player, {required this.isMe});

  final OnlinePlayer player;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    final (text, color) = !player.online
        ? (strings.isOffline, AppColors.danger)
        : player.ready
        ? (strings.isReady, AppColors.good)
        : (strings.isWaiting, AppColors.faded);
    final name = isMe ? '${player.name} (${strings.you})' : player.name;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  strings.vehicleName(player.vehicle),
                  style: const TextStyle(color: AppColors.faded, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(text, style: TextStyle(color: color)),
        ],
      ),
    );
  }
}
