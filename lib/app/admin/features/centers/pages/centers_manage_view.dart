// Admin · مدیریت مرکز — دسکتاپ خلاقانه (Command Studio)
// هویت بزرگ + متریک‌های گرادیانی + بنتو گرید ماژول‌ها
// هرگز matching_engine یا مرکز دل‌آرام (۴۳) را هدف نگیرید.

import 'package:centers/centers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/centers/pages/centers_manage_shared.dart';

class CentersManageView extends ConsumerStatefulWidget {
  const CentersManageView({super.key});

  @override
  ConsumerState<CentersManageView> createState() => _CentersManageViewState();
}

class _CentersManageViewState extends ConsumerState<CentersManageView> {
  bool _loading = true;
  String? _error;
  CentersHubData _data = const CentersHubData();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!ref.read(canViewCenterProvider)) {
      setState(() {
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await loadCentersHubData(ref: ref, context: context);
      if (!mounted) return;
      setState(() {
        _data = data ?? const CentersHubData();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = centersHubErrorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewCenterProvider);
    if (!canView) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AdminTokens.border),
                    boxShadow: AdminTokens.softShadow(context),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 36,
                        color: context.primary.withValues(alpha: 0.85),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'دسترسی ندارید',
                        style: AdminText.ts(
                          18,
                          FontWeight.w900,
                          AdminTokens.ink,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        CentersStrings.noPermission,
                        textAlign: TextAlign.center,
                        style: AdminText.ts(
                          13,
                          FontWeight.w600,
                          AdminTokens.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final actions = CentersHubActions(
      ref: ref,
      context: context,
      data: _data,
      reload: _load,
    );
    final modules = actions.buildModules();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.scaffoldBackground,
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _ErrorPane(message: _error!, onRetry: _load)
                : RefreshIndicator(
                    onRefresh: _load,
                    color: context.primary,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _StudioHero(
                            data: _data,
                            onEditProfile: ref.watch(canManageCenterProvider)
                                ? actions.openProfile
                                : null,
                          ),
                          const SizedBox(height: 18),
                          LayoutBuilder(
                            builder: (context, c) => AdminKpiRow(
                              cards: [
                                AdminKpiData(
                                  label: 'نام مرکز',
                                  value: _data.centerName,
                                  icon: Icons.apartment_outlined,
                                  tone: KpiTone.blue,
                                ),
                                AdminKpiData(
                                  label: 'شعب فعال',
                                  value: CommerceFormat.qty(
                                    _data.activeBranches,
                                  ),
                                  icon: Icons.store_mall_directory_outlined,
                                  tone: KpiTone.green,
                                ),
                                AdminKpiData(
                                  label: 'خدمات فعال',
                                  value: CommerceFormat.qty(
                                    _data.serviceCount,
                                  ),
                                  icon: Icons.miscellaneous_services_outlined,
                                  tone: KpiTone.teal,
                                ),
                                AdminKpiData(
                                  label: 'ماژول فعال',
                                  value: CommerceFormat.qty(
                                    _data.activeModules,
                                  ),
                                  icon: Icons.extension_outlined,
                                  tone: KpiTone.purple,
                                ),
                              ],
                              compact: c.maxWidth <
                                  AdminTokens.filterWrapBreakpoint,
                            ),
                          ),
                          const SizedBox(height: 26),
                          _SectionIntro(
                            title: 'استودیوی مدیریت',
                            help: CentersStrings.hubSubtitle,
                          ),
                          const SizedBox(height: 14),
                          _BentoGrid(modules: modules),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }
}

class _ErrorPane extends StatelessWidget {
  const _ErrorPane({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 42, color: AdminTokens.muted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: AdminText.soft),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('تلاش مجدد')),
          ],
        ),
      ),
    );
  }
}

class _SectionIntro extends StatelessWidget {
  const _SectionIntro({required this.title, required this.help});

