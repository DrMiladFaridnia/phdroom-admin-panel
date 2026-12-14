// Admin · مدیریت مرکز — نمای اپ (موبایل / مرورگر باریک)
// رویکرد نیتیو: هیرو فشرده، متریک‌های افقی، گروه‌های تنظیماتِ اپ‌مانند
// با appChromeModeOf (<۹۰۰) در مرورگر هم همین فایل نمایش داده می‌شود.

import 'package:centers/centers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/centers/pages/centers_manage_shared.dart';

class CentersManageMobileView extends ConsumerStatefulWidget {
  const CentersManageMobileView({super.key});

  @override
  ConsumerState<CentersManageMobileView> createState() =>
      _CentersManageMobileViewState();
}

class _CentersManageMobileViewState
    extends ConsumerState<CentersManageMobileView> {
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
      return const Scaffold(
        body: Center(child: Text(CentersStrings.noPermission)),
      );
    }

    final actions = CentersHubActions(
      ref: ref,
      context: context,
      data: _data,
      reload: _load,
    );
    final modules = actions.buildModules();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFFF3F6FA),
          body: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _MobileError(message: _error!, onRetry: _load)
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: context.primary,
                      displacement: 48,
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        slivers: [
                          SliverToBoxAdapter(
                            child: _AppHero(
                              data: _data,
                              onEdit: actions.openProfile,
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: Transform.translate(
                              offset: const Offset(0, -22),
                              child: _MetricStrip(data: _data),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                            sliver: SliverList(
                              delegate: SliverChildListDelegate([
                                for (final section in HubSection.values) ...[
                                  _SectionLabel(
                                    title: hubSectionTitle(section),
                                    help: hubSectionHelp(section),
                                  ),
                                  const SizedBox(height: 10),
                                  _SettingsGroup(
                                    modules: modules
                                        .where((m) => m.section == section)
                                        .toList(),
                                  ),
                                  const SizedBox(height: 22),
                                ],
                              ]),
                            ),
                          ),
                        ],
                      ),
                    ),
        ),
      ),
    );
  }
}

class _MobileError extends StatelessWidget {
  const _MobileError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_tethering_error_rounded,
                size: 40, color: AdminTokens.muted),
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

class _AppHero extends StatelessWidget {
  const _AppHero({required this.data, required this.onEdit});

  final CentersHubData data;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final logo = MediaUrl.resolve(data.profile?.logo) ?? '';
    final initial =
        data.centerName.isNotEmpty && data.centerName != '—'
            ? data.centerName.characters.first
            : 'م';
    final progress = data.identityProgress;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 12,
        20,
        40,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color.alphaBlend(
              context.primary.withValues(alpha: 0.22),
              const Color(0xFF0C2238),
            ),
            const Color(0xFF0F3D3A),
            const Color(0xFF123047),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                CentersStrings.manageTitle,
                style: AdminText.ts(
                  13,
                  FontWeight.w700,
                  Colors.white.withValues(alpha: 0.7),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onEdit,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.edit_outlined,
                        size: 14,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'ویرایش',
                        style: AdminText.ts(
                          12,
                          FontWeight.w700,
                          Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Colors.white.withValues(alpha: 0.12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.28),
                    width: 1.5,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: logo.isNotEmpty
                    ? Image.network(
                        logo,
                        fit: BoxFit.cover,
                        errorBuilder: (_, error, stack) => Center(
                          child: Text(
                            initial,
                            style: AdminText.ts(
                              26,
                              FontWeight.w800,
                              Colors.white,
                            ),
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          initial,
                          style:
                              AdminText.ts(26, FontWeight.w800, Colors.white),
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xFF34D399),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'مرکز فعال',
                          style: AdminText.ts(
                            11.5,
                            FontWeight.w700,
                            const Color(0xFFA7F3D0),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      data.centerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(
                        22,
                        FontWeight.w800,
                        Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'کد · ${data.centerCode}',
                      style: AdminText.ts(
                        12.5,
                        FontWeight.w500,
                        Colors.white.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 52,
                height: 52,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        strokeWidth: 4.5,
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        valueColor: const AlwaysStoppedAnimation(
                          Color(0xFF5EEAD4),
                        ),
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Text(
                      '${(progress * 100).round()}٪',
                      style: AdminText.ts(11, FontWeight.w800, Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricStrip extends StatelessWidget {
  const _MetricStrip({required this.data});

  final CentersHubData data;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _MiniMetric(
        label: 'شعب',
        value: CommerceFormat.qty(data.activeBranches),
        icon: Icons.store_mall_directory_rounded,
        color: context.greenColor,
        wash: context.greenStatusContainer,
      ),
      _MiniMetric(
        label: 'خدمات',
        value: CommerceFormat.qty(data.serviceCount),
        icon: Icons.miscellaneous_services_rounded,
        color: context.cyan,
        wash: context.cyanContainer,
      ),
      _MiniMetric(
        label: 'ماژول',
        value: CommerceFormat.qty(data.activeModules),
        icon: Icons.extension_rounded,
        color: context.purpleColor,
        wash: context.purpleContainer,
      ),
      _MiniMetric(
        label: 'آمادگی',
        value: '${(data.identityProgress * 100).round()}٪',
        icon: Icons.verified_outlined,
        color: context.primary,
        wash: context.primaryContainer,
      ),
    ];

    return SizedBox(
      height: 96,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: cards.length,
        separatorBuilder: (_, index) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final c = cards[i];
          return Container(
            width: 118,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.wash),
              boxShadow: [
                BoxShadow(
                  color: c.color.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                  spreadRadius: -6,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: c.wash,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(c.icon, size: 16, color: c.color),
                ),
                const Spacer(),
                Text(
                  c.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(17, FontWeight.w800, AdminTokens.ink),
                ),
                Text(
                  c.label,
                  style: AdminText.ts(11, FontWeight.w600, AdminTokens.muted),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MiniMetric {
  const _MiniMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.wash,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color wash;
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, required this.help});

  final String title;
  final String help;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AdminText.ts(14.5, FontWeight.w800, AdminTokens.ink),
          ),
          const SizedBox(height: 2),
          Text(
            help,
            style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted),
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.modules});

  final List<HubModule> modules;

  @override
  Widget build(BuildContext context) {
    if (modules.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8EEF5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < modules.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                indent: 70,
                color: Color(0xFFF1F5F9),
              ),
            _SettingsTile(module: modules[i]),
          ],
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({required this.module});

  final HubModule module;

  @override
  Widget build(BuildContext context) {
    final palette = HubAccentPalette.of(module.accent);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: module.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: palette.wash,
                ),
                child: Icon(module.icon, color: palette.ink, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      module.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(
                        14.5,
                        FontWeight.w800,
                        AdminTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      module.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(
                        12,
                        FontWeight.w500,
                        AdminTokens.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 88),
                child: HubStatusPill(
                  label: module.status,
                  tone: module.statusTone,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_left_rounded,
                color: AdminTokens.muted.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
