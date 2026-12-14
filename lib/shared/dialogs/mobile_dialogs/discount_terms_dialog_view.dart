// lib/app/shared/dialogs/mobile_dialogs/discount_terms_dialog_view.dart
//
// DIALOG 05 (موبایل) — «شرایط تخفیف»
// Accent: صورتی + بنفش — فقط خود Bottom Sheet.
// با discount = داده واقعی Discount از سرور (§22)؛ بدون آن نسخه demo (§72).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

class _CondRowData {
  const _CondRowData(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;
}

const Map<String, String> _targetLabels = {
  'ALL': 'همه خریدها',
  'SUBSCRIPTION': 'فقط اشتراک‌ها',
  'PLAN': 'پلن مشخص',
  'COURSE': 'دوره‌ها',
  'CATEGORY': 'دسته مشخص',
  'WALLET_TOPUP': 'شارژ کیف پول',
};

const List<_CondRowData> _demoConditions = [
  _CondRowData(Icons.calendar_month_rounded, 'تاریخ شروع', '۱ شهریور ۱۴۰۴'),
  _CondRowData(Icons.event_busy_rounded, 'تاریخ پایان', '۳۱ شهریور ۱۴۰۴'),
  _CondRowData(Icons.shopping_cart_rounded, 'حداقل خرید', '۱۰۰,۰۰۰ تومان'),
  _CondRowData(Icons.paid_rounded, 'حداکثر تخفیف', '۵۰۰,۰۰۰ تومان'),
  _CondRowData(Icons.widgets_rounded, 'محدوده استفاده', 'فقط اشتراک‌ها'),
  _CondRowData(
    Icons.refresh_rounded,
    'تعداد دفعات قابل استفاده',
    '۱ بار برای هر کاربر',
  ),
];

class DiscountTermsDialogView extends StatelessWidget {
  const DiscountTermsDialogView({super.key, this.discount, this.onUse});

  final DiscountModel? discount;
  final VoidCallback? onUse;

  bool get _demo => discount == null;
  bool get _isPercent => discount?.discountType == 'PERCENT' || _demo;

  String get _percentText {
    final d = discount;
    if (d == null) return '۲۰٪';
    return d.discountType == 'PERCENT'
        ? '${d.value.toInt().toPersian}٪'
        : d.value.toInt().toPersianWithComma;
  }

  String get _badge {
    final d = discount;
    if (d == null) return '%20';
    return d.discountType == 'PERCENT'
        ? '%${d.value.toInt().toPersian}'
        : '٪';
  }

  List<_CondRowData> get _conditions {
    final d = discount;
    if (d == null) return _demoConditions;
    return [
      _CondRowData(
        Icons.calendar_month_rounded,
        'تاریخ شروع',
        d.startsAt != null ? DateHelper.toPersianDateFull(d.startsAt!) : '—',
      ),
      _CondRowData(
        Icons.event_busy_rounded,
        'تاریخ پایان',
        d.endsAt != null
            ? DateHelper.toPersianDateFull(d.endsAt!)
            : 'بدون محدودیت',
      ),
      if (d.minOrderAmount > 0)
        _CondRowData(
          Icons.shopping_cart_rounded,
          'حداقل خرید',
          '${d.minOrderAmount.toPersianWithComma} تومان',
        ),
      if (d.discountType == 'PERCENT' && d.maxAmount > 0)
        _CondRowData(
          Icons.paid_rounded,
          'حداکثر تخفیف',
          '${d.maxAmount.toPersianWithComma} تومان',
        ),
      _CondRowData(
        Icons.widgets_rounded,
        'محدوده استفاده',
        _targetLabels[d.targetType] ?? d.targetType,
      ),
      if (d.usageLimit != null)
        _CondRowData(
          Icons.groups_rounded,
          'سقف کل استفاده',
          '${d.usageLimit!.toPersian} بار',
        ),
      _CondRowData(
        Icons.refresh_rounded,
        'تعداد دفعات قابل استفاده',
        d.perCustomerLimit == null
            ? 'بدون محدودیت برای هر کاربر'
            : '${d.perCustomerLimit!.toPersian} بار برای هر کاربر',
      ),
      if (d.firstPurchaseOnly)
        _CondRowData(
          Icons.fiber_new_rounded,
          'ویژه',
          'فقط اولین خرید',
        ),
    ];
  }

