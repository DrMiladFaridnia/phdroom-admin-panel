// lib/app/shared/dialogs/mobile_dialogs/campaign_wheel_dialog_view.dart
//
// DIALOG 01 (موبایل) — «گردونه شانس / کمپین ویژه»
// فقط خود Bottom Sheet؛ استایل از فایل مرجع mobile_dialog_kit.dart.
// با wheel/campaign/remaining واقعی از سرور پر می‌شود (§24/#26)؛
// بدون آرگومان = نسخه demo (route تستی داشبورد §72).

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

class CampaignWheelDialogView extends StatefulWidget {
  const CampaignWheelDialogView({
    super.key,
    this.wheel,
    this.campaign,
    this.remaining,
    this.onSpin,
    this.onMoreInfo,
  });

  final WheelModel? wheel;
  final CampaignModel? campaign;
  final SpinRemainingModel? remaining;
  final VoidCallback? onSpin;
  final VoidCallback? onMoreInfo;

  @override
  State<CampaignWheelDialogView> createState() =>
      _CampaignWheelDialogViewState();
}

class _CampaignWheelDialogViewState extends State<CampaignWheelDialogView> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    final ends = widget.wheel?.endsAt ?? widget.campaign?.endsAt;
    if (ends != null) {
      _ticker = Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.wheel;
    final c = widget.campaign;
    return MobileDialogSheet(
      headerIcon: Icons.casino_rounded,
      title: w?.title ?? c?.title ?? 'گردونه شانس',
      subtitle: (w != null && w.description.isNotEmpty)
          ? w.description
          : 'با هر خرید، شانس برنده شدن جوایز هیجان‌انگیز را داشته باشید!',
      children: [
        // ── Hero: Pill + Countdown (راست) ← Illustration گردونه (چپ) ──
        SizedBox(
          height: 236,
          child: _Hero(
            endsAt: w?.endsAt ?? c?.endsAt,
            pillText: (c?.title ?? '').isNotEmpty ? c!.title : 'کمپین ویژه',
          ),
        ),
        const SizedBox(height: MDialogs.sectionGap - 4),
        Column(
          children: [
            const _ConditionsCard(),
            const SizedBox(height: MDialogs.blockGap + 2),
            _PrizesCard(segments: w?.segments),
            const SizedBox(height: MDialogs.blockGap + 2),
            _UserStatusCard(remaining: widget.remaining),
          ],
        ),
        const SizedBox(height: MDialogs.sectionGap - 2),
        // ── CTA ──
        MDialogPrimaryButton(
          label: widget.remaining != null && widget.remaining!.remainingToday <= 0
              ? 'شانس امروز تمام شد'
              : 'چرخاندن گردونه',
          icon: Icons.autorenew_rounded,
          onPressed: widget.onSpin == null
              ? null
              : () {
                  Navigator.of(context).maybePop();
                  widget.onSpin?.call();
                },
        ),
        const SizedBox(height: 16),
        _FooterLink(onTap: widget.onMoreInfo),
      ],
    );
  }
}

// ============================================================
// HERO — Pill+Countdown (راست) ← Illustration گردونه (چپ)
// ============================================================

class _Hero extends StatelessWidget {
  const _Hero({this.endsAt, this.pillText = 'کمپین ویژه'});

  final DateTime? endsAt;
  final String pillText;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 53,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MDialogPill(
                text: pillText,
                icon: Icons.card_giftcard_rounded,
                colors: MDialogs.pinkPillGrad,
                fontSize: 14,
              ),
              const SizedBox(height: 14),
              _CountdownCard(endsAt: endsAt),
            ],
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(flex: 47, child: _WheelScene()),
      ],
    );
  }
}

class _CountdownCard extends StatelessWidget {
  const _CountdownCard({this.endsAt});

  final DateTime? endsAt;

