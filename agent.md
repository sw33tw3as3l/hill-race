<div dir="rtl">

# راهنمای کار روی مخزن

## ساختار

- `lib/game`: منطق بازی، بدون وابستگی به Flutter
- `lib/data`: پروفایل، خرید و ذخیره
- `lib/online` و `server`: مسابقهٔ آنلاین
- `lib/screens`، `lib/widgets` و `lib/drawing`: رابط و رسم
- `test` و `server/test`: تست‌ها

توضیح کامل در [docs/architecture.md](docs/architecture.md) است.

## دستورها

</div>

```bash
(cd server && dart pub get && dart test)
flutter pub get
dart format lib test server
flutter analyze
flutter test
flutter build apk --release
```

<div dir="rtl">

## قاعده‌ها

- منطق بازی در `lib/game` بماند و ویجت‌ها فقط آن را نشان دهند.
- فیزیک فقط با قدم ثابت `Race.timeStep` جلو برود.
- هر خرید از `PlayerProfile._pay` رد شود.
- متن جدید با هر دو زبان در `lib/app/strings.dart` نوشته شود.
- نام مقدارهای `VehicleId`، `StageId` و `UpgradeType` در ذخیره استفاده شده و نباید عوض شود.
- با تغییر عددهای ماشین یا زمین، تست‌های `balance` اجرا و جدول `docs/modules/vehicles-and-stages.md` به‌روز شود.
- با تغییر پیام‌های آنلاین، سرور، `RaceClient` و `docs/modules/server.md` با هم عوض شوند.
- کلید امضا و `key.properties` وارد مخزن نشود.

## انتشار

نسخه در `pubspec.yaml` و `CHANGELOG.md` نوشته شود و tag با همان شماره push شود.

</div>
