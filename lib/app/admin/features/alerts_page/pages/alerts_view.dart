// 🐦 Flutter imports:
import 'dart:ui';

import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:responsive_framework/responsive_framework.dart' as rf;

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/generated/l10n.dart' as l;
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';

class AlertsView extends StatefulWidget {
  const AlertsView({super.key});

  @override
  State<AlertsView> createState() => _AlertsViewState();
}

class _AlertsViewState extends State<AlertsView> {
  /// 0 = همه، 1 = توپر، 2 = نرم، 3 = طرح‌دار
  int _filter = 0;

  final Set<String> _dismissed = {};

  void _dismiss(String id) => setState(() => _dismissed.add(id));

  void _restoreAll() => setState(() => _dismissed.clear());

  @override
  Widget build(BuildContext context) {
    final lang = l.S.of(context);
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 720;
    final isTablet = width >= 720 && width < 1100;

    final pad = rf.ResponsiveValue<double>(
      context,
      conditionalValues: const [
        rf.Condition.between(start: 0, end: 480, value: 12),
        rf.Condition.between(start: 481, end: 720, value: 14),
        rf.Condition.between(start: 721, end: 1100, value: 18),
      ],
      defaultValue: 22,
    ).value;

    final samples = _buildSamples(lang);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // اتمسفر پس‌زمینه
          const Positioned.fill(child: _AlertsAtmosphere()),
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad, pad, pad, pad * 1.4),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _HeroHeader(
                      isMobile: isMobile,
                      onRestore: _dismissed.isEmpty ? null : _restoreAll,
                      dismissedCount: _dismissed.length,
                    ),
                    SizedBox(height: isMobile ? 16 : 22),
                    _FilterChips(
                      filter: _filter,
                      onChanged: (v) => setState(() => _filter = v),
                      labels: [
                        lang.alerts,
                        lang.solidAlerts,
                        lang.leftBorderAlerts,
                        lang.outlineAlerts,
                      ],
                    ),
                    SizedBox(height: isMobile ? 18 : 24),

                    // ── Solid ──
                    if (_filter == 0 || _filter == 1) ...[
                      _SectionShell(
                        accent: AcnooAppColors.kPrimary600,
                        icon: Icons.gradient_rounded,
                        title: lang.solidAlerts,
                        subtitle: isMobile
                            ? null
                            : 'گرادیان عمیق، سایهٔ رنگی و کنتراست بالا برای پیام‌های فوری',
                        child: _AlertGrid(
                          isMobile: isMobile,
                          isTablet: isTablet,
                          columns: isMobile ? 1 : 2,
                          children: [
                            for (final s in samples)
                              if (!_dismissed.contains('solid-${s.id}'))
                                _AnimatedAlert(
                                  key: ValueKey('solid-${s.id}'),
                                  child: AcnooAlertTile.solid(
                                    s.message,
                                    title: s.title,
                                    backgroundColor: s.color,
                                    icon: s.icon,
                                    onClose: () => _dismiss('solid-${s.id}'),
                                    action: s.hasAction
                                        ? AcnooAlertAction(
                                            label: 'مشاهده',
                                            filled: true,
                                            onPressed: () {},
                                          )
                                        : null,
                                  ),
                                ),
                          ],
                        ),
                      ),
                      SizedBox(height: isMobile ? 16 : 20),
                    ],

