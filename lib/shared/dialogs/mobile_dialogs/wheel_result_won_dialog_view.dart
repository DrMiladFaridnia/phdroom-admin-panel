// lib/app/shared/dialogs/mobile_dialogs/wheel_result_won_dialog_view.dart
//
// DIALOG 03 (موبایل) — «تبریک! جوایز»
// Accent: سبز + طلایی — فقط خود Bottom Sheet.
// با result = پاسخ واقعی spin از بک‌اند (§28/#29)؛ UI فقط نتیجه Grant سرور
// را نمایش می‌دهد و هیچ جایزه‌ای اینجا ساخته نمی‌شود.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

const Map<String, String> _rewardTitles = {
  'WALLET_CREDIT': 'اعتبار کیف پول',
  'DISCOUNT': 'کد تخفیف',
  'ADDON': 'افزوده اشتراک',
  'SUBSCRIPTION': 'اشتراک',
  'COURSE': 'دوره آموزشی',
  'TEST': 'آزمون',
  'FREE_SPIN': 'چرخش رایگان',
};

class WheelResultWonDialogView extends StatelessWidget {
  const WheelResultWonDialogView({super.key, this.result, this.onViewWallet});

  /// نتیجه واقعی spin از سرور؛ null = نسخه demo (route تستی داشبورد).
  final SpinResultModel? result;
  final VoidCallback? onViewWallet;

  bool get _isWalletCredit =>
      (result?.rewardType ?? 'WALLET_CREDIT') == 'WALLET_CREDIT';

  String get _amountText {
    final r = result;
    if (r == null) return '100,000';
    final m = RegExp(r'([0-9][0-9,]*)').firstMatch(r.rewardDisplay)?.group(1);
    if (m != null) return m;
    return r.segmentTitle;
  }

  String get _rewardLabel =>
      _rewardTitles[result?.rewardType ?? ''] ?? 'جایزه';

  @override
  Widget build(BuildContext context) {
    final granted = result?.granted ?? true;
    return MobileDialogSheet(
      headerIcon: Icons.emoji_events_rounded,
      title: 'تبریک!',
      subtitle: result?.rewardDisplay.isNotEmpty ?? false
          ? result!.rewardDisplay
          : '100 هزار تومان اعتبار برنده شدی',
      children: [
        // ── 1. تصویرسازی جایزه ──
        _PrizeScene(amountText: _amountText, unitText: _isWalletCredit ? 'تومان اعتبار' : _rewardLabel),
        // ── 2. پیام موفقیت ──
        Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: MDialogs.greenTint,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 24,
                color: MDialogs.greenBtn,
              ),
              const SizedBox(width: 9),
              Flexible(
                child: Text(
                  granted
                      ? (_isWalletCredit
                          ? 'جایزه به کیف پولت اضافه شد.'
                          : '«$_rewardLabel» برای شما فعال شد.')
                      : 'جایزه ثبت شد؛ فعال‌سازی آن توسط سامانه در حال انجام است.',
                  style: MDialogs.text(17, FontWeight.w700, MDialogs.greenInkSoft),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        // ── 3. دکمه‌ها — فول‌عرض و یک‌شکل ──
        MDialogPrimaryButton(
          label: _isWalletCredit ? 'مشاهده کیف پول' : 'باشه',
          icon: _isWalletCredit ? Icons.chevron_left_rounded : null,
          leadingIcon: false,
          onPressed: () {
            Navigator.of(context).maybePop();
            if (_isWalletCredit) onViewWallet?.call();
          },
        ),
        const SizedBox(height: 10),
        const MDialogSecondaryButton(label: 'بستن'),
      ],
    );
  }
}

// ============================================================
// جعبه بازِ سبز + سکه + Light ray + Confetti + پلاک مبلغ
// ============================================================

class _PrizeScene extends StatelessWidget {
  const _PrizeScene({required this.amountText, required this.unitText});

  final String amountText;
  final String unitText;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 350,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(
            child: MConfetti(
              colors: [MDialogs.greenVivid, MDialogs.gold, MDialogs.goldBright, MDialogs.greenRim],
              count: 44,
              seed: 17,
            ),
          ),
          // پرتوهای نور پشت سکه
          Positioned(
            top: 74,
            child: SizedBox(
              width: 220,
              height: 220,
              child: CustomPaint(painter: _RaysPainter()),
            ),
          ),
          // سکه بیرون‌آمده
          Positioned(
            top: 84,
            child: Column(
              children: [
                const Icon(Icons.star_rounded, size: 24, color: MDialogs.goldBright),
                const SizedBox(height: 2),
                const MCoin(size: 118),
              ],
            ),
          ),
          // جعبه باز
          Positioned(
            bottom: 26,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // درِ بازِ پشت
                Positioned(
                  top: -14,
                  left: -10,
                  child: Transform.rotate(
                    angle: -0.35,
                    child: Container(
                      width: 74,
                      height: 22,
                      decoration: BoxDecoration(
                        color: MDialogs.greenLeaf,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: -14,
                  right: -10,
                  child: Transform.rotate(
                    angle: 0.35,
                    child: Container(
                      width: 74,
                      height: 22,
                      decoration: BoxDecoration(
                        color: MDialogs.greenMid,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
                const MGiftBox(size: 170, color: MDialogs.greenMid),
              ],
            ),
          ),
          // پلاک مبلغ جلوی جعبه
          Positioned(
            bottom: 52,
            child: Container(
              width: 210,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [MDialogs.greenBtnGradTop, MDialogs.greenBtnGradBottom],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: MDialogs.gold, width: 2.5),
                boxShadow: MDialogs.softShadow,
              ),
              child: Column(
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      amountText,
                      style: MDialogs.text(28, FontWeight.w900, Colors.white),
                    ),
                  ),
                  Text(
                    unitText,
                    style: MDialogs.text(13, FontWeight.w600, MDialogs.greenTint),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = MDialogs.gold.withValues(alpha: 0.19)
      ..style = PaintingStyle.fill;
    const rays = 12;
    const step = 2 * math.pi / rays;
    for (var i = 0; i < rays; i++) {
      final a = step * i;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + 110 * math.cos(a - 0.09),
          center.dy + 110 * math.sin(a - 0.09),
        )
        ..lineTo(
          center.dx + 110 * math.cos(a + 0.09),
          center.dy + 110 * math.sin(a + 0.09),
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RaysPainter old) => false;
}