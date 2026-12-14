// lib/app/shared/dialogs/mobile_dialogs/purchase_chance_dialog_view.dart
//
// DIALOG 04 (موبایل) — «کمپین خرید و شانس»
// Accent: سبز زمردی — فقط خود Bottom Sheet.
// با آرگومان‌های واقعی (کمپین/گردونه/باقی‌مانده از سرور) پر می‌شود؛
// اعداد «چقدر دیگر بخر» فقط از بک‌اند می‌آید (§25)؛ بدون آرگومان = demo.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

const Map<String, (IconData, Color, Color, String)> _rewardVisual = {
  'WALLET_CREDIT': (Icons.paid_rounded, MDialogs.coinEdge, MDialogs.goldTint, 'اعتبار کیف پول'),
  'DISCOUNT': (Icons.sell_rounded, MDialogs.pink, MDialogs.pinkTint, 'کد تخفیف'),
  'SUBSCRIPTION': (Icons.star_rounded, MDialogs.goldSoft, MDialogs.goldTintSoft, 'اشتراک'),
  'ADDON': (Icons.extension_rounded, MDialogs.purple, MDialogs.purpleTint, 'افزوده'),
  'COURSE': (Icons.school_rounded, MDialogs.blue, MDialogs.lightBlue, 'دوره آموزشی'),
  'TEST': (Icons.quiz_rounded, MDialogs.greenInk, MDialogs.greenTint, 'آزمون'),
  'FREE_SPIN': (Icons.autorenew_rounded, MDialogs.purpleDeep, MDialogs.purpleTint, 'چرخش رایگان'),
};

class PurchaseChanceDialogView extends StatelessWidget {
  const PurchaseChanceDialogView({
    super.key,
    this.campaign,
    this.wheel,
    this.remaining,
    this.nextChanceText,
    this.onSpin,
  });

  final CampaignModel? campaign;
  final WheelModel? wheel;

  /// باقی‌مانده شانس — پاسخ spin/وضعیت از سرور؛ null یعنی نامعلوم.
  final SpinRemainingModel? remaining;

  /// «برای دریافت یک شانس N تومان دیگر خرید کنید» — عدد فقط از بک‌اند (§25).
  final String? nextChanceText;
  final VoidCallback? onSpin;

  bool get _demo => campaign == null;

  String get _timeLeft {
    final c = campaign;
    if (c == null) return '۵ روز و ۸ ساعت';
    final ends = c.endsAt;
    if (ends == null) return 'بدون مهلت پایانی';
    final now = DateTime.now().toUtc();
    final diff = ends.difference(now);
    if (diff.isNegative) return 'به پایان رسیده';
    final d = diff.inDays;
    final h = diff.inHours % 24;
    if (d > 0) return '${d.toPersian} روز و ${h.toPersian} ساعت';
    return '${h.toPersian} ساعت و ${(diff.inMinutes % 60).toPersian} دقیقه';
  }

