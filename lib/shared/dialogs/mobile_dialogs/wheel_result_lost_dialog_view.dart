// lib/app/shared/dialogs/mobile_dialogs/wheel_result_lost_dialog_view.dart
//
// DIALOG 02 (موبایل) — «این بار جایزه‌ای برنده نشدی»
// Accent: سبز/سبز تیره — فقط خود Bottom Sheet.
// با result = پاسخ واقعی spin (§28)؛ شمارش شانس‌ها از remaining_spins سرور.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

class WheelResultLostDialogView extends StatelessWidget {
  const WheelResultLostDialogView({super.key, this.result, this.onRetry});

  final SpinResultModel? result;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final r = result;
    return MobileDialogSheet(
      headerIcon: Icons.casino_rounded,
      title: 'این بار جایزه‌ای برنده نشدی',
      subtitle: r != null && r.segmentTitle.isNotEmpty
          ? '«${r.segmentTitle}» — اما هنوز شانس‌های بعدی منتظر تو هستند.'
          : 'اما هنوز شانس‌های بعدی منتظر تو هستند.',
      children: [
        const _WheelGraphic(),
        Column(
          children: [
            const SizedBox(height: 8),
            Text(
              'با خریدهای بعدی دوباره شانس خودت را امتحان کن.',
              textAlign: TextAlign.center,
              style: MDialogs.text(14, FontWeight.w400, MDialogs.muted),
            ),
            const SizedBox(height: 18),
            _NextChanceCard(remaining: r?.remaining),
            const SizedBox(height: 18),
            MDialogPrimaryButton(
              label: r != null && r.remaining.remainingToday <= 0
                  ? 'فهمیدم'
                  : 'تلاش دوباره',
              icon: Icons.refresh_rounded,
              onPressed: () {
                Navigator.of(context).maybePop();
                if (r == null || r.remaining.remainingToday > 0) {
                  onRetry?.call();
                }
              },
            ),
            const SizedBox(height: 10),
            const MDialogSecondaryButton(label: 'بستن'),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// گرافیک بالای دیالوگ — نیمه Wheel سبز
// ============================================================

class _WheelGraphic extends StatelessWidget {
  const _WheelGraphic();

  @override
  Widget build(BuildContext context) {
    // هندسه واقعی: گردونه ۳۰۰px با مرکز در y=150 کادر؛ سگمنت مرکزی (کرم)
    // رو به بالا است و نشان نتیجه دقیقاً روی هابِ مرکزِ خود گردونه می‌نشیند.
    return SizedBox(
      height: 250,
      child: Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.hardEdge,
        children: [
          const Positioned.fill(child: MConfetti(
            colors: [MDialogs.greenVivid, MDialogs.gold, MDialogs.greenRim, MDialogs.greenPale],
            count: 30,
            seed: 4,
          )),
          Positioned(
            top: 34,
            child: SizedBox(
              width: 300,
              height: 300,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  const MWheel(
                    size: 300,
                    segments: MDialogs.lostWheelSegments,
                    rimColor: MDialogs.greenRim,
                    innerRimColor: MDialogs.greenPale,
                    hubColor: MDialogs.gold,
                  ),
                  // آیکن‌های سگمنت‌های کناری روی شعاع ۰.۶۲ و ±۴۵° نسبت به بالا
                  Positioned(
                    top: 88,
                    left: 82,
                    child: Transform.rotate(
                      angle: -0.78,
                      child: const Icon(
                        Icons.card_giftcard_outlined,
                        size: 22,
                        color: MDialogs.greenTint,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 88,
                    right: 82,
                    child: Transform.rotate(
                      angle: 0.78,
                      child: const Icon(
                        Icons.star_outline_rounded,
                        size: 22,
                        color: MDialogs.greenTint,
                      ),
                    ),
                  ),
                  // نشان نتیجه — وسطِ خودِ گردونه (روی هاب)
                  Positioned(
                    top: 118,
                    left: 94,
                    child: SizedBox(
                      width: 112,
                      child: Column(
                        children: const [
                          MResultBadge(),
                          SizedBox(height: 3),
                          Text(
                            'این بار نشد',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: MDialogs.greenInkDeep,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Pointer — نوکش روی لبه‌ی بالایی حلقه‌ی گردونه
          const Positioned(
            top: 24,
            child: MWheelPointer(size: 46, color: MDialogs.greenPointer),
          ),
        ],
      ),
    );
  }
}

/// دایره نتیجه (تیک/نغز) روی هابِ گردونه
class MResultBadge extends StatelessWidget {
  const MResultBadge({super.key, this.size = 56, this.icon = Icons.sentiment_dissatisfied_rounded});

  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: MDialogs.gold, width: 3),
        boxShadow: MDialogs.softShadow,
      ),
      child: Icon(icon, size: size * 0.55, color: MDialogs.greenRim),
    );
  }
}

// ============================================================
// کارت «تا شانس بعدی»
// ============================================================

class _NextChanceCard extends StatelessWidget {
  const _NextChanceCard({this.remaining});

  final SpinRemainingModel? remaining;

  @override
  Widget build(BuildContext context) {
    final rem = remaining;
    final today = rem == null
        ? '۳ خرید دیگر'
        : '${rem.remainingToday.toPersian} شانس امروز • ${rem.remainingTotal.toPersian} از کل';
    final filled = rem == null ? 2 : (rem.usedTotal).clamp(0, 5);
    return Container(
      height: 105,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: MDialogs.greenTint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MDialogIconSquare(
                icon: Icons.card_giftcard_rounded,
                background: MDialogs.greenTintDeep,
                color: MDialogs.greenInkSoft,
                size: 40,
                iconSize: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تا شانس بعدی',
                      style: MDialogs.text(13.5, FontWeight.w500, MDialogs.greenMuted),
                    ),
                    Text(
                      today,
                      style: MDialogs.text(15.5, FontWeight.w800, MDialogs.greenInkDeep),
                    ),
                  ],
                ),
              ),
              Text(
                'با هر خرید،\nیک قدم نزدیک‌تر!',
                textAlign: TextAlign.start,
                style: MDialogs.text(
                  12,
                  FontWeight.w500,
                  MDialogs.muted,
                  height: 1.7,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              for (var i = 0; i < 5; i++)
                Expanded(
                  child: Container(
                    height: 8,
                    margin: EdgeInsetsDirectional.only(end: i == 4 ? 0 : 6),
                    decoration: BoxDecoration(
                        color: i < filled ? MDialogs.greenFill : MDialogs.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}