  @override
  Widget build(BuildContext context) {
    // نمایش شمارش معکوس؛ انقضا خودکار سمت سرور انجام می‌شود (§73).
    var days = '۲۱', hours = '۰۸', minutes = '۴۶', seconds = '۱۲';
    final ends = endsAt?.toLocal();
    if (ends != null) {
      var diff = ends.difference(DateTime.now());
      if (diff.isNegative) diff = Duration.zero;
      days = diff.inDays.toString().padLeft(2, '0').toPersianNumber;
      hours = (diff.inHours % 24).toString().padLeft(2, '0').toPersianNumber;
      minutes = (diff.inMinutes % 60).toString().padLeft(2, '0').toPersianNumber;
      seconds = (diff.inSeconds % 60).toString().padLeft(2, '0').toPersianNumber;
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        color: MDialogs.pinkTint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.schedule_rounded, size: 17, color: MDialogs.crimson),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'زمان باقی‌مانده تا پایان کمپین',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MDialogs.text(12.5, FontWeight.w700, MDialogs.crimson),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              _Cd(value: days, label: 'روز'),
              const SizedBox(width: 5),
              _Cd(value: hours, label: 'ساعت'),
              const SizedBox(width: 5),
              _Cd(value: minutes, label: 'دقیقه'),
              const SizedBox(width: 5),
              _Cd(value: seconds, label: 'ثانیه'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Cd extends StatelessWidget {
  const _Cd({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 60,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: MDialogs.pinkTintDeep,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(value, style: MDialogs.text(21, FontWeight.w800, MDialogs.wine)),
            Text(label, style: MDialogs.text(11, FontWeight.w500, MDialogs.crimson)),
          ],
        ),
      ),
    );
  }
}

class _WheelScene extends StatelessWidget {
  const _WheelScene();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(child: MConfetti(count: 34, seed: 9)),
        Positioned(
          top: 4,
          child: Column(
            children: const [
              MWheelPointer(size: 38),
              SizedBox(height: 2),
              MWheel(size: 200),
            ],
          ),
        ),
        const Positioned(
          bottom: 6,
          left: 0,
          child: MGiftBox(size: 58, color: MDialogs.wheelRed),
        ),
        const Positioned(
          bottom: 0,
          child: MGiftBox(size: 74, color: MDialogs.violetWheel, ribbon: MDialogs.goldBright),
        ),
        const Positioned(
          bottom: 10,
          right: 4,
          child: MGiftBox(size: 52, color: MDialogs.pinkWheel),
        ),
        const Positioned(
          top: 40,
          right: 2,
          child: Icon(Icons.star_rounded, size: 18, color: MDialogs.goldBright),
        ),
        const Positioned(
          top: 6,
          left: 12,
          child: Icon(Icons.star_rounded, size: 13, color: MDialogs.gold),
        ),
      ],
    );
  }
}

// ============================================================
// شرایط شرکت
// ============================================================

class _ConditionsCard extends StatelessWidget {
  const _ConditionsCard();

  static const List<_CondStep> _steps = [
    _CondStep(
      icon: Icons.shopping_cart_rounded,
      bg: MDialogs.pinkTintSoft,
      color: MDialogs.pink,
      n: '۱',
      t: 'خرید بالای\n۱ میلیون تومان',
    ),
    _CondStep(
      icon: Icons.confirmation_number_rounded,
      bg: MDialogs.purpleTint,
      color: MDialogs.purple,
      n: '۲',
      t: 'دریافت\nیک شانس',
    ),
    _CondStep(
      icon: Icons.autorenew_rounded,
      bg: MDialogs.orangeTint,
      color: MDialogs.orange,
      n: '۳',
      t: 'چرخاندن\nگردونه',
    ),
    _CondStep(
      icon: Icons.card_giftcard_rounded,
      bg: MDialogs.greenTint,
      color: MDialogs.green,
      n: '۴',
      t: 'دریافت\nجایزه',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return MDialogCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      borderColor: MDialogs.hairline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MDialogIconSquare(
                icon: Icons.card_giftcard_rounded,
                background: MDialogs.pinkTintSoft,
                color: MDialogs.pink,
                size: 34,
                iconSize: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'شرایط شرکت',
                  style: MDialogs.sectionTitle,
                ),
              ),
              SizedBox(
                width: 118,
                child: Text(
                  'به همین سادگی در کمپین شرکت کنید',
                  textAlign: TextAlign.start,
                  style: MDialogs.text(14, FontWeight.w400, MDialogs.secondary, height: 1.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < _steps.length; i++) ...[
                Expanded(child: _StepNode(step: _steps[i])),
                if (i != _steps.length - 1)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 26),
                    child: Icon(
                      Icons.arrow_back_rounded,
                      size: 18,
                      color: MDialogs.arrowSoft,
                    ),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _CondStep {
  const _CondStep({
    required this.icon,
    required this.bg,
    required this.color,
    required this.n,
    required this.t,
  });
  final IconData icon;
  final Color bg;
  final Color color;
  final String n;
  final String t;
}

class _StepNode extends StatelessWidget {
  const _StepNode({required this.step});

  final _CondStep step;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: step.bg,
              ),
              child: Icon(step.icon, size: 24, color: step.color),
            ),
            Positioned(
              top: -3,
              left: -3,
              child: Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: step.color,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Text(
                  step.n,
                  style: MDialogs.text(11, FontWeight.w800, Colors.white),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          step.t,
          textAlign: TextAlign.center,
          style: MDialogs.text(12, FontWeight.w700, MDialogs.navy, height: 1.6),
        ),
      ],
    );
  }
}

