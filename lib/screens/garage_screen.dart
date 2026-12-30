import 'package:material_ui/material_ui.dart';

import '../app/app_colors.dart';
import '../app/app_scope.dart';
import '../data/paints.dart';
import '../data/player_profile.dart';
import '../game/models/upgrade.dart';
import '../game/models/vehicle.dart';
import '../services/sound_service.dart';
import '../widgets/common.dart';

class GarageScreen extends StatefulWidget {
  const GarageScreen({super.key});

  @override
  State<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends State<GarageScreen> {
  late VehicleId _shown = AppScope.read(context).profile.vehicle;

  /// A colour that is only being tried on and is not bought yet.
  int? _triedPaint;

  void _show(VehicleId id) {
    AppScope.read(context).profile.selectVehicle(id);
    setState(() {
      _shown = id;
      _triedPaint = null;
    });
  }

  void _tell(PurchaseResult result) {
    final scope = AppScope.read(context);
    // The new level is already visible, so only problems need a message.
    if (result == PurchaseResult.done) {
      scope.sound.play(Sfx.coin);
    } else {
      showMessage(context, scope.strings.purchase(result));
    }
  }

  void _pickPaint(int index) {
    final profile = AppScope.read(context).profile;
    if (profile.ownsPaint(index)) {
      profile.selectPaint(_shown, index);
      setState(() => _triedPaint = null);
    } else {
      setState(() => _triedPaint = index);
    }
  }

  void _buyPaint(int index) {
    final result = AppScope.read(context).profile.buyPaint(_shown, index);
    _tell(result);
    if (result == PurchaseResult.done) setState(() => _triedPaint = null);
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final profile = scope.profile;
    final strings = scope.strings;
    final paint = _triedPaint ?? profile.paintOf(_shown);
    return GamePage(
      title: strings.garage,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  Row(
                    children: [
                      for (final id in VehicleId.values)
                        Expanded(
                          child: _CarTab(
                            id: id,
                            selected: id == _shown,
                            onTap: () => _show(id),
                          ),
                        ),
                    ],
                  ),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: CarPreview(
                        vehicle: _shown,
                        color: Color(paints[paint]),
                      ),
                    ),
                  ),
                  _Stats(profile.specOf(_shown)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: profile.owns(_shown)
                  ? _shop(scope, paint)
                  : _LockedCar(
                      id: _shown,
                      onBuy: () => _tell(profile.buyVehicle(_shown)),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shop(AppScope scope, int paint) {
    final profile = scope.profile;
    final strings = scope.strings;
    return ListView(
      children: [
        for (final type in UpgradeType.values)
          _UpgradeRow(
            type: type,
            level: profile.levelOf(_shown, type),
            onBuy: (level) => _tell(profile.buyUpgrade(_shown, type, level)),
          ),
        _ShopRow(
          title: '${strings.nitro}  ·  ${strings.nitroLeft(profile.nitro)}',
          hint: strings.nitroHint,
          price: profile.nitro < PlayerProfile.maxNitro
              ? PlayerProfile.nitroPrice
              : null,
          onBuy: () => _tell(profile.buyNitro()),
        ),
        const SizedBox(height: 8),
        Text(
          strings.paint,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < paints.length; i++)
              _PaintDot(
                color: Color(paints[i]),
                selected: i == paint,
                owned: profile.ownsPaint(i),
                onTap: () => _pickPaint(i),
              ),
            const Spacer(),
            if (_triedPaint != null)
              _PriceButton(
                price: paintPrice,
                onPressed: () => _buyPaint(_triedPaint!),
              ),
          ],
        ),
      ],
    );
  }
}

class _CarTab extends StatelessWidget {
  const _CarTab({
    required this.id,
    required this.selected,
    required this.onTap,
  });

