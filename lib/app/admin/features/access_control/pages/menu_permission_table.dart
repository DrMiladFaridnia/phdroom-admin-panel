// کارت‌های دسترسی منو
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_menu_access_response.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/permission_clover.dart';

class MenuPermissionTable extends StatelessWidget {
  final List<MenuPermissionItem> menus;
  final void Function(int menuId, String permission, bool value)
      onPermissionChanged;
  final void Function(String permission, bool value)? onToggleAll;
  final bool readOnly;
  /// AccessActions nested under each menu (keyed by real Menu.id).
  final Map<int, List<MenuPermissionItem>> actionsByMenuId;
  final void Function(int actionId, bool value)? onToggleAction;

  const MenuPermissionTable({
    super.key,
    required this.menus,
    required this.onPermissionChanged,
    this.onToggleAll,
    this.readOnly = false,
    this.actionsByMenuId = const {},
    this.onToggleAction,
  });

  @override
  Widget build(BuildContext context) {
    if (menus.isEmpty) {
      return const _EmptyState(
        title: 'منویی یافت نشد',
        subtitle: 'جستجو یا فیلتر را تغییر دهید',
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        final cross = width < 700
            ? 1
            : width < 1100
                ? 2
                : width < 1500
                    ? 3
                    : 4;
        const gap = 14.0;
        final rows = (menus.length / cross).ceil();
        final bounded = c.maxHeight.isFinite;

        Widget rowAt(int r) {
          final start = r * cross;
          return Padding(
            padding: EdgeInsets.only(bottom: r == rows - 1 ? 0 : gap),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var col = 0; col < cross; col++) ...[
                  if (col > 0) const SizedBox(width: gap),
                  Expanded(
                    child: start + col < menus.length
                        ? _MenuAccessCard(
                            index: start + col,
                            menu: menus[start + col],
                            readOnly: readOnly,
                            onPermissionChanged: onPermissionChanged,
                            actions: actionsByMenuId[
                                    menus[start + col].menuId] ??
                                const [],
                            onToggleAction: onToggleAction,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          );
        }

        if (!bounded) {
          return Column(
            children: [for (var r = 0; r < rows; r++) rowAt(r)],
          );
        }

        return ListView.builder(
          itemCount: rows,
          addAutomaticKeepAlives: false,
          addRepaintBoundaries: true,
          itemBuilder: (context, r) => rowAt(r),
        );
      },
    );
  }
}

class _MenuAccessCard extends StatefulWidget {
  const _MenuAccessCard({
    required this.index,
    required this.menu,
    required this.readOnly,
    required this.onPermissionChanged,
    this.actions = const [],
    this.onToggleAction,
  });

  final int index;
  final MenuPermissionItem menu;
  final bool readOnly;
  final void Function(int, String, bool) onPermissionChanged;
  final List<MenuPermissionItem> actions;
  final void Function(int actionId, bool value)? onToggleAction;

  @override
  State<_MenuAccessCard> createState() => _MenuAccessCardState();
}

class _MenuAccessCardState extends State<_MenuAccessCard> {
  bool _hover = false;

  PermissionFlags get _flags => PermissionFlags(
        view: widget.menu.canView,
        add: widget.menu.canAdd,
        edit: widget.menu.canEdit,
        delete: widget.menu.canDelete,
      );

  @override
  Widget build(BuildContext context) {
    final granted = _flags.granted;
    final seed = (widget.menu.menuId * 37 + widget.index * 13) % 360;
    final accent = HSLColor.fromAHSL(
      1,
      seed.toDouble(),
      0.45,
      Theme.of(context).brightness == Brightness.dark ? 0.55 : 0.48,
    ).toColor();

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hover ? -4.0 : 0.0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Color.alphaBlend(
                accent.withValues(alpha: _hover ? 0.16 : 0.09),
                context.cardBackground,
              ),
              context.cardBackground,
            ],
          ),
          border: Border.all(
            color: Color.alphaBlend(
              accent.withValues(alpha: granted == 4 ? 0.55 : 0.22),
              context.outlineVariant,
            ),
            width: granted == 4 ? 1.6 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: _hover ? 0.22 : 0.08),
              blurRadius: _hover ? 28 : 16,
              offset: Offset(0, _hover ? 14 : 8),
              spreadRadius: -6,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Monogram(
                    icon: widget.menu.iconData ?? Icons.widgets_rounded,
                    accent: accent,
                    index: widget.index,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.menu.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                            color: context.onSurface,
                          ),
                        ),
                        if (widget.menu.url.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              widget.menu.url,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.left,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: context.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _SignalBars(granted: granted),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'سطح دسترسی',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              PermissionClover(
                flags: _flags,
                readOnly: widget.readOnly,
                showLabels: true,
                onChanged: (key, next) {
                  widget.onPermissionChanged(
                    widget.menu.menuId,
                    key.code,
                    next,
                  );
                  setState(() {});
                },
              ),
              if (widget.actions.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'زیر‌اقدام‌ها',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                for (final a in widget.actions)
                  _ActionToggleRow(
                    title: a.title,
                    code: a.url,
                    allowed: a.canView,
                    readOnly: widget.readOnly || widget.onToggleAction == null,
                    onChanged: (v) {
                      widget.onToggleAction?.call(a.menuId, v);
                      setState(() {});
                    },
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionToggleRow extends StatelessWidget {
  const _ActionToggleRow({
    required this.title,
    required this.code,
    required this.allowed,
    required this.readOnly,
    required this.onChanged,
  });

  final String title;
  final String code;
  final bool allowed;
  final bool readOnly;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: context.onSurface,
                  ),
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.left,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 10,
                      color: context.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: allowed,
            onChanged: readOnly ? null : onChanged,
          ),
        ],
      ),
    );
  }
}

class _Monogram extends StatelessWidget {
  const _Monogram({
    required this.icon,
    required this.accent,
    required this.index,
  });

  final IconData icon;
  final Color accent;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent, accent.withValues(alpha: 0.65)],
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.35),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 22),
          Positioned(
            right: 4,
            top: 4,
            child: Text(
              NumberHelper.toPersian(index + 1),
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 8,
                fontWeight: FontWeight.w800,
                color: Colors.white70,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SignalBars extends StatelessWidget {
  const _SignalBars({required this.granted});
  final int granted;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(4, (i) {
        final on = i < granted;
        return Container(
          margin: const EdgeInsetsDirectional.only(start: 2),
          width: 4,
          height: 8.0 + i * 4,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            color: on
                ? const Color(0xFF0D9488)
                : context.outlineVariant.withValues(alpha: 0.5),
          ),
        );
      }),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56),
      child: Column(
        children: [
          CustomPaint(
            size: const Size(88, 88),
            painter: _EmptyPainter(
              color: context.primary.withValues(alpha: 0.35),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: context.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              color: context.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyPainter extends CustomPainter {
  _EmptyPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = color;
    for (var i = 1; i <= 3; i++) {
      canvas.drawCircle(c, size.width * 0.12 * i, p);
    }
    canvas.drawCircle(c, 4, Paint()..color = color);
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3;
      canvas.drawCircle(
        Offset(
          c.dx + math.cos(a) * size.width * 0.36,
          c.dy + math.sin(a) * size.width * 0.36,
        ),
        3,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
