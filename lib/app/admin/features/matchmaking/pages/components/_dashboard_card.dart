// lib/app/pages/dashboard/pages/_matchmaking_dashboard/components/_dashboard_card.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/pages/components/_dashboard_constants.dart';

/// آیکون دایره‌ای نرم (Container) برای هدر کارت‌ها
class DashboardIconBadge extends StatelessWidget {
  const DashboardIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 17,
    this.boxSize = MatchmakingDashboardSpacing.iconCircle,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double boxSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: MatchmakingDashboardColors.soft(color),
      ),
      child: Icon(icon, size: size, color: color),
    );
  }
}

/// سطر «مشاهده همه» پایین کارت‌ها
class DashboardSeeMoreLink extends StatelessWidget {
  const DashboardSeeMoreLink({
    super.key,
    required this.label,
    this.color = MatchmakingDashboardColors.purple,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {},
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 8,
          vertical: 6,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: MatchmakingDashboardTextStyles.link().copyWith(
                color: color,
              ),
            ),
            const SizedBox(width: 8),
            Icon(IconsaxPlusLinear.arrow_left, size: 15, color: color),
          ],
        ),
      ),
    );
  }
}

/// کارت مشترک داشبورد همسان‌گزینی
///
/// پس‌زمینه سفید، حاشیه ظریف، Radius نرم، سایه بسیار ملایم،
/// Hover با حرکت بسیار کم (translateY -1px) و Transition 200ms.
class DashboardCard extends StatefulWidget {
  const DashboardCard({
    super.key,
    required this.title,
    this.icon,
    this.iconColor,
    this.subtitle,
    this.trailing,
    this.actions,
    this.child,
    this.footer,
    this.padding = const EdgeInsets.fromLTRB(
      MatchmakingDashboardSpacing.cardPadding,
      MatchmakingDashboardSpacing.cardPadding - 4,
      MatchmakingDashboardSpacing.cardPadding,
      MatchmakingDashboardSpacing.cardPadding,
    ),
  });

  final String title;
  final IconData? icon;
  final Color? iconColor;
  final String? subtitle;
  final Widget? trailing;

  /// دکمه‌های واقع در سطر بالای کارت (مثلاً فلش‌های تقویم)
  final List<Widget>? actions;

  final Widget? child;
  final Widget? footer;
  final EdgeInsetsGeometry padding;

  @override
  State<DashboardCard> createState() => _DashboardCardState();
}

class _DashboardCardState extends State<DashboardCard> {
  bool _hovered = false;

  void _setHovered(bool value) {
    if (_hovered == value) return;
    // تغییر state به چرخه frame بعدی موکول می‌شود تا در هنگام
    // hit-test دستگاه (mouse_tracker) بازسازی هم‌زمان رخ ندهد.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _hovered != value) {
        setState(() => _hovered = value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovered ? -1 : 0, 0),
        decoration: BoxDecoration(
          color: MatchmakingDashboardColors.white,
          borderRadius: BorderRadius.circular(
            MatchmakingDashboardSpacing.cardRadius,
          ),
          border: Border.all(
            color: MatchmakingDashboardColors.border,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(
                0xFF17213D,
              ).withValues(alpha: _hovered ? 0.05 : 0.03),
              blurRadius: _hovered ? 14 : 8,
              offset: Offset(0, _hovered ? 4 : 2),
              spreadRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: widget.padding, child: _buildHeader(context)),
            if (widget.child != null) ...[
              _divider(),
              Expanded(
                child: Padding(padding: widget.padding, child: widget.child!),
              ),
            ],
            if (widget.footer != null) ...[
              _divider(),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(vertical: 10),
                child: Center(child: widget.footer!),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _divider() {
    return const Divider(
      height: 1,
      thickness: 1,
      color: MatchmakingDashboardColors.border,
    );
  }

  Widget _buildHeader(BuildContext context) {
    final iconWidget = widget.icon == null
        ? null
        : DashboardIconBadge(
            icon: widget.icon!,
            color: widget.iconColor ?? MatchmakingDashboardColors.purple,
          );

    final titleColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.title, style: MatchmakingDashboardTextStyles.cardTitle()),
        if (widget.subtitle != null) ...[
          const SizedBox(height: 3),
          Text(
            widget.subtitle!,
            style: MatchmakingDashboardTextStyles.body(12),
          ),
        ],
      ],
    );

    final titleRow = [
      Expanded(child: titleColumn),
      if (widget.actions != null) ...widget.actions!,
      if (widget.trailing != null) widget.trailing!,
    ];

    return Row(
      children: iconWidget == null
          ? titleRow
          : [iconWidget, const SizedBox(width: 12), ...titleRow],
    );
  }
}
