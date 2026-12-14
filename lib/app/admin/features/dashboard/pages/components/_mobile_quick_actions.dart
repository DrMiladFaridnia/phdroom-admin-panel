// lib/app/pages/dashboard/pages/_mobile_consultant_dashboard/components/_mobile_quick_actions.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_mobile_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_mobile_widgets.dart';

class _QuickAction {
  const _QuickAction({
    required this.title,
    required this.icon,
    required this.color,
    this.badge,
  });

  final String title;
  final IconData icon;
  final Color color;
  final String? badge;
}

const List<_QuickAction> _actions = [
  _QuickAction(
    title: 'پیام‌ها',
    icon: IconsaxPlusLinear.message,
    color: Color(0xFFF47A21),
    badge: '۸',
  ),
  _QuickAction(
    title: 'یادداشت جدید',
    icon: IconsaxPlusLinear.note_add,
    color: MobileConsultantColors.blue,
  ),
  _QuickAction(
    title: 'جلسه جدید',
    icon: IconsaxPlusLinear.calendar_add,
    color: MobileConsultantColors.purple,
  ),
  _QuickAction(
    title: 'معرفی جدید',
    icon: IconsaxPlusLinear.user_add,
    color: MobileConsultantColors.green,
  ),
];

class MobileQuickActions extends StatelessWidget {
  const MobileQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MobileSectionHeader(title: 'عملیات سریع'),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < _actions.length; i++)
              Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: i == _actions.length - 1 ? 0 : 8,
                  ),
                  child: _QuickActionCard(action: _actions[i]),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({required this.action});

  final _QuickAction action;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 122,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: MobileConsultantColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MobileConsultantColors.border, width: 1),
        boxShadow: const [MobileConsultantColors.softShadow],
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                MobileCircleIcon(
                  icon: action.icon,
                  color: action.color,
                  size: 44,
                  iconSize: 22,
                ),
                if (action.badge != null)
                  Positioned(
                    top: -3,
                    right: -3,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: MobileConsultantColors.red,
                      ),
                      constraints: const BoxConstraints.tightFor(
                        width: 18,
                        height: 18,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        MobileConsultantText.fa(action.badge!),
                        style: const TextStyle(
                          fontFamily: MobileConsultantText.fontFamily,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              action.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: MobileConsultantText.bodyStrong(12),
            ),
          ],
        ),
      ),
    );
  }
}
