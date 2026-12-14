// lib/app/pages/dashboard/pages/_mobile_consultant_dashboard/components/_mobile_widgets.dart

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_mobile_constants.dart';

/// دایره آیکون نرم
class MobileCircleIcon extends StatelessWidget {
  const MobileCircleIcon({
    super.key,
    required this.icon,
    required this.color,
    this.size = 38,
    this.iconSize = 18,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: MobileConsultantColors.tint(color),
      ),
      child: Icon(icon, size: iconSize, color: color),
    );
  }
}

/// عنوان بخش با لینک سمت چپ
class MobileSectionHeader extends StatelessWidget {
  const MobileSectionHeader({
    super.key,
    required this.title,
    this.linkLabel,
    this.linkColor = MobileConsultantColors.purple,
  });

  final String title;
  final String? linkLabel;
  final Color linkColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(title, style: MobileConsultantText.sectionTitle()),
        ),
        if (linkLabel != null)
          TextButton(
            onPressed: () {},
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              foregroundColor: linkColor,
            ),
            child: Text(
              linkLabel!,
              style: const TextStyle(
                fontFamily: MobileConsultantText.fontFamily,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

/// دو پروفایل دایره‌ای همپوشان
class MobilePairAvatars extends StatelessWidget {
  const MobilePairAvatars({
    super.key,
    required this.primary,
    required this.secondary,
    this.size = 34,
    this.kind = 'neutral',
  });

  final String primary;
  final String secondary;
  final double size;
  final String kind;

  Color get _tint {
    switch (kind) {
      case 'success':
        return MobileConsultantColors.lightGreen;
      case 'waiting':
        return MobileConsultantColors.lightPurple;
      case 'review':
        return MobileConsultantColors.lightOrange;
      default:
        return MobileConsultantColors.lightBlue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + (size * 0.55),
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(right: 0, child: _mini(secondary)),
          Positioned(right: size * 0.55, child: _mini(primary)),
        ],
      ),
    );
  }

  Widget _mini(String name) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _tint,
        border: Border.all(color: MobileConsultantColors.white, width: 2),
      ),
      child: Text(
        name.characters.first,
        style: TextStyle(
          fontFamily: MobileConsultantText.fontFamily,
          fontSize: size * 0.4,
          fontWeight: FontWeight.w700,
          color: MobileConsultantColors.navy,
        ),
      ),
    );
  }
}