  List<Widget> get _prizeRow {
    final segs = (wheel?.segments ?? const <SegmentModel>[])
        .where((s) => s.rewardType != 'NOTHING')
        .take(4)
        .toList();
    if (segs.isEmpty) {
      return const [
        Expanded(child: _MiniPrize(
          icon: Icons.paid_rounded,
          iconColor: MDialogs.coinEdge,
          bg: MDialogs.goldTint,
          title: '۵۰ هزار تومان',
          sub: 'اعتبار کیف پول',
        )),
        SizedBox(width: 7),
        Expanded(child: _MiniPrize(
          icon: Icons.sell_rounded,
          iconColor: MDialogs.pink,
          bg: MDialogs.pinkTint,
          title: '۱۰٪ تخفیف',
          sub: 'برای خرید بعدی',
        )),
        SizedBox(width: 7),
        Expanded(child: _MiniPrize(
          icon: Icons.star_rounded,
          iconColor: MDialogs.goldSoft,
          bg: MDialogs.goldTintSoft,
          title: 'اشتراک ویژه',
          sub: '۱ ماهه',
        )),
        SizedBox(width: 7),
        Expanded(child: _MiniPrize(
          icon: Icons.card_giftcard_rounded,
          iconColor: MDialogs.purple,
          bg: MDialogs.purpleTint,
          title: 'هدیه ویژه',
          sub: 'برندهای منتخب',
        )),
      ];
    }
    final items = <Widget>[];
    for (var i = 0; i < segs.length; i++) {
      final s = segs[i];
      final v = _rewardVisual[s.rewardType] ??
          (Icons.card_giftcard_rounded, MDialogs.purple, MDialogs.purpleTint, 'جایزه');
      if (i > 0) items.add(const SizedBox(width: 7));
      items.add(Expanded(
        child: _MiniPrize(
          icon: v.$1,
          iconColor: v.$2,
          bg: v.$3,
          title: s.title.isEmpty ? v.$4 : s.title,
          sub: v.$4,
        ),
      ));
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final c = campaign;
    final rem = remaining;
    final eligible = rem == null || rem.remainingTotal > 0;
    return MobileDialogSheet(
      headerIcon: Icons.casino_rounded,
      title: c?.title ?? 'کمپین خرید و شانس',
      subtitle: (c?.description != null && c!.description.isNotEmpty)
          ? c.description
          : 'با هر خرید، یک شانس برای برنده شدن جوایز هیجان‌انگیز داشته باش!',
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 1. Illustration ──
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: _ChanceArt(),
            ),
            const SizedBox(height: 14),
            // ── 2. مدت باقی‌مانده ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: MDialogs.greenTint,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 22,
                    color: MDialogs.greenInk,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'مدت باقی‌مانده',
                          style: MDialogs.text(13.5, FontWeight.w500, MDialogs.greenMuted),
                        ),
                        Text(
                          _timeLeft,
                          style: MDialogs.text(21, FontWeight.w800, MDialogs.greenInk),
                        ),
                        if (!_demo && c!.endsAt != null)
                          Text(
                            'تا ${DateHelper.toPersianDateFull(c.endsAt!)}',
                            style: MDialogs.text(11.5, FontWeight.w500, MDialogs.greenMuted),
                          ),
                      ],
                    ),
                  ),
                  if (rem != null)
                    MDialogPill(
                      text: '${rem.remainingTotal.toPersian} شانس',
                      background: MDialogs.greenFill,
                      color: Colors.white,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // ── 3. شرایط شرکت ──
            Row(
              children: [
                Expanded(
                  child: Text(
                    'شرایط شرکت',
                    style: MDialogs.sectionTitle,
                  ),
                ),
                Text(
                  'جزئیات بیشتر',
                  style: MDialogs.text(13.5, FontWeight.w600, mAccent(context)),
                ),
                Icon(Icons.chevron_left_rounded, size: 18, color: mAccent(context)),
              ],
            ),
            const SizedBox(height: 12),
            const Column(
              children: [
                _StepRow(
                  n: '۱',
                  icon: Icons.shopping_cart_rounded,
                  title: 'خرید بالای ۱ میلیون تومان',
                  subtitle: 'از همه کالاها در اپلیکیشن',
                  last: false,
                ),
                _StepRow(
                  n: '۲',
                  icon: Icons.confirmation_number_rounded,
                  title: 'دریافت یک شانس',
                  subtitle: 'به ازای هر ۱ میلیون تومان خرید',
                  last: false,
                ),
                _StepRow(
                  n: '۳',
                  icon: Icons.autorenew_rounded,
                  title: 'چرخاندن گردونه',
                  subtitle: 'و مشاهده نتیجه به صورت آنی',
                  last: false,
                ),
                _StepRow(
                  n: '۴',
                  icon: Icons.card_giftcard_rounded,
                  title: 'دریافت جایزه',
                  subtitle: 'و لذت بردن از خریدهای بعدی',
                  last: true,
                ),
              ],
            ),
            const SizedBox(height: 18),
            // ── 4. جوایز احتمالی ──
            Text(
              'جوایز احتمالی',
              style: MDialogs.sectionTitle,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 96,
              child: Row(children: _prizeRow),
            ),
            const SizedBox(height: 18),
            // ── 5. وضعیت شما ──
            Text(
              'وضعیت شما',
              style: MDialogs.sectionTitle,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: MDialogs.lightGreen,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: MDialogs.greenBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const MDialogCircleCheck(size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          eligible
                              ? 'شما شرایط شرکت را دارید.'
                              : 'شانس‌های این کمپین را استفاده کرده‌اید.',
                          style: MDialogs.text(17, FontWeight.w800, MDialogs.greenInkSoft),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rem != null && rem.remainingToday <= 0 && rem.remainingTotal > 0
                              ? 'امروز به سقف چرخش روزانه رسیدید؛ فردا دوباره تلاش کنید.'
                              : 'با خریدهای بیشتر، شانس برنده شدن شما افزایش می‌یابد!',
                          style: MDialogs.text(13, FontWeight.w400, MDialogs.secondary, height: 1.6),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_demo || (nextChanceText != null && nextChanceText!.isNotEmpty)) ...[
              const SizedBox(height: 12),
              // ── 6. Upsell — عدد از بک‌اند (§25) ──
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: MDialogs.iconGray,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  children: [
                    const MDialogIconSquare(
                      icon: Icons.shopping_cart_rounded,
                      background: Colors.white,
                      color: MDialogs.secondary,
                      size: 38,
                      iconSize: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nextChanceText ?? 'با ۳۰۰ هزار تومان دیگر خرید کنید',
                            style: MDialogs.text(14, FontWeight.w700, MDialogs.navy),
                          ),
                          const Text(
                            'تا شانس بعدی را دریافت کنید.',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              color: MDialogs.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_left_rounded,
                      size: 22,
                      color: MDialogs.muted,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            // ── 7. CTA ──
            MDialogPrimaryButton(
              label: 'چرخاندن گردونه',
              icon: Icons.autorenew_rounded,
              onPressed: () {
                Navigator.of(context).maybePop();
                onSpin?.call();
              },
            ),
          ],
        ),
      ],
    );
  }
}
// ============================================================
// Hero art - small illustration (green gift + wheel)
// ============================================================