// ============================================================
// جوایز احتمالی
// ============================================================

class _PrizesCard extends StatelessWidget {
  const _PrizesCard({this.segments});

  final List<SegmentModel>? segments;

  static const Map<String, (IconData, Color, Color)> _visuals = {
    'ADDON': (Icons.workspace_premium_rounded, MDialogs.purpleTint, MDialogs.goldSoft),
    'WALLET_CREDIT': (Icons.paid_rounded, MDialogs.goldTint, MDialogs.coinEdge),
    'DISCOUNT': (Icons.sell_rounded, MDialogs.pinkTint, MDialogs.pink),
    'SUBSCRIPTION': (Icons.workspace_premium_rounded, MDialogs.purpleTint, MDialogs.goldSoft),
    'COURSE': (Icons.school_rounded, MDialogs.lightBlue, MDialogs.blue),
    'TEST': (Icons.quiz_rounded, MDialogs.lightBlue, MDialogs.blue),
    'FREE_SPIN': (Icons.autorenew_rounded, MDialogs.purpleTint, MDialogs.purple),
  };

  static const List<(String, IconData, Color, Color)> _demo = [
    ('افزونه اشتراک\nرایگان', Icons.workspace_premium_rounded, MDialogs.purpleTint, MDialogs.goldSoft),
    ('اعتبار کیف پول\nتا ۵ میلیون تومان', Icons.paid_rounded, MDialogs.goldTint, MDialogs.coinEdge),
    ('تخفیف\nتا ۵۰٪', Icons.sell_rounded, MDialogs.pinkTint, MDialogs.pink),
    ('دوره آموزشی\nرایگان', Icons.school_rounded, MDialogs.lightBlue, MDialogs.blue),
  ];

