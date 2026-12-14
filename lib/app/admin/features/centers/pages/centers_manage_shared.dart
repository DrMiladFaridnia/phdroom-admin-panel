// Shared hub model + load helpers for Centers Manage (desktop + mobile app).

import 'package:centers/centers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/centers/pages/centers_manage_dialogs.dart';

enum HubPillTone { ok, warn, info, muted }

enum HubAccent { emerald, azure, violet, amber, rose, teal, indigo }

enum HubSection { identity, operations, connections }

class HubAccentPalette {
  const HubAccentPalette(this.ink, this.wash, this.glow);

  final Color ink;
  final Color wash;
  final Color glow;

  static HubAccentPalette of(HubAccent accent) => switch (accent) {
        HubAccent.emerald => const HubAccentPalette(
            Color(0xFF0F766E),
            Color(0xFFCCFBF1),
            Color(0xFF14B8A6),
          ),
        HubAccent.azure => const HubAccentPalette(
            Color(0xFF1D4ED8),
            Color(0xFFDBEAFE),
            Color(0xFF3B82F6),
          ),
        HubAccent.violet => const HubAccentPalette(
            Color(0xFF6D28D9),
            Color(0xFFEDE9FE),
            Color(0xFF8B5CF6),
          ),
        HubAccent.amber => const HubAccentPalette(
            Color(0xFFB45309),
            Color(0xFFFEF3C7),
            Color(0xFFF59E0B),
          ),
        HubAccent.rose => const HubAccentPalette(
            Color(0xFFBE123C),
            Color(0xFFFFE4E6),
            Color(0xFFF43F5E),
          ),
        HubAccent.teal => const HubAccentPalette(
            Color(0xFF0F766E),
            Color(0xFFE0F2FE),
            Color(0xFF06B6D4),
          ),
        HubAccent.indigo => const HubAccentPalette(
            Color(0xFF3730A3),
            Color(0xFFE0E7FF),
            Color(0xFF6366F1),
          ),
      };
}

