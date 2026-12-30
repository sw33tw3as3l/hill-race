import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/ghost.dart';
import '../game/models/stage.dart';
import '../game/models/upgrade.dart';
import '../game/models/vehicle.dart';
import '../game/race.dart';
import 'paints.dart';

enum PurchaseResult { done, notEnoughCoins, notAvailable }

class StageRecord {
  const StageRecord({this.distance = 0, this.time});

  final double distance;

  /// Best finish time, or null when the stage was never finished.
  final double? time;
}

/// Coins, garage, records and settings of the player.
///
/// Everything is saved together in one text. This way a purchase can never
/// save the item without also saving the new number of coins.
class PlayerProfile extends ChangeNotifier {
  PlayerProfile(this._prefs) {
    _load();
  }

  static Future<PlayerProfile> open() async =>
      PlayerProfile(await SharedPreferences.getInstance());

  static const nitroPrice = 25;
  static const maxNitro = 9;
  static const _key = 'profile';
  static const _damagedKey = 'profile_damaged';

  final SharedPreferences _prefs;

  int coins = 0;
  int nitro = 1;
  VehicleId vehicle = VehicleId.offroad;
  StageId stage = StageId.hills;
  final Set<VehicleId> _vehicles = {VehicleId.offroad};
  final Map<VehicleId, Map<UpgradeType, int>> _upgrades = {};
  final Set<int> _paints = {0};
  final Map<VehicleId, int> _selectedPaint = {};
  final Map<StageId, StageRecord> _records = {};

  double musicVolume = 0.6;
  double effectsVolume = 0.8;
  bool muted = false;
  String language = 'fa';
  bool showGhost = true;
  String playerName = '';
  String serverAddress = '';

  /// True when the saved data could not be read and the game started fresh.
  bool wasDamaged = false;

  bool owns(VehicleId id) => _vehicles.contains(id);
  bool ownsPaint(int index) => _paints.contains(index);
  int paintOf(VehicleId id) => _selectedPaint[id] ?? 0;
  int levelOf(VehicleId id, UpgradeType type) => _upgrades[id]?[type] ?? 0;
  StageRecord recordOf(StageId id) => _records[id] ?? const StageRecord();

  VehicleSpec specOf(VehicleId id) =>
      applyUpgrades(vehicles[id]!, _upgrades[id] ?? const {});

  void selectVehicle(VehicleId id) {
    if (!owns(id)) return;
    vehicle = id;
    _changed();
  }

  void selectStage(StageId id) {
    stage = id;
    _changed();
  }

  PurchaseResult buyVehicle(VehicleId id) {
    if (owns(id)) return PurchaseResult.notAvailable;
    return _pay(vehicles[id]!.price, () {
      _vehicles.add(id);
      vehicle = id;
    });
  }

  /// [fromLevel] is the level that the player saw on the button. A second
  /// fast tap still has the old level, so it does not buy again.
  PurchaseResult buyUpgrade(VehicleId id, UpgradeType type, int fromLevel) {
    final level = levelOf(id, type);
    final price = nextUpgradePrice(type, level);
    if (!owns(id) || price == null || level != fromLevel) {
      return PurchaseResult.notAvailable;
    }
    return _pay(price, () {
      _upgrades.putIfAbsent(id, () => {})[type] = level + 1;
    });
  }

  PurchaseResult buyNitro() {
    if (nitro >= maxNitro) return PurchaseResult.notAvailable;
    return _pay(nitroPrice, () => nitro++);
  }

  PurchaseResult buyPaint(VehicleId id, int index) {
    if (ownsPaint(index)) return PurchaseResult.notAvailable;
    return _pay(paintPrice, () {
      _paints.add(index);
      _selectedPaint[id] = index;
    });
  }

  void selectPaint(VehicleId id, int index) {
    if (!ownsPaint(index)) return;
    _selectedPaint[id] = index;
    _changed();
  }

  /// Removes one nitro as soon as it is used, not at the end of the race.
  void spendNitro() {
    if (nitro == 0) return;
    nitro--;
    _changed();
  }

  /// Saves the result of a run. Returns true for a new record.
  bool saveResult(Race race, Ghost? ghost) {
    final id = race.stage.id;
    final old = recordOf(id);
    final fasterFinish =
        race.won && (old.time == null || race.time < old.time!);
    final longer = race.distance > old.distance + 0.5;
    _records[id] = StageRecord(
      distance: longer ? race.distance : old.distance,
      time: fasterFinish ? race.time : old.time,
    );
    coins += race.earnedCoins;
    if (fasterFinish && ghost != null) {
      _prefs.setString('ghost_${id.name}', ghost.encode());
    }
    _changed();
    return fasterFinish || (longer && old.time == null);
  }

