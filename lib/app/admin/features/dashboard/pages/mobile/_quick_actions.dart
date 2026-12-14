// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/mobile/_quick_actions.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_cards.dart';

/// چهار عملیات سریع — یک ردیف ۴ تایی (مثل داشبورد مشاور مرجع)
class MobileQuickActions extends StatelessWidget {
  const MobileQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    final items = _items(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                end: i == items.length - 1 ? 0 : 8,
              ),
              child: _QuickActionCard(item: items[i]),
            ),
          ),
      ],
    );
  }
}

class _QuickActionItem {
  const _QuickActionItem({
    required this.title,
    required this.icon,
    required this.color,
    this.badge,
    this.plus = false,
  });

  final String title;
  final IconData icon;
  final Color color;
  final String? badge;
  final bool plus;
}

List<_QuickActionItem> _items(BuildContext context) => [
  _QuickActionItem(
    title: 'پیام‌ها',
    icon: IconsaxPlusLinear.message,
    color: MobileAdvisorColors.orangeChat(context),
    badge: '۱۲',
  ),
  _QuickActionItem(
    title: 'جلسه جدید',
    icon: IconsaxPlusLinear.calendar_1,
    color: MobileAdvisorColors.purple(context),
    plus: true,
  ),
  _QuickActionItem(
    title: 'پروژه جدید',
    icon: IconsaxPlusLinear.document,
    color: MobileAdvisorColors.blue(context),
    plus: true,
  ),
  _QuickActionItem(
    title: 'معرفی جدید',
    icon: IconsaxPlusLinear.user,
    color: MobileAdvisorColors.green(context),
    plus: true,
  ),
];

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({required this.item});

  final _QuickActionItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 122,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: MobileAdvisorColors.border(context),
          width: MobileAdvisorSpacing.cardBorder,
        ),
        boxShadow: mobileAdvisorSoftShadow(context),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                MobileAdvisorIconCircle(
                  icon: item.icon,
                  color: item.color,
                  size: 44,
                  iconSize: 22,
                ),
                if (item.plus)
                  Positioned(
                    left: -2,
                    bottom: -2,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: item.color,
                        border: Border.all(
                          color: context.cardBackground,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        IconsaxPlusLinear.add,
                        size: 11,
                        color: context.onPrimary,
                      ),
                    ),
                  ),
                if (item.badge != null)
                  Positioned(
                    top: -3,
                    right: -3,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: MobileAdvisorColors.red(context),
                      ),
                      constraints: const BoxConstraints.tightFor(
                        width: 18,
                        height: 18,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        item.badge!,
                        style: TextStyle(
                          fontFamily: MobileAdvisorTextStyles.fontFamily,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: context.onPrimary,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: MobileAdvisorTextStyles.bodyStrong(context, 12),
            ),
          ],
        ),
      ),
    );
  }
}