  final VehicleId id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppColors.accent : AppColors.line,
              width: 2,
            ),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!scope.profile.owns(id)) ...[
                const Icon(Icons.lock, size: 14, color: AppColors.faded),
                const SizedBox(width: 4),
              ],
              Text(
                scope.strings.vehicleName(id),
                style: TextStyle(
                  color: selected ? AppColors.text : AppColors.faded,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats(this.spec);

  final VehicleSpec spec;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).strings;
    final speed = s.number((spec.maxSpeed * 3.6).round());
    final weight = s.number(spec.mass.round());
    final wheel = s.number((spec.wheelRadius * 200).round());
    return Column(
      children: [
        _StatBar(s.speed, spec.maxSpeed / 33, '$speed ${s.kmh}'),
        _StatBar(
          s.acceleration,
          spec.acceleration / 15,
          s.number(spec.acceleration.toStringAsFixed(1)),
        ),
        _StatBar(
          s.grip,
          spec.grip / 1.76,
          s.number(spec.grip.toStringAsFixed(2)),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${s.weight}: $weight ${s.kilograms}   '
            '${s.wheelSize}: $wheel ${s.centimetres}',
            style: const TextStyle(color: AppColors.faded, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class _StatBar extends StatelessWidget {
  const _StatBar(this.label, this.value, this.text);

  final String label;
  final double value;
  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: Text(label, style: const TextStyle(fontSize: 13)),
          ),
          Expanded(
            child: LinearProgressIndicator(
              value: value.clamp(0, 1),
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
              backgroundColor: AppColors.line,
              color: AppColors.accent,
            ),
          ),
          SizedBox(
            width: 122,
            child: Text(
              text,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12, color: AppColors.faded),
            ),
          ),
        ],
      ),
    );
  }
}

class _LockedCar extends StatelessWidget {
  const _LockedCar({required this.id, required this.onBuy});

  final VehicleId id;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          strings.vehicleName(id),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          strings.vehicleHint(id),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.faded),
        ),
        const SizedBox(height: 16),
        _PriceButton(price: vehicles[id]!.price, onPressed: onBuy),
      ],
    );
  }
}

class _UpgradeRow extends StatelessWidget {
  const _UpgradeRow({
    required this.type,
    required this.level,
    required this.onBuy,
  });

  final UpgradeType type;
  final int level;
  final void Function(int level) onBuy;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    return _ShopRow(
      title: '${strings.upgradeName(type)}  ·  ${strings.level(level)}',
      hint: strings.upgradeEffect(type),
      price: nextUpgradePrice(type, level),
      onBuy: () => onBuy(level),
    );
  }
}

class _ShopRow extends StatelessWidget {
  const _ShopRow({
    required this.title,
    required this.hint,
    required this.price,
    required this.onBuy,
  });

  final String title;
  final String hint;

  /// Null when there is nothing more to buy.
  final int? price;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  hint,
                  style: const TextStyle(color: AppColors.faded, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (price != null)
            _PriceButton(price: price!, onPressed: onBuy)
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                strings.full,
                style: const TextStyle(color: AppColors.good),
              ),
            ),
        ],
      ),
    );
  }
}

class _PriceButton extends StatelessWidget {
  const _PriceButton({required this.price, required this.onPressed});

  final int price;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final canPay = scope.profile.coins >= price;
    return Semantics(
      label: scope.strings.buy,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: canPay ? AppColors.accent : AppColors.line,
          foregroundColor: canPay ? AppColors.night : AppColors.faded,
          minimumSize: const Size(84, 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CoinIcon(size: 14),
            const SizedBox(width: 6),
            Text(
              scope.strings.number(price),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaintDot extends StatelessWidget {
  const _PaintDot({
    required this.color,
    required this.selected,
    required this.owned,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final bool owned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.text : AppColors.line,
              width: selected ? 3 : 1,
            ),
          ),
          child: owned
              ? null
              : const Icon(Icons.lock, size: 14, color: AppColors.text),
        ),
      ),
    );
  }
}