  @override
  Widget build(BuildContext context) {
    final segs = (segments ?? const <SegmentModel>[])
        .where((s) => s.rewardType != 'NOTHING')
        .take(4)
        .toList();
    final tiles = segs.isEmpty
        ? [
            for (final d in _demo)
              (d.$2, d.$3, d.$4, d.$1),
          ]
        : [
            for (final s in segs)
              (
                _visuals[s.rewardType]?.$1 ?? Icons.card_giftcard_rounded,
                _visuals[s.rewardType]?.$2 ?? MDialogs.purpleTint,
                _visuals[s.rewardType]?.$3 ?? MDialogs.purple,
                s.title,
              ),
          ];
    while (tiles.length < 4) {
      final d = _demo[tiles.length % _demo.length];
      tiles.add((d.$2, d.$3, d.$4, d.$1));
    }
    return MDialogCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      borderColor: MDialogs.hairline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MDialogIconSquare(
                icon: Icons.card_giftcard_rounded,
                background: MDialogs.pinkTintSoft,
                color: MDialogs.pink,
                size: 34,
                iconSize: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'جوایز احتمالی',
                  style: MDialogs.sectionTitle,
                ),
              ),
              SizedBox(
                width: 122,
                child: Text(
                  'با شانس خود، یکی از جوایز زیر را برنده شوید',
                  textAlign: TextAlign.start,
                  style: MDialogs.text(12.5, FontWeight.w400, MDialogs.secondary, height: 1.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _Prize(
                    bg: tiles[i].$2,
                    icon: tiles[i].$1,
                    iconColor: tiles[i].$3,
                    title: tiles[i].$4,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Prize extends StatelessWidget {
  const _Prize({required this.bg, required this.icon, required this.iconColor, this.title});

  final Color bg;
  final IconData icon;
  final Color iconColor;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 125,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: Icon(icon, size: 21, color: iconColor),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: Text(
              title ?? _labelFor(icon),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: MDialogs.text(10.5, FontWeight.w700, MDialogs.navy, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  static String _labelFor(IconData icon) {
    if (icon == Icons.workspace_premium_rounded) {
      return 'افزونه اشتراک\nرایگان';
    }
    if (icon == Icons.paid_rounded) {
      return 'اعتبار کیف پول\nتا ۵ میلیون تومان';
    }
    if (icon == Icons.sell_rounded) {
      return 'تخفیف\nتا ۵۰٪';
    }
    return 'دوره آموزشی\nرایگان';
  }
}

// ============================================================
// وضعیت کاربر
// ============================================================

class _UserStatusCard extends StatelessWidget {
  const _UserStatusCard({this.remaining});

  final SpinRemainingModel? remaining;

  @override
  Widget build(BuildContext context) {
    final rem = remaining;
    if (rem == null) {
      // نسخه demo — همان کارت قبلی
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: MDialogs.lightGreen,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: MDialogs.greenBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MDialogCircleCheck(size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'شما شرایط شرکت را دارید.',
                        style: MDialogs.text(21, FontWeight.w800, MDialogs.greenInkSoft),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'تا کنون ۱,۳۵۰,۰۰۰ تومان خرید کرده‌اید.',
                        style: MDialogs.text(14, FontWeight.w500, MDialogs.secondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            MDialogProgressBar(
              factor: 0.96,
              track: MDialogs.progressTrackGreen,
              fillColors: const [MDialogs.greenFill, MDialogs.greenFill],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'هدف ۱,۰۰۰,۰۰۰ تومان',
                  style: MDialogs.text(12.5, FontWeight.w500, MDialogs.greenMuted),
                ),
                const Spacer(),
                Text(
                  '۱,۳۵۰,۰۰۰ تومان',
                  style: MDialogs.text(13.5, FontWeight.w800, MDialogs.greenMuted),
                ),
              ],
            ),
          ],
        ),
      );
    }
    // داده واقعی — شمارش شانس از پاسخ سرور (remaining_spins)
    final factor = rem.maxTotal <= 0
        ? 1.0
        : (rem.usedTotal / rem.maxTotal).clamp(0.0, 1.0).toDouble();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MDialogs.lightGreen,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: MDialogs.greenBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MDialogCircleCheck(size: 36, color: rem.remainingTotal > 0 ? null : MDialogs.orange),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  rem.remainingTotal > 0
                      ? 'شما ${rem.remainingTotal.toPersian} شانس چرخش دارید.'
                      : 'شانس‌های این کمپین استفاده شده است.',
                  style: MDialogs.text(19, FontWeight.w800, MDialogs.greenInkSoft),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          MDialogProgressBar(
            factor: factor,
            track: MDialogs.progressTrackGreen,
            fillColors: const [MDialogs.greenFill, MDialogs.greenFill],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'امروز: ${rem.remainingToday.toPersian} از ${rem.maxDaily.toPersian}',
                style: MDialogs.text(12.5, FontWeight.w500, MDialogs.greenMuted),
              ),
              const Spacer(),
              Text(
                'کل: ${rem.remainingTotal.toPersian} از ${rem.maxTotal.toPersian}',
                style: MDialogs.text(13.5, FontWeight.w800, MDialogs.greenMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// لینک پایین
// ============================================================

class _FooterLink extends StatelessWidget {
  const _FooterLink({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 4),
        child: Row(
          children: [
            const Expanded(
              child: Divider(color: MDialogs.borderSoft, thickness: 1),
            ),
            const SizedBox(width: 12),
            Icon(
              Icons.info_outline_rounded,
              size: 17,
              color: MDialogs.secondary,
            ),
            const SizedBox(width: 6),
            Text(
              'اطلاعات بیشتر و قوانین کمپین',
              style: MDialogs.text(13.5, FontWeight.w600, MDialogs.secondary),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Divider(color: MDialogs.borderSoft, thickness: 1),
            ),
          ],
        ),
      ),
    );
  }
}