  final String title;
  final String help;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AdminText.ts(20, FontWeight.w800, AdminTokens.ink),
              ),
              const SizedBox(height: 4),
              Text(help, style: AdminText.headerHelp),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 4,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            gradient: LinearGradient(
              colors: [
                context.primary,
                context.primary.withValues(alpha: 0.15),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StudioHero extends StatelessWidget {
  const _StudioHero({required this.data, this.onEditProfile});

  final CentersHubData data;
  final VoidCallback? onEditProfile;

  @override
  Widget build(BuildContext context) {
    final progress = data.identityProgress;
    final logo = data.profile?.logo ?? '';
    final resolved = MediaUrl.resolve(logo) ?? '';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AdminTokens.radiusXl),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color.alphaBlend(
              context.primary.withValues(alpha: 0.16),
              const Color(0xFF0B1F33),
            ),
            Color.alphaBlend(
              const Color(0xFF14B8A6).withValues(alpha: 0.35),
              const Color(0xFF123047),
            ),
            const Color(0xFF0F2744),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: context.primary.withValues(alpha: 0.22),
            blurRadius: 36,
            offset: const Offset(0, 16),
            spreadRadius: -12,
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: -40,
            top: -50,
            child: _Orb(
              size: 180,
              color: const Color(0xFF2DD4BF).withValues(alpha: 0.18),
            ),
          ),
          Positioned(
            right: 80,
            bottom: -60,
            child: _Orb(
              size: 160,
              color: context.primary.withValues(alpha: 0.22),
            ),
          ),
          Positioned(
            left: 120,
            top: 20,
            child: _Orb(
              size: 70,
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 24, 26, 24),
            child: LayoutBuilder(
              builder: (context, c) {
                final compact = c.maxWidth < 780;
                final identity = Row(
                  children: [
                    _LogoBadge(url: resolved, name: data.centerName),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.18),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF34D399),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  'مرکز فعال',
                                  style: AdminText.ts(
                                    11.5,
                                    FontWeight.w700,
                                    Colors.white.withValues(alpha: 0.92),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            data.centerName,
                            style: AdminText.ts(
                              28,
                              FontWeight.w800,
                              Colors.white,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'کد مرکز · ${data.centerCode}',
                            style: AdminText.ts(
                              13,
                              FontWeight.w500,
                              Colors.white.withValues(alpha: 0.72),
                            ),
                          ),
                          if ((data.profile?.publicAddress.trim().isNotEmpty) ==
                              true) ...[
                            const SizedBox(height: 4),
                            Text(
                              data.profile!.publicAddress,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AdminText.ts(
                                12.5,
                                FontWeight.w500,
                                Colors.white.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );

                final completeness = _CompletenessRing(
                  progress: progress,
                  label: 'آمادگی هویت',
                );

                final cta = onEditProfile == null
                    ? null
                    : FilledButton.icon(
                        onPressed: onEditProfile,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0F2744),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(
                          'ویرایش هویت',
                          style: AdminText.ts(
                            13.5,
                            FontWeight.w800,
                            const Color(0xFF0F2744),
                          ),
                        ),
                      );

                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      identity,
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          completeness,
                          const Spacer(),
                          ?cta,
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: identity),
                    const SizedBox(width: 20),
                    completeness,
                    if (cta != null) ...[
                      const SizedBox(width: 20),
                      cta,
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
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

class _LogoBadge extends StatelessWidget {
  const _LogoBadge({required this.url, required this.name});

  final String url;
  final String name;

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty && name != '—' ? name.characters.first : 'م';
    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: Colors.white.withValues(alpha: 0.12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: url.isNotEmpty
          ? Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, error, stack) => _Initial(initial: initial),
            )
          : _Initial(initial: initial),
    );
  }
}

class _Initial extends StatelessWidget {
  const _Initial({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white.withValues(alpha: 0.08),
      child: Center(
        child: Text(
          initial,
          style: AdminText.ts(28, FontWeight.w800, Colors.white),
        ),
      ),
    );
  }
}

class _CompletenessRing extends StatelessWidget {
  const _CompletenessRing({required this.progress, required this.label});

  final double progress;
  final String label;

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 72,
          height: 72,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  strokeWidth: 6,
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF5EEAD4)),
                  strokeCap: StrokeCap.round,
                ),
              ),
              Text(
                '$pct٪',
                style: AdminText.ts(15, FontWeight.w800, Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: AdminText.ts(
            11,
            FontWeight.w600,
            Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}

class _BentoGrid extends StatelessWidget {
  const _BentoGrid({required this.modules});

  final List<HubModule> modules;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 1100;
        final mid = c.maxWidth >= 760;
        if (!mid) {
          return Column(
            children: [
              for (var i = 0; i < modules.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                _ModuleCard(module: modules[i], tall: modules[i].featured),
              ],
            ],
          );
        }

        final featured = modules.where((m) => m.featured).toList();
        final rest = modules.where((m) => !m.featured).toList();

        if (wide) {
          final topSide = rest.take(2).toList();
          final leftover = rest.skip(2).toList();
          // دو کارت فشرده + فاصله ۱۴؛ محتوا ~۱۵۰px لازم دارد
          const rowH = 328.0;
          return Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (featured.isNotEmpty)
                    Expanded(
                      flex: 5,
                      child: SizedBox(
                        height: rowH,
                        child: _ModuleCard(
                          module: featured.first,
                          tall: true,
                          expand: true,
                        ),
                      ),
                    ),
                  if (featured.isNotEmpty) const SizedBox(width: 14),
                  Expanded(
                    flex: 7,
                    child: SizedBox(
                      height: rowH,
                      child: Column(
                        children: [
                          for (var i = 0; i < topSide.length; i++) ...[
                            if (i > 0) const SizedBox(height: 14),
                            Expanded(
                              child: _ModuleCard(
                                module: topSide[i],
                                expand: true,
                                compact: true,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, bc) {
                  const cols = 3;
                  const gap = 14.0;
                  final w = (bc.maxWidth - gap * (cols - 1)) / cols;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final m in leftover)
                        SizedBox(
                          width: w,
                          child: _ModuleCard(module: m),
                        ),
                    ],
                  );
                },
              ),
            ],
          );
        }

        const gap = 14.0;
        final w = (c.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final m in modules)
              SizedBox(
                width: m.featured ? c.maxWidth : w,
                child: _ModuleCard(module: m, tall: m.featured),
              ),
          ],
        );
      },
    );
  }
}