class _ChanceArt extends StatelessWidget {
  const _ChanceArt();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 120,
      height: 122,
      child: Stack(
        alignment: Alignment.center,
        children: [
          MConfetti(
            colors: [MDialogs.blue, MDialogs.greenVivid, MDialogs.wheelRed, MDialogs.gold],
            count: 18,
            seed: 2,
          ),
          Positioned(
            top: 0,
            right: 6,
            child: MWheel(
              size: 92,
              segments: MDialogs.emeraldWheelSegments,
              rimColor: MDialogs.greenDeepEmerald,
              innerRimColor: null,
              hubColor: MDialogs.gold,
            ),
          ),
          Positioned(bottom: 0, left: 0, child: MGiftBox(size: 68)),
        ],
      ),
    );
  }
}

// ============================================================
// Step عمودی با خط نقطه‌چین
// ============================================================

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.n,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.last,
  });

  final String n;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ستون شماره + خط نقطه‌چین
        SizedBox(
          width: 36,
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 26),
                child: MDialogStepCircle(
                  number: n,
                  background: MDialogs.greenBtn,
                  textColor: Colors.white,
                  size: 34,
                ),
              ),
              if (!last)
                SizedBox(
                  height: 62,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: _DottedLine(),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 92,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MDialogs.border),
              boxShadow: MDialogs.softShadow,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MDialogs.text(15.5, FontWeight.w800, MDialogs.navy),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MDialogs.text(12.5, FontWeight.w400, MDialogs.stepMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                MDialogIconSquare(
                  icon: icon,
                  background: MDialogs.greenTint,
                  color: MDialogs.greenInk,
                  size: 42,
                  iconSize: 22,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// خط عمودی نقطه‌چین سبز
class _DottedLine extends StatelessWidget {
  const _DottedLine();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(2, double.infinity), painter: _DottedPainter());
  }
}

class _DottedPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = MDialogs.greenPale
      ..strokeWidth = 2;
    const dash = 4.0;
    const gap = 4.0;
    var y = 0.0;
    while (y < size.height) {
      canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, y + dash), p);
      y += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DottedPainter old) => false;
}

// ============================================================
// کارت جایز کوچک
// ============================================================

class _MiniPrize extends StatelessWidget {
  const _MiniPrize({
    required this.icon,
    required this.iconColor,
    required this.bg,
    required this.title,
    required this.sub,
  });

  final IconData icon;
  final Color iconColor;
  final Color bg;
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              maxLines: 1,
              style: MDialogs.text(11.5, FontWeight.w800, MDialogs.navy),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              sub,
              maxLines: 1,
              style: MDialogs.text(10, FontWeight.w500, MDialogs.stepMuted),
            ),
          ),
        ],
      ),
    );
  }
}
