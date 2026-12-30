<div dir="rtl">

# معماری

منطق بازی از رابط کاربری جدا است. پوشهٔ `lib/game` هیچ بخشی از Flutter را import نمی‌کند، برای همین تست‌ها یک مرحلهٔ کامل را بدون باز کردن صفحه اجرا می‌کنند.

</div>

```
lib/
  game/       car physics, stages, race rules, ghost
  data/       player profile, purchases, saving
  online/     connection to a race room
  services/   sound and sharing
  drawing/    painters for cars, ground and dust
  screens/    home, garage, settings, game, online
  widgets/    pedals, panels and shared widgets
  app/        theme, texts and AppScope
server/       room server, also used inside the app for local hosting
```

<div dir="rtl">

## جریان یک فریم

1. `Ticker` در `GameScreen` زمان گذشته از فریم قبل را می‌دهد.
2. `Race.update` این زمان را به قدم‌های ثابت ۱/۱۲۰ ثانیه تقسیم می‌کند.
3. در هر قدم `CarBody.step` نیروها را حساب می‌کند و `Race` سوخت، سکه‌ها و شرط پایان را بررسی می‌کند.
4. اتفاق‌ها (سکه، نیترو، پایان) در `Race.events` می‌آیند و صفحه برایشان صدا پخش می‌کند.
5. `RacePainter` وضعیت جدید را رسم می‌کند.

## مدیریت وضعیت

- `PlayerProfile` یک `ChangeNotifier` است و همهٔ اطلاعات ماندگار را دارد. `AppScope` آن را به صفحه‌ها می‌رساند.
- وضعیت یک دور فقط در `Race` است و بعد از خروج از صفحه از بین می‌رود.
- `RaceClient` هم `ChangeNotifier` است و وضعیت اتاق آنلاین را نگه می‌دارد.

چون تعداد وضعیت‌ها کم است، از ابزارهای خود Flutter استفاده شده و بستهٔ جدا برای مدیریت وضعیت لازم نبود.

## چند تصمیم

- **قدم ثابت فیزیک:** اگر فیزیک با زمان فریم حساب شود، پرش و سرعت در گوشی ۳۰ فریمی و ۱۲۰ فریمی فرق می‌کند.
- **فیزیک جدا به جای موتور آماده:** بازی فقط یک ماشین و یک خط زمین دارد. با حدود ۲۵۰ خط کد، رفتار فنر و لاستیک مستقیم قابل تنظیم است.
- **یک متن برای کل ذخیره:** سکه و کالای خریداری‌شده با هم نوشته می‌شوند و خرید نیمه‌کاره ذخیره نمی‌شود.

</div>