  List<String> get _termsBullets {
    final d = discount;
    if (d == null) {
      return const [
        'این تخفیف قابل استفاده همزمان با سایر تخفیف‌ها نمی‌باشد.',
        'فقط برای خرید یا تمدید اشتراک‌های سایت معتبر است.',
        'در صورت لغو سفارش، کد تخفیف مجدداً قابل استفاده نخواهد بود.',
      ];
    }
    return [
      d.isStackable
          ? 'این تخفیف با سایر تخفیف‌های گروه «${d.stackGroup.isEmpty ? 'پیش‌فرض' : d.stackGroup}» قابل استفاده همزمان است.'
          : 'این تخفیف قابل استفاده همزمان با سایر تخفیف‌ها نمی‌باشد.',
      if (d.code.isNotEmpty)
        'کد تخفیف «${d.code}» را هنگام تکمیل خرید وارد کنید.',
      'در صورت لغو سفارش، کد تخفیف مجدداً قابل استفاده نخواهد بود.',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final d = discount;
    return MobileDialogSheet(
      headerIcon: Icons.local_offer_rounded,
      title: 'شرایط تخفیف',
      subtitle: 'جزئیات و شرایط استفاده از این تخفیف را مشاهده کنید.',
      children: [
        Column(
          children: [
            SizedBox(
              height: 84,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: _HeaderIllustration(badge: _badge),
              ),
            ),
            const SizedBox(height: 2),
            // ── 2. کارت Promo ──
            _PromoCard(
              percentText: _percentText,
              isPercent: d == null || _isPercent,
              title: d?.title ?? 'تخفیف ویژه اشتراک‌ها',
              desc: d == null
                  ? 'فرصتی برای شروع بهتر'
                  : (d.code.isNotEmpty
                      ? 'با کد ${d.code} استفاده شود'
                      : 'تخفیف خودکار روی سبد خرید'),
              code: d == null ? 'START20' : d.code,
            ),
            const SizedBox(height: 16),
            // ── 3. لیست شرایط ──
            MDialogCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                children: [
                  for (var i = 0; i < _conditions.length; i++)
                    MDialogFieldRow(
                      icon: _conditions[i].icon,
                      label: _conditions[i].label,
                      value: _conditions[i].value,
                      showDivider: i != _conditions.length - 1,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // ── 4. شرایط ویژه ──
            _SpecialTerms(bullets: _termsBullets),
            const SizedBox(height: 18),
            // ── 5. CTA ──
            MDialogPrimaryButton(
              label: 'استفاده از تخفیف',
              icon: Icons.percent_rounded,
              onPressed: () {
                final code = discount?.code;
                if (code != null && code.isNotEmpty) {
                  Clipboard.setData(ClipboardData(text: code));
                }
                Navigator.of(context).maybePop();
                onUse?.call();
              },
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// Illustration — Gift + tag + sparkle
// ============================================================

class _HeaderIllustration extends StatelessWidget {
  const _HeaderIllustration({required this.badge});

  final String badge;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        const Spacer(),
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            const MGiftBox(size: 78, color: MDialogs.wheelRed),
            Positioned(
              top: -8,
              right: -12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: MDialogs.alertRed,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    badge,
                    style: MDialogs.text(11, FontWeight.w800, Colors.white),
                  ),
                ),
              ),
            ),
            const Positioned(
              top: -14,
              left: -16,
              child: Icon(Icons.auto_awesome_rounded, size: 14, color: MDialogs.gold),
            ),
            const Positioned(
              top: 10,
              right: -26,
              child: Icon(Icons.auto_awesome_rounded, size: 11, color: MDialogs.goldBright),
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// کارت Promo — درصد/مبلغ + کد (LTR)
// ============================================================

class _PromoCard extends StatelessWidget {
  const _PromoCard({
    required this.percentText,
    required this.isPercent,
    required this.title,
    required this.desc,
    this.code,
  });

  final String percentText;
  final bool isPercent;
  final String title;
  final String desc;
  final String? code;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MDialogs.pinkTint,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // باکس درصد
              Container(
                width: 86,
                height: 86,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: MDialogs.pinkTintDeep,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        percentText,
                        style: MDialogs.text(34, FontWeight.w900, MDialogs.magenta),
                      ),
                    ),
                    Text(
                      isPercent ? 'تخفیف' : 'تومان تخفیف',
                      style: MDialogs.text(12, FontWeight.w600, MDialogs.magenta),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MDialogs.sectionTitle,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      desc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: MDialogs.text(14, FontWeight.w400, MDialogs.secondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (code != null && code!.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'کد تخفیف:',
                  style: MDialogs.text(13.5, FontWeight.w600, MDialogs.secondary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => Clipboard.setData(ClipboardData(text: code!)),
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: MDialogs.pinkBorder, width: 1.4),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              code!,
                              style: MDialogs.text(17, FontWeight.w900, MDialogs.navy).copyWith(
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.copy_all_rounded,
                            size: 20,
                            color: MDialogs.magenta,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// شرایط ویژه
// ============================================================

class _SpecialTerms extends StatelessWidget {
  const _SpecialTerms({required this.bullets});

  final List<String> bullets;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MDialogs.lightBlue,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.description_outlined,
                size: 20,
                color: mAccent(context),
              ),
              const SizedBox(width: 8),
              Text(
                'شرایط ویژه',
                style: MDialogs.sectionTitle,
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final b in bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 6),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: mAccent(context),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      b,
                      style: MDialogs.text(
                        13.5,
                        FontWeight.w500,
                        MDialogs.secondary,
                        height: 1.7,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