                    // ── Soft + Outline side by side on desktop ──
                    if (_filter == 0) ...[
                      if (isMobile) ...[
                        _SectionShell(
                          accent: AcnooAppColors.kInfo,
                          icon: Icons.view_sidebar_rounded,
                          title: lang.leftBorderAlerts,
                          child: _AlertGrid(
                            isMobile: true,
                            isTablet: false,
                            columns: 1,
                            children: [
                              for (final s in samples)
                                if (!_dismissed.contains('soft-${s.id}'))
                                  _AnimatedAlert(
                                    key: ValueKey('soft-${s.id}'),
                                    child: AcnooAlertTile.border(
                                      s.message,
                                      title: s.title,
                                      backgroundColor: s.color,
                                      icon: s.icon,
                                      onClose: () => _dismiss('soft-${s.id}'),
                                    ),
                                  ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _SectionShell(
                          accent: AcnooAppColors.kHatefTeal,
                          icon: Icons.crop_free_rounded,
                          title: lang.outlineAlerts,
                          child: _AlertGrid(
                            isMobile: true,
                            isTablet: false,
                            columns: 1,
                            children: [
                              for (final s in samples)
                                if (!_dismissed.contains('outline-${s.id}'))
                                  _AnimatedAlert(
                                    key: ValueKey('outline-${s.id}'),
                                    child: AcnooAlertTile.outline(
                                      s.message,
                                      title: s.title,
                                      backgroundColor: s.color,
                                      icon: s.icon,
                                      onClose: () =>
                                          _dismiss('outline-${s.id}'),
                                      action: s.id == 'warning'
                                          ? AcnooAlertAction(
                                              label: 'بررسی',
                                              color: s.color,
                                              onPressed: () {},
                                            )
                                          : null,
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ] else
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _SectionShell(
                                  accent: AcnooAppColors.kInfo,
                                  icon: Icons.view_sidebar_rounded,
                                  title: lang.leftBorderAlerts,
                                  subtitle:
                                      'پس‌زمینهٔ نرم + ریل تاکیدی و آیکن پاد',
                                  child: _AlertGrid(
                                    isMobile: false,
                                    isTablet: isTablet,
                                    columns: 1,
                                    children: [
                                      for (final s in samples)
                                        if (!_dismissed
                                            .contains('soft-${s.id}'))
                                          _AnimatedAlert(
                                            key: ValueKey('soft-${s.id}'),
                                            child: AcnooAlertTile.border(
                                              s.message,
                                              title: s.title,
                                              backgroundColor: s.color,
                                              icon: s.icon,
                                              onClose: () =>
                                                  _dismiss('soft-${s.id}'),
                                            ),
                                          ),
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(width: isTablet ? 14 : 18),
                              Expanded(
                                child: _SectionShell(
                                  accent: AcnooAppColors.kHatefTeal,
                                  icon: Icons.crop_free_rounded,
                                  title: lang.outlineAlerts,
                                  subtitle:
                                      'حاشیهٔ ظریف و سطح شیشه‌ای برای زمینهٔ روشن',
                                  child: _AlertGrid(
                                    isMobile: false,
                                    isTablet: isTablet,
                                    columns: 1,
                                    children: [
                                      for (final s in samples)
                                        if (!_dismissed
                                            .contains('outline-${s.id}'))
                                          _AnimatedAlert(
                                            key: ValueKey('outline-${s.id}'),
                                            child: AcnooAlertTile.outline(
                                              s.message,
                                              title: s.title,
                                              backgroundColor: s.color,
                                              icon: s.icon,
                                              onClose: () =>
                                                  _dismiss('outline-${s.id}'),
                                              action: s.id == 'warning'
                                                  ? AcnooAlertAction(
                                                      label: 'بررسی',
                                                      color: s.color,
                                                      onPressed: () {},
                                                    )
                                                  : null,
                                            ),
                                          ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ] else if (_filter == 2) ...[
                      _SectionShell(
                        accent: AcnooAppColors.kInfo,
                        icon: Icons.view_sidebar_rounded,
                        title: lang.leftBorderAlerts,
                        child: _AlertGrid(
                          isMobile: isMobile,
                          isTablet: isTablet,
                          columns: isMobile ? 1 : 2,
                          children: [
                            for (final s in samples)
                              if (!_dismissed.contains('soft-${s.id}'))
                                _AnimatedAlert(
                                  key: ValueKey('soft-${s.id}'),
                                  child: AcnooAlertTile.border(
                                    s.message,
                                    title: s.title,
                                    backgroundColor: s.color,
                                    icon: s.icon,
                                    onClose: () => _dismiss('soft-${s.id}'),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ] else if (_filter == 3) ...[
                      _SectionShell(
                        accent: AcnooAppColors.kHatefTeal,
                        icon: Icons.crop_free_rounded,
                        title: lang.outlineAlerts,
                        child: _AlertGrid(
                          isMobile: isMobile,
                          isTablet: isTablet,
                          columns: isMobile ? 1 : 2,
                          children: [
                            for (final s in samples)
                              if (!_dismissed.contains('outline-${s.id}'))
                                _AnimatedAlert(
                                  key: ValueKey('outline-${s.id}'),
                                  child: AcnooAlertTile.outline(
                                    s.message,
                                    title: s.title,
                                    backgroundColor: s.color,
                                    icon: s.icon,
                                    onClose: () =>
                                        _dismiss('outline-${s.id}'),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ],

                    SizedBox(height: isMobile ? 16 : 22),

                    // بنر تعاملی ویژه
                    _SpotlightBanner(
                      isMobile: isMobile,
                      theme: theme,
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<_AlertSample> _buildSamples(l.S lang) {
    return [
      _AlertSample(
        id: 'primary',
        title: 'اعلان سیستمی',
        message: lang.thisIsAPrimaryAlert,
        color: AcnooAppColors.kPrimary600,
        icon: Icons.notifications_active_rounded,
        hasAction: true,
      ),
      _AlertSample(
        id: 'secondary',
        title: 'یادآوری',
        message: lang.thisIsASecondaryAlert,
        color: AcnooAppColors.kSecondaryBtnColor,
        icon: Icons.campaign_rounded,
      ),
      _AlertSample(
        id: 'success',
        title: 'عملیات موفق',
        message: lang.thisIsASuccessAlert,
        color: AcnooAppColors.kSuccess,
        icon: Icons.check_circle_rounded,
      ),
      _AlertSample(
        id: 'warning',
        title: 'نیاز به توجه',
        message: lang.thisIsAWarningAlert,
        color: AcnooAppColors.kWarning,
        icon: Icons.warning_amber_rounded,
      ),
      _AlertSample(
        id: 'info',
        title: 'اطلاع‌رسانی',
        message: lang.thisIsAInfoAlert,
        color: AcnooAppColors.kInfo,
        icon: Icons.info_rounded,
      ),
      _AlertSample(
        id: 'danger',
        title: 'اقدام فوری',
        message: lang.thisIsADangerAlert,
        color: AcnooAppColors.kError,
        icon: Icons.error_rounded,
      ),
    ];
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Models
// ═══════════════════════════════════════════════════════════════════════════

class _AlertSample {
  const _AlertSample({
    required this.id,
    required this.title,
    required this.message,
    required this.color,
    required this.icon,
    this.hasAction = false,
  });

  final String id;
  final String title;
  final String message;
  final Color color;
  final IconData icon;
  final bool hasAction;
}

// ═══════════════════════════════════════════════════════════════════════════
//  Atmosphere
// ═══════════════════════════════════════════════════════════════════════════

class _AlertsAtmosphere extends StatelessWidget {
  const _AlertsAtmosphere();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    const Color(0xFF0B1220),
                    const Color(0xFF102A36),
                    const Color(0xFF0E1A28),
                  ]
                : [
                    const Color(0xFFF3F8FB),
                    const Color(0xFFECF6F4),
                    const Color(0xFFF7F4EF),
                  ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -80,
              right: -40,
              child: _Blob(
                size: 260,
                color: AcnooAppColors.kPrimary600
                    .withValues(alpha: isDark ? 0.18 : 0.10),
              ),
            ),
            Positioned(
              top: 180,
              left: -60,
              child: _Blob(
                size: 220,
                color: AcnooAppColors.kHatefTeal
                    .withValues(alpha: isDark ? 0.16 : 0.08),
              ),
            ),
            Positioned(
              bottom: 40,
              right: 80,
              child: _Blob(
                size: 180,
                color: AcnooAppColors.kWarning
                    .withValues(alpha: isDark ? 0.10 : 0.05),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 48, sigmaY: 48),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Hero
// ═══════════════════════════════════════════════════════════════════════════

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({
    required this.isMobile,
    required this.onRestore,
    required this.dismissedCount,
  });

  final bool isMobile;
  final VoidCallback? onRestore;
  final int dismissedCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(isMobile ? 18 : 22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: EdgeInsetsDirectional.fromSTEB(
            isMobile ? 16 : 22,
            isMobile ? 16 : 20,
            isMobile ? 16 : 22,
            isMobile ? 16 : 20,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(isMobile ? 18 : 22),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: isDark
                  ? [
                      Colors.white.withValues(alpha: 0.08),
                      Colors.white.withValues(alpha: 0.03),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.78),
                      Colors.white.withValues(alpha: 0.52),
                    ],
            ),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : Colors.white.withValues(alpha: 0.85),
            ),
            boxShadow: [
              BoxShadow(
                color: AcnooAppColors.kHatefInk.withValues(alpha: 0.06),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: isMobile ? 48 : 56,
                height: isMobile ? 48 : 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF1DA5D2),
                      Color(0xFF12505F),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AcnooAppColors.kPrimary600.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                  size: isMobile ? 24 : 28,
                ),
              ),
              SizedBox(width: isMobile ? 12 : 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'سیستم آلرت حرفه‌ای',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: isMobile ? 17 : 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        height: 1.25,
                        color: isDark
                            ? Colors.white
                            : AcnooAppColors.kHatefInk,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isMobile
                          ? 'سه سبک مدرن · واکنش‌گرا · قابل بستن'
                          : 'سه گویش بصری (توپر، نرم، طرح‌دار) با آیکن پاد، ریل تاکیدی، اکشن و انیمیشن — برای موبایل و دسکتاپ.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: isMobile ? 12.5 : 13.5,
                        height: 1.5,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.7)
                            : AcnooAppColors.kHatefSlate,
                      ),
                    ),
                    if (onRestore != null) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AcnooAppColors.kWarning
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: AcnooAppColors.kWarning
                                    .withValues(alpha: 0.25),
                              ),
                            ),
                            child: Text(
                              '$dismissedCount بسته شده',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AcnooAppColors.kWarning,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: onRestore,
                            icon: const Icon(Icons.restart_alt_rounded, size: 16),
                            label: const Text('بازیابی همه'),
                            style: TextButton.styleFrom(
                              foregroundColor: AcnooAppColors.kPrimary600,
                              backgroundColor: AcnooAppColors.kPrimary600
                                  .withValues(alpha: 0.10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Filter chips
// ═══════════════════════════════════════════════════════════════════════════

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.filter,
    required this.onChanged,
    required this.labels,
  });

  final int filter;
  final ValueChanged<int> onChanged;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _Chip(
              label: labels[i],
              selected: filter == i,
              onTap: () => onChanged(i),
              isDark: isDark,
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.isDark,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: selected
                ? const LinearGradient(
                    colors: [Color(0xFF1DA5D2), Color(0xFF157A9A)],
                  )
                : null,
            color: selected
                ? null
                : isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.white.withValues(alpha: 0.72),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : isDark
                      ? Colors.white.withValues(alpha: 0.10)
                      : const Color(0xFFE4EAF2),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AcnooAppColors.kPrimary600.withValues(alpha: 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected
                  ? Colors.white
                  : isDark
                      ? Colors.white.withValues(alpha: 0.85)
                      : AcnooAppColors.kHatefInk,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Section shell
// ═══════════════════════════════════════════════════════════════════════════

class _SectionShell extends StatelessWidget {
  const _SectionShell({
    required this.accent,
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
  });

  final Color accent;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isMobile = MediaQuery.sizeOf(context).width < 720;

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(isMobile ? 16 : 20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE8EEF5),
        ),
        boxShadow: [
          BoxShadow(
            color: AcnooAppColors.kHatefInk.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              isMobile ? 14 : 18,
              isMobile ? 14 : 16,
              isMobile ? 14 : 18,
              0,
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    color: accent.withValues(alpha: 0.12),
                    border: Border.all(color: accent.withValues(alpha: 0.22)),
                  ),
                  child: Icon(icon, size: 18, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: isMobile ? 14.5 : 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                          color: isDark
                              ? Colors.white
                              : AcnooAppColors.kHatefInk,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.55)
                                : AcnooAppColors.kHatefSlate,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            thickness: 1,
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0xFFEEF2F7),
          ),
          Padding(
            padding: EdgeInsets.all(isMobile ? 12 : 16),
            child: child,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Grid + animation
// ═══════════════════════════════════════════════════════════════════════════

class _AlertGrid extends StatelessWidget {
  const _AlertGrid({
    required this.isMobile,
    required this.isTablet,
    required this.columns,
    required this.children,
  });

  final bool isMobile;
  final bool isTablet;
  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) {
      return const _EmptyRestoredHint();
    }

    final gap = isMobile ? 10.0 : 12.0;

    if (columns <= 1) {
      return Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            children[i],
          ],
        ],
      );
    }

    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      final slice = children.sublist(
        i,
        (i + columns).clamp(0, children.length),
      );
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var j = 0; j < columns; j++) ...[
              if (j > 0) SizedBox(width: gap),
              Expanded(
                child: j < slice.length ? slice[j] : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
      if (i + columns < children.length) {
        rows.add(SizedBox(height: gap));
      }
    }
    return Column(children: rows);
  }
}

class _AnimatedAlert extends StatelessWidget {
  const _AnimatedAlert({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 12),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _EmptyRestoredHint extends StatelessWidget {
  const _EmptyRestoredHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AcnooAppColors.kPrimary600.withValues(alpha: 0.2),
          style: BorderStyle.solid,
        ),
        color: AcnooAppColors.kPrimary600.withValues(alpha: 0.04),
      ),
      child: Column(
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 28,
            color: AcnooAppColors.kPrimary600.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 8),
          Text(
            'همهٔ آلرت‌های این بخش بسته شدند',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: AcnooAppColors.kHatefSlate,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'از دکمهٔ «بازیابی همه» در بالای صفحه استفاده کنید',
            style: TextStyle(
              fontSize: 12,
              color: AcnooAppColors.kHatefSlate.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Spotlight banner
// ═══════════════════════════════════════════════════════════════════════════

class _SpotlightBanner extends StatelessWidget {
  const _SpotlightBanner({
    required this.isMobile,
    required this.theme,
  });

  final bool isMobile;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 16 : 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(isMobile ? 18 : 22),
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            Color(0xFF0E4A56),
            Color(0xFF12505F),
            Color(0xFF1A6B7A),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF12505F).withValues(alpha: 0.35),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -20,
            top: -30,
            child: IgnorePointer(
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            end: 40,
            bottom: -50,
            child: IgnorePointer(
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AcnooAppColors.kHatefTealBright.withValues(alpha: 0.12),
                ),
              ),
            ),
          ),
          isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _spotlightIcon(),
                    const SizedBox(height: 14),
                    _spotlightText(theme, isMobile),
                    const SizedBox(height: 14),
                    _FrostedSpotlightAlert(),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _spotlightIcon(),
                    const SizedBox(width: 18),
                    Expanded(child: _spotlightText(theme, isMobile)),
                    const SizedBox(width: 18),
                    const SizedBox(
                      width: 360,
                      child: _FrostedSpotlightAlert(),
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _spotlightIcon() {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Colors.white.withValues(alpha: 0.12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: const Icon(Icons.tips_and_updates_rounded,
          color: Colors.white, size: 26),
    );
  }

  Widget _spotlightText(ThemeData theme, bool mobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'آمادهٔ استفاده در کل پنل',
          style: theme.textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: mobile ? 15 : 17,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'از AcnooAlertTile.solid / .border / .outline با title، icon و action استفاده کنید.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: mobile ? 12.5 : 13.5,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _FrostedSpotlightAlert extends StatelessWidget {
  const _FrostedSpotlightAlert();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: Colors.white.withValues(alpha: 0.12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white.withValues(alpha: 0.16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'بنر ویژه',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'نمونهٔ زنده با دکمهٔ اکشن — مناسب اعلان‌های مهم سیستمی',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontWeight: FontWeight.w500,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 10),
                    AcnooAlertAction(
                      label: 'ادامه',
                      filled: true,
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
