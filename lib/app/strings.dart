import 'package:flutter/widgets.dart';

import '../data/player_profile.dart';
import '../game/models/stage.dart';
import '../game/models/upgrade.dart';
import '../game/models/vehicle.dart';
import '../game/race.dart';
import '../online/race_client.dart';

/// All texts of the app in Persian and English.
class Strings {
  const Strings(String language) : _fa = language != 'en';

  final bool _fa;

  TextDirection get direction => _fa ? TextDirection.rtl : TextDirection.ltr;

  String _t(String fa, String en) => _fa ? fa : en;

  /// Writes the digits in the language of the app.
  String number(Object value) {
    final text = '$value';
    if (!_fa) return text;
    return text
        .replaceAllMapped(
          RegExp('[0-9]'),
          (m) => String.fromCharCode(0x06F0 + int.parse(m[0]!)),
        )
        .replaceAll('.', '٫');
  }

  /// Reads digits that may come from a Persian keyboard.
  static String plainDigits(String text) => text.replaceAllMapped(
    RegExp('[۰-۹٠-٩]'),
    (m) => '${m[0]!.codeUnitAt(0) & 0xF}',
  );

  String time(double seconds) {
    final minutes = seconds ~/ 60;
    final rest = (seconds - minutes * 60).toStringAsFixed(1).padLeft(4, '0');
    return number('$minutes:$rest');
  }

  String metres(double value) => '${number(value.floor())} ${_t('متر', 'm')}';
  String coins(int value) => '${number(value)} ${_t('سکه', 'coins')}';

  String get appName => _t('تپه‌نورد', 'Hill Race');
  String get start => _t('شروع', 'Start');
  String get garage => _t('گاراژ', 'Garage');
  String get online => _t('مسابقهٔ آنلاین', 'Online race');
  String get settings => _t('تنظیمات', 'Settings');
  String get back => _t('بازگشت', 'Back');
  String get noRecord => _t('هنوز رکوردی ندارید', 'No record yet');
  String get damagedSave => _t(
    'اطلاعات ذخیره‌شده خوانده نشد و بازی از اول شروع شد.',
    'Saved data could not be read, so the game started from the beginning.',
  );

  String stageName(StageId id) => switch (id) {
    StageId.hills => _t('تپه‌های خاکی', 'Dirt hills'),
    StageId.ice => _t('جادهٔ یخی', 'Ice road'),
    StageId.swamp => _t('باتلاق', 'Swamp'),
  };

  String stageHint(StageId id) => switch (id) {
    StageId.hills => _t('شیب تند، چسبندگی خوب', 'Steep, good grip'),
    StageId.ice => _t('لغزنده، ترمز طولانی', 'Slippery, long braking'),
    StageId.swamp => _t('گل سنگین و سنگ', 'Heavy mud and rocks'),
  };

  String vehicleName(VehicleId id) => switch (id) {
    VehicleId.offroad => _t('آفرود', 'Off-roader'),
    VehicleId.racer => _t('مسابقه‌ای', 'Racer'),
    VehicleId.rover => _t('مریخ‌نورد', 'Rover'),
  };

  String vehicleHint(VehicleId id) => switch (id) {
    VehicleId.offroad => _t(
      'چرخ بزرگ و دو دیفرانسیل. در گل خوب است ولی کند.',
      'Big wheels, four wheel drive. Good in mud, but slow.',
    ),
    VehicleId.racer => _t(
      'سریع و سبک. در باتلاق گیر می‌کند.',
      'Fast and light. Gets stuck in the swamp.',
    ),
    VehicleId.rover => _t(
      'روی یخ می‌چسبد و در هوا خوب می‌چرخد. پرمصرف.',
      'Sticks to ice, turns well in the air. Uses more fuel.',
    ),
  };

  String get speed => _t('سرعت', 'Speed');
  String get acceleration => _t('شتاب', 'Acceleration');
  String get grip => _t('چسبندگی', 'Grip');
  String get weight => _t('وزن', 'Weight');
  String get wheelSize => _t('اندازهٔ چرخ', 'Wheel size');
  String get kilograms => _t('کیلوگرم', 'kg');
  String get centimetres => _t('سانتی‌متر', 'cm');
  String get kmh => _t('کیلومتر بر ساعت', 'km/h');

  String get upgrades => _t('ارتقا', 'Upgrades');
  String get paint => _t('رنگ', 'Paint');
  String get nitro => _t('نیترو', 'Nitro');
  String upgradeName(UpgradeType type) => switch (type) {
    UpgradeType.engine => _t('موتور', 'Engine'),
    UpgradeType.tires => _t('لاستیک', 'Tires'),
    UpgradeType.suspension => _t('تعلیق', 'Suspension'),
  };
  String upgradeEffect(UpgradeType type) => switch (type) {
    UpgradeType.engine => _t(
      'هر سطح: شتاب ۱۲٪ و سرعت ۷٪ بیشتر',
      'Each level: 12% acceleration, 7% speed',
    ),
    UpgradeType.tires => _t(
      'هر سطح: چسبندگی ۱۰٪ بیشتر، فرورفتن در گل ۱۲٪ کمتر',
      'Each level: 10% more grip, 12% less sinking',
    ),
    UpgradeType.suspension => _t(
      'هر سطح: فنر سفت‌تر و پرش و تکان کمتر',
      'Each level: stiffer springs, less bouncing',
    ),
  };
  String level(int value) => _t(
    'سطح ${number(value)} از ${number(maxUpgradeLevel)}',
    'Level $value of $maxUpgradeLevel',
  );
  String get full => _t('کامل', 'Full');
  String get buy => _t('خرید', 'Buy');
  String get selected => _t('انتخاب‌شده', 'Selected');
  String get preview => _t('پیش‌نمایش', 'Preview');
  String get nitroHint => _t(
    'هر نیترو ۲٫۵ ثانیه ماشین را به جلو هل می‌دهد.',
    'Each nitro pushes the car forward for 2.5 seconds.',
  );
  String nitroLeft(int count) =>
      _t('موجودی: ${number(count)}', 'You have: $count');
  String purchase(PurchaseResult result) => switch (result) {
    PurchaseResult.done => _t('خریداری شد', 'Bought'),
    PurchaseResult.notEnoughCoins => _t('سکهٔ کافی ندارید', 'Not enough coins'),
    PurchaseResult.notAvailable => _t(
      'این مورد قابل خرید نیست',
      'This cannot be bought',
    ),
  };