class _ModuleCard extends StatefulWidget {
  const _ModuleCard({
    required this.module,
    this.tall = false,
    this.expand = false,
    this.compact = false,
  });

  final HubModule module;
  final bool tall;
  final bool expand;
  final bool compact;

  @override
  State<_ModuleCard> createState() => _ModuleCardState();
}

class _ModuleCardState extends State<_ModuleCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final m = widget.module;
    final palette = HubAccentPalette.of(m.accent);
    final compact = widget.compact;
    final iconSize = widget.tall ? 56.0 : (compact ? 36.0 : 48.0);
    final padV = widget.tall ? 22.0 : (compact ? 10.0 : 18.0);

    Widget card = MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedScale(
        scale: _hover ? 1.012 : 1,
        duration: AdminTokens.animMed,
        curve: Curves.easeOutCubic,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: m.onTap,
            borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
                color: context.cardBackground,
                border: Border.all(
                  color: _hover
                      ? palette.glow.withValues(alpha: 0.4)
                      : context.outlineVariant.withValues(alpha: 0.85),
                ),
                boxShadow: [
                  BoxShadow(
                    color: palette.glow.withValues(alpha: _hover ? 0.16 : 0.05),
                    blurRadius: _hover ? 24 : 14,
                    offset: Offset(0, _hover ? 12 : 7),
                    spreadRadius: -8,
                  ),
                  ...AdminTokens.softShadow(context),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final canGrow = constraints.hasBoundedHeight &&
                      constraints.maxHeight.isFinite;
                  return Padding(
                    padding: EdgeInsets.fromLTRB(18, padV, 16, padV),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize:
                          canGrow ? MainAxisSize.max : MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: iconSize,
                              height: iconSize,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    palette.wash,
                                    Color.alphaBlend(
                                      palette.glow.withValues(alpha: 0.2),
                                      palette.wash,
                                    ),
                                  ],
                                ),
                                border: Border.all(
                                  color: palette.glow.withValues(alpha: 0.22),
                                ),
                              ),
                              child: Icon(
                                m.icon,
                                color: palette.ink,
                                size: widget.tall ? 26 : (compact ? 18 : 22),
                              ),
                            ),
                            const Spacer(),
                            Flexible(
                              child: HubStatusPill(
                                label: m.status,
                                tone: m.statusTone,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: compact ? 6 : (widget.tall ? 18 : 12)),
                        Text(
                          hubSectionTitle(m.section),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AdminText.ts(
                            11,
                            FontWeight.w700,
                            palette.ink,
                          ),
                        ),
                        SizedBox(height: compact ? 2 : 5),
                        Text(
                          m.title,
                          maxLines: compact ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: AdminText.ts(
                            widget.tall ? 18 : (compact ? 14 : 16),
                            FontWeight.w800,
                            context.onSurface,
                          ),
                        ),
                        SizedBox(height: compact ? 3 : 6),
                        Text(
                          m.subtitle,
                          maxLines: widget.tall ? 3 : (compact ? 1 : 2),
                          overflow: TextOverflow.ellipsis,
                          style: compact
                              ? AdminText.ts(
                                  12,
                                  FontWeight.w500,
                                  AdminTokens.muted,
                                )
                              : AdminText.headerHelp,
                        ),
                        if (canGrow)
                          const Spacer()
                        else
                          SizedBox(height: compact ? 6 : 12),
                        Row(
                          children: [
                            Text(
                              'باز کردن',
                              style: AdminText.ts(
                                compact ? 12 : 12.5,
                                FontWeight.w700,
                                palette.ink,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.arrow_back_rounded,
                              size: compact ? 15 : 16,
                              color: palette.ink,
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.expand) {
      card = SizedBox.expand(child: card);
    }
    return card;
  }
}