  Ghost? ghostOf(StageId id) =>
      Ghost.decode(_prefs.getString('ghost_${id.name}'));

  void changeSettings({
    double? musicVolume,
    double? effectsVolume,
    bool? muted,
    String? language,
    bool? showGhost,
    String? playerName,
    String? serverAddress,
  }) {
    this.musicVolume = musicVolume ?? this.musicVolume;
    this.effectsVolume = effectsVolume ?? this.effectsVolume;
    this.muted = muted ?? this.muted;
    this.language = language ?? this.language;
    this.showGhost = showGhost ?? this.showGhost;
    this.playerName = playerName ?? this.playerName;
    this.serverAddress = serverAddress ?? this.serverAddress;
    _changed();
  }

  PurchaseResult _pay(int price, VoidCallback give) {
    if (coins < price) return PurchaseResult.notEnoughCoins;
    coins -= price;
    give();
    _changed();
    return PurchaseResult.done;
  }

  void _changed() {
    _prefs.setString(_key, jsonEncode(_toJson()));
    notifyListeners();
  }

  Map<String, Object?> _toJson() => {
    'coins': coins,
    'nitro': nitro,
    'vehicle': vehicle.name,
    'stage': stage.name,
    'vehicles': [for (final id in _vehicles) id.name],
    'upgrades': {
      for (final entry in _upgrades.entries)
        entry.key.name: {
          for (final part in entry.value.entries) part.key.name: part.value,
        },
    },
    'paints': _paints.toList(),
    'selectedPaint': {
      for (final entry in _selectedPaint.entries) entry.key.name: entry.value,
    },
    'records': {
      for (final entry in _records.entries)
        entry.key.name: {
          'distance': entry.value.distance,
          'time': entry.value.time,
        },
    },
    'musicVolume': musicVolume,
    'effectsVolume': effectsVolume,
    'muted': muted,
    'language': language,
    'showGhost': showGhost,
    'playerName': playerName,
    'serverAddress': serverAddress,
  };

  void _load() {
    final text = _prefs.getString(_key);
    if (text == null) return;
    try {
      _read(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {
      // Keep the unreadable text and start again with a clean profile.
      wasDamaged = true;
      _prefs.setString(_damagedKey, text);
      _reset();
    }
  }

  void _read(Map<String, dynamic> data) {
    coins = data['coins'] as int;
    nitro = data['nitro'] as int;
    for (final name in data['vehicles'] as List) {
      _vehicles.add(VehicleId.values.byName(name as String));
    }
    vehicle = VehicleId.values.byName(data['vehicle'] as String);
    stage = StageId.values.byName(data['stage'] as String);
    (data['upgrades'] as Map<String, dynamic>).forEach((name, parts) {
      _upgrades[VehicleId.values.byName(name)] = {
        for (final part in (parts as Map<String, dynamic>).entries)
          UpgradeType.values.byName(part.key): part.value as int,
      };
    });
    _paints.addAll((data['paints'] as List).cast<int>());
    (data['selectedPaint'] as Map<String, dynamic>).forEach((name, index) {
      _selectedPaint[VehicleId.values.byName(name)] = index as int;
    });
    (data['records'] as Map<String, dynamic>).forEach((name, record) {
      _records[StageId.values.byName(name)] = StageRecord(
        distance: (record['distance'] as num).toDouble(),
        time: (record['time'] as num?)?.toDouble(),
      );
    });
    musicVolume = (data['musicVolume'] as num).toDouble();
    effectsVolume = (data['effectsVolume'] as num).toDouble();
    muted = data['muted'] as bool;
    language = data['language'] as String;
    showGhost = data['showGhost'] as bool;
    playerName = data['playerName'] as String;
    serverAddress = data['serverAddress'] as String;
  }

  void _reset() {
    coins = 0;
    nitro = 1;
    vehicle = VehicleId.offroad;
    stage = StageId.hills;
    _vehicles
      ..clear()
      ..add(VehicleId.offroad);
    _upgrades.clear();
    _paints
      ..clear()
      ..add(0);
    _selectedPaint.clear();
    _records.clear();
  }
}