  String get music => _t('موسیقی', 'Music');
  String get effects => _t('افکت‌ها', 'Effects');
  String get mute => _t('قطع همهٔ صداها', 'Mute all sounds');
  String get ghost => _t('نمایش ماشین شبح', 'Show the ghost car');
  String get ghostHint => _t('بهترین دور قبلی شما', 'Your best earlier run');
  String get language => _t('زبان', 'Language');

  String get gas => _t('گاز', 'Gas');
  String get brake => _t('ترمز', 'Brake');
  String get fuel => _t('سوخت', 'Fuel');
  String get paused => _t('توقف', 'Paused');
  String get resume => _t('ادامه', 'Resume');
  String get restart => _t('شروع دوباره', 'Restart');
  String get exit => _t('خروج', 'Exit');
  String get share => _t('اشتراک‌گذاری', 'Share');
  String get shareFailed =>
      _t('پنجرهٔ اشتراک‌گذاری باز نشد', 'Could not open the share window');
  String get newRecord => _t('رکورد جدید', 'New record');
  String get distance => _t('مسافت', 'Distance');
  String get timeLabel => _t('زمان', 'Time');
  String get earned => _t('سکهٔ این دور', 'Coins earned');
  String get car => _t('خودرو', 'Car');
  String get stage => _t('زمین', 'Stage');

  String resultTitle(RaceStatus status) => switch (status) {
    RaceStatus.finished => _t('به خط پایان رسیدید', 'You finished'),
    RaceStatus.flipped => _t('ماشین چپ کرد', 'The car flipped'),
    RaceStatus.outOfFuel => _t('سوخت تمام شد', 'Out of fuel'),
    _ => '',
  };

  String shareText(Race race) {
    final car = vehicleName(race.vehicle.id);
    final stage = stageName(race.stage.id);
    final distance = metres(race.distance);
    final time = this.time(race.time);
    final coins = this.coins(race.earnedCoins);
    return _t(
      'تپه‌نورد: با $car در «$stage» $distance در $time رفتم و $coins گرفتم.',
      'Hill Race: $distance on $stage with the $car in $time, $coins earned.',
    );
  }

  String get yourName => _t('نام شما', 'Your name');
  String get defaultName => _t('بازیکن', 'Player');
  String get serverAddress => _t('نشانی سرور', 'Server address');
  String get serverMissing =>
      _t('نشانی سرور درست نیست', 'The server address is not valid');
  String get createRoom => _t('ساخت اتاق', 'Create room');
  String get joinRoom => _t('ورود به اتاق', 'Join room');
  String get roomCode => _t('کد اتاق', 'Room code');
  String get hostHere => _t('میزبانی روی همین گوشی', 'Host on this phone');
  String get hostHint => _t(
    'برای دو گوشی روی یک وای‌فای، بدون نیاز به سرور',
    'For two phones on the same Wi-Fi, without a server',
  );
  String get hostFailed => _t(
    'میزبانی شروع نشد. اتصال وای‌فای را بررسی کنید.',
    'Could not start hosting. Check the Wi-Fi connection.',
  );
  String hostAddress(String address) => _t(
    'نشانی برای گوشی دیگر: \u2066$address\u2069',
    'Address for the other phone: $address',
  );
  String get connecting => _t('در حال اتصال…', 'Connecting…');
  String get reconnecting =>
      _t('اتصال قطع شد، تلاش دوباره…', 'Connection lost, trying again…');
  String get waitingForPlayers => _t(
    'کد را به دوستتان بدهید و منتظر بمانید',
    'Give the code to your friend and wait',
  );
  String get ready => _t('آماده‌ام', 'I am ready');
  String get notReady => _t('هنوز نه', 'Not ready');
  String get isReady => _t('آماده', 'Ready');
  String get isWaiting => _t('منتظر', 'Waiting');
  String get isOffline => _t('قطع', 'Offline');
  String get you => _t('شما', 'You');
  String get leave => _t('ترک اتاق', 'Leave room');
  String get waitingForOthers =>
      _t('منتظر پایان کار بقیه…', 'Waiting for the others…');
  String get raceResult => _t('نتیجهٔ مسابقه', 'Race result');
  String get backToRoom => _t('بازگشت به اتاق', 'Back to the room');

  String onlineError(OnlineError error) => switch (error) {
    OnlineError.unreachable => _t(
      'سرور جواب نداد. اینترنت و نشانی را بررسی کنید.',
      'The server did not answer. Check the internet and the address.',
    ),
    OnlineError.notFound => _t(
      'اتاقی با این کد پیدا نشد.',
      'There is no room with this code.',
    ),
    OnlineError.started => _t(
      'مسابقهٔ این اتاق شروع شده است.',
      'The race in this room has already started.',
    ),
    OnlineError.full => _t('اتاق پر است.', 'The room is full.'),
    OnlineError.lost => _t(
      'ارتباط با اتاق قطع شد.',
      'The connection to the room was lost.',
    ),
  };
}