class HubModule {
  const HubModule({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.status,
    required this.statusTone,
    required this.accent,
    required this.section,
    required this.onTap,
    this.featured = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String status;
  final HubPillTone statusTone;
  final HubAccent accent;
  final HubSection section;
  final VoidCallback onTap;
  final bool featured;
}

class CentersHubData {
  const CentersHubData({
    this.profile,
    this.branches = const [],
    this.modules = const [],
    this.serviceCount = 0,
  });

  final CenterProfileData? profile;
  final List<BranchData> branches;
  final List<CenterModuleRow> modules;
  final int serviceCount;

  int get activeBranches => branches.where((b) => b.isActive).length;

  int get activeModules =>
      modules.where((m) => m.isActive && m.isAvailable).length;

  bool get hasLogo => profile?.logo.isNotEmpty == true;

  bool get hasStamp => profile?.stamp.isNotEmpty == true;

  String get centerName {
    final name = profile?.cloudCenterName.trim() ?? '';
    return name.isNotEmpty ? name : '—';
  }

  String get centerCode {
    final code = profile?.centerCode.trim() ?? '';
    return code.isNotEmpty ? code : '—';
  }

  int get cancelHours =>
      (profile?.cancelPolicy['cancel_before_hours'] as num?)?.toInt() ?? 24;

  int? get bufferMins =>
      (profile?.workingHours['inter_session_buffer_minutes'] as num?)?.toInt();

  /// 0..1 completeness for identity assets.
  double get identityProgress {
    var score = 0;
    if (centerName != '—') score++;
    if (hasLogo) score++;
    if (hasStamp) score++;
    if ((profile?.publicPhone.trim().isNotEmpty) == true) score++;
    return score / 4;
  }
}

Future<CentersHubData?> loadCentersHubData({
  required WidgetRef ref,
  required BuildContext context,
}) async {
  if (!ref.read(canViewCenterProvider)) return null;

  final center = p.Provider.of<CenterProvider>(context, listen: false);
  final repo = ref.read(centersRepositoryProvider);
  final me = await repo.getMe(
    centerId: center.centerId,
    regionId: center.regionId,
  );
  final branches = await repo.listBranches(
    centerId: center.centerId,
    regionId: center.regionId,
  );
  List<CenterModuleRow> modules = const [];
  if (ref.read(canManageCenterModulesProvider)) {
    modules = await repo.listModules(
      centerId: center.centerId,
      regionId: center.regionId,
    );
  }
  var serviceCount = 0;
  if (ref.read(canViewServiceCatalogProvider)) {
    try {
      final services =
          await ref.read(serviceCatalogRepositoryProvider).listServices(
                centerId: center.centerId,
                regionId: center.regionId,
              );
      serviceCount = services.where((s) => s.isActive).length;
    } catch (_) {
      serviceCount = 0;
    }
  }
  return CentersHubData(
    profile: me,
    branches: branches,
    modules: modules,
    serviceCount: serviceCount,
  );
}

String centersHubErrorMessage(Object e) {
  final msg = e is DioException
      ? e.friendlyMessage.trim()
      : e.toString().trim();
  return msg.isNotEmpty ? msg : 'خطا در دریافت اطلاعات مرکز';
}

class CentersHubActions {
  CentersHubActions({
    required this.ref,
    required this.context,
    required this.data,
    required this.reload,
  });

  final WidgetRef ref;
  final BuildContext context;
  final CentersHubData data;
  final Future<void> Function() reload;

  Future<void> openProfile() async {
    final profile = data.profile;
    if (profile == null) return;
    final ok = await showCenterProfileDialog(
      context,
      profile: profile,
      canManage: ref.read(canManageCenterProvider),
    );
    if (ok == true) await reload();
  }

  Future<void> openBranches() async {
    await showCenterBranchesDialog(
      context,
      canManage: ref.read(canManageCenterProvider),
      onChanged: reload,
    );
    await reload();
  }

  Future<void> openCatalog() async {
    await showCenterServiceCatalogDialog(context);
    await reload();
  }

  Future<void> openModulesAndAi() async {
    final ok = await showCenterAiModulesDialog(
      context,
      modules: data.modules,
      canManageModules: ref.read(canManageCenterModulesProvider),
    );
    if (ok == true) await reload();
  }

  Future<void> openPolicies() async {
    final profile = data.profile;
    if (profile == null) return;
    final ok = await showCenterPoliciesDialog(
      context,
      profile: profile,
      canManage: ref.read(canManageCenterProvider),
    );
    if (ok == true) await reload();
  }

  Future<void> openHatef() => showCenterHatefDialog(context);

  Future<void> openSharing() => showCenterSharingDialog(context);

  List<HubModule> buildModules() {
    final canModules = ref.read(canManageCenterModulesProvider);
    final buffer = data.bufferMins;
    final cancelHours = data.cancelHours;

    return [
      HubModule(
        title: CentersStrings.cardProfile,
        subtitle: CentersStrings.cardProfileHelp,
        icon: Icons.badge_outlined,
        status: data.hasLogo && data.hasStamp
            ? 'کامل'
            : (data.hasLogo ? 'لوگو دارد' : 'نیاز به تکمیل'),
        statusTone: data.hasLogo && data.hasStamp
            ? HubPillTone.ok
            : (data.hasLogo ? HubPillTone.warn : HubPillTone.muted),
        accent: HubAccent.emerald,
        section: HubSection.identity,
        featured: true,
        onTap: openProfile,
      ),
      HubModule(
        title: CentersStrings.cardBranches,
        subtitle: CentersStrings.cardBranchesHelp,
        icon: Icons.storefront_outlined,
        status: '${CommerceFormat.qty(data.activeBranches)} فعال',
        statusTone:
            data.activeBranches > 0 ? HubPillTone.ok : HubPillTone.muted,
        accent: HubAccent.azure,
        section: HubSection.identity,
        onTap: openBranches,
      ),
      HubModule(
        title: CentersStrings.cardCatalog,
        subtitle: CentersStrings.cardCatalogHelp,
        icon: Icons.miscellaneous_services_outlined,
        status: '${CommerceFormat.qty(data.serviceCount)} خدمت',
        statusTone:
            data.serviceCount > 0 ? HubPillTone.ok : HubPillTone.muted,
        accent: HubAccent.teal,
        section: HubSection.operations,
        onTap: openCatalog,
      ),
      HubModule(
        title: CentersStrings.cardPolicies,
        subtitle: CentersStrings.cardPoliciesHelp,
        icon: Icons.policy_outlined,
        status: buffer != null
            ? 'بافر $buffer′ · لغو $cancelHoursس'
            : 'لغو $cancelHoursس',
        statusTone: HubPillTone.info,
        accent: HubAccent.amber,
        section: HubSection.operations,
        onTap: openPolicies,
      ),
      HubModule(
        title: CentersStrings.cardHatef,
        subtitle: CentersStrings.cardHatefHelp,
        icon: Icons.link_outlined,
        status: 'همگام‌سازی',
        statusTone: HubPillTone.info,
        accent: HubAccent.rose,
        section: HubSection.connections,
        onTap: openHatef,
      ),
      HubModule(
        title: CentersStrings.cardSharing,
        subtitle: CentersStrings.cardSharingHelp,
        icon: Icons.handshake_outlined,
        status: 'بین‌مرکزی',
        statusTone: HubPillTone.info,
        accent: HubAccent.indigo,
        section: HubSection.connections,
        onTap: openSharing,
      ),
      HubModule(
        title: CentersStrings.cardAiModules,
        subtitle: CentersStrings.cardAiModulesHelp,
        icon: Icons.smart_toy_outlined,
        status: canModules
            ? '${CommerceFormat.qty(data.activeModules)} ماژول'
            : 'AI · مشاهده',
        statusTone:
            data.activeModules > 0 ? HubPillTone.ok : HubPillTone.muted,
        accent: HubAccent.violet,
        section: HubSection.connections,
        onTap: openModulesAndAi,
      ),
    ];
  }
}

String hubSectionTitle(HubSection section) => switch (section) {
      HubSection.identity => 'هویت و ساختار',
      HubSection.operations => 'خدمات و زمان‌بندی',
      HubSection.connections => 'اتصالات و هوش',
    };

String hubSectionHelp(HubSection section) => switch (section) {
      HubSection.identity => 'چهره رسمی مرکز و شعب فعال',
      HubSection.operations => 'کاتالوگ، تعرفه و قوانین نوبت',
      HubSection.connections => 'جانا، اشتراک منابع و ماژول‌ها',
    };

class HubStatusPill extends StatelessWidget {
  const HubStatusPill({super.key, required this.label, required this.tone});

  final String label;
  final HubPillTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (tone) {
      HubPillTone.ok => (
          const Color(0xFFECFDF3),
          const Color(0xFF027A48),
          const Color(0xFFA6F4C5),
        ),
      HubPillTone.warn => (
          const Color(0xFFFFFAEB),
          const Color(0xFFB54708),
          const Color(0xFFFEDF89),
        ),
      HubPillTone.info => (
          context.primary.withValues(alpha: 0.08),
          context.primary,
          context.primary.withValues(alpha: 0.28),
        ),
      HubPillTone.muted => (
          context.outlineVariant.withValues(alpha: 0.25),
          AdminTokens.muted,
          context.outlineVariant,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AdminText.ts(11.5, FontWeight.w700, fg),
      ),
    );
  }
}
