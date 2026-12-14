// Admin · provider profiles — counselor card grid (Admin UI Kit).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:scheduling/scheduling.dart';

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/profiles/pages/profiles_admin_dialogs.dart';

class ProvidersAdminView extends ConsumerStatefulWidget {
  const ProvidersAdminView({super.key});

  @override
  ConsumerState<ProvidersAdminView> createState() => _ProvidersAdminViewState();
}

class _ProvidersAdminViewState extends ConsumerState<ProvidersAdminView> {
  bool _loading = true;
  String? _error;
  List<ProviderSummary> _items = const [];
  List<ShiftData> _shifts = const [];
  final _searchCtrl = TextEditingController();
  String _verifyFilter = 'همه';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// Backend weekday: Monday=0 … Sunday=6 (matches provider_shifts_panel).
  int get _todayWeekday => DateTime.now().weekday - 1;

  Future<void> _load() async {
    if (!ref.read(canViewProvidersProvider)) {
      setState(() {
        _loading = false;
        _items = const [];
        _shifts = const [];
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final list = await ref.read(profilesRepositoryProvider).listProviders(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      var shifts = <ShiftData>[];
      try {
        shifts = await ref.read(schedulingRepositoryProvider).listShifts(
              centerId: center.centerId,
              regionId: center.regionId,
            );
      } catch (_) {
        shifts = const [];
      }
      if (!mounted) return;
      setState(() {
        _items = list;
        _shifts = shifts;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = profilesApiErrorMessage(e, fallback: 'خطا در دریافت متخصصان');
      });
    }
  }

  bool _hasShiftToday(ProviderSummary provider) {
    final today = _todayWeekday;
    for (final s in _shifts) {
      if (!s.isActive) continue;
      if (s.ownerType != 'provider') continue;
      if (s.ownerId != provider.id) continue;
      if (s.weekday == today) return true;
    }
    return false;
  }

  List<ProviderSummary> get _filtered {
    final q = _searchCtrl.text.trim();
    return _items.where((e) {
      if (_verifyFilter == 'verified' && !e.isVerified) return false;
      if (_verifyFilter == 'pending' && e.isVerified) return false;
      if (_verifyFilter == 'expiring' && !e.licenseExpiringSoon) return false;
      if (q.isEmpty) return true;
      final name = e.fullName;
      if (name.contains(q)) return true;
      return e.specialties.any((s) => s.contains(q));
    }).toList();
  }

  String _displayName(ProviderSummary e) =>
      e.fullName.trim().isEmpty ? 'متخصص بدون نام' : e.fullName.trim();

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '؟';
    String firstChar(String s) {
      final runes = s.runes;
      if (runes.isEmpty) return '';
      return String.fromCharCode(runes.first);
    }

    if (parts.length == 1) {
      final s = parts.first;
      final runes = s.runes.toList();
      if (runes.isEmpty) return '؟';
      if (runes.length == 1) return String.fromCharCode(runes.first);
      return String.fromCharCodes(runes.take(2));
    }
    return '${firstChar(parts.first)}${firstChar(parts.last)}';
  }

  String _feeLabel(ProviderSummary e) {
    if (e.sessionFee == null) return 'تعرفه ثبت نشده';
    return CommerceFormat.money(e.sessionFee);
  }

  Future<void> _openCreate() async {
    final ok = await showCreateProviderDialog(context);
    if (ok == true && mounted) await _load();
  }

  Future<void> _openInvite() async {
    if (!ref.read(canManageInvitationsProvider)) return;
    final ok = await showCreateInvitationDialog(
      context,
      fixedTargetType: 'provider',
    );
    if (ok == true && mounted) await _load();
  }

  Future<void> _openClinicalEdit(ProviderSummary provider) async {
    final ok = await showEditProviderClinicalDialog(context, provider);
    if (ok == true && mounted) await _load();
  }

  void _openScheduler() {
    context.push('/system/scheduler');
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewProvidersProvider);
    final canManageProviders = ref.watch(canManageProvidersProvider);
    final canInvite = ref.watch(canManageInvitationsProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهدهٔ متخصصان را ندارید.')),
      );
    }

    final rows = _filtered;
    final verified = _items.where((e) => e.isVerified).length;
    final pending = _items.where((e) => !e.isVerified).length;
    final expiring = _items.where((e) => e.licenseExpiringSoon).length;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: 'متخصصی یافت نشد',
      emptySubtitle: 'پروفایل متخصص برای این مرکز ثبت نشده است',
      kpis: [
        AdminKpiData(
          label: 'کل متخصصان',
          value: CommerceFormat.qty(_items.length),
          icon: Icons.medical_services_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'تأییدشده',
          value: CommerceFormat.qty(verified),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'در انتظار',
          value: CommerceFormat.qty(pending),
          icon: Icons.hourglass_empty_outlined,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'انقضای نزدیک',
          value: CommerceFormat.qty(expiring),
          icon: Icons.warning_amber_outlined,
          tone: KpiTone.red,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _verifyFilter,
              items: const [
                ('همه', 'همه وضعیت‌ها'),
                ('verified', 'تأییدشده'),
                ('pending', 'در انتظار'),
                ('expiring', 'انقضای نزدیک'),
              ],
              onChanged: (v) => setState(() => _verifyFilter = v ?? 'همه'),
            ),
          ),
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی نام…',
            onChanged: (_) => setState(() {}),
            width: 160,
          ),
          if (canManageProviders)
            AdminButton(
              label: 'افزودن مشاور',
              icon: Icons.add_rounded,
              onPressed: _openCreate,
            ),
          if (canInvite)
            AdminButton(
              label: 'دعوت متخصص',
              icon: Icons.mail_outline,
              kind: AdminButtonKind.ghost,
              onPressed: _openInvite,
            ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              setState(() => _verifyFilter = 'همه');
              _load();
            },
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final cardWidth = w >= 1100
              ? (w - AdminTokens.gap * 2) / 3
              : w >= 700
                  ? (w - AdminTokens.gap) / 2
                  : w;
          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 24),
            child: Wrap(
              spacing: AdminTokens.gap,
              runSpacing: AdminTokens.gap,
              children: [
                for (final e in rows)
                  SizedBox(
                    width: cardWidth.clamp(240.0, w),
                    child: _CounselorCard(
                      name: _displayName(e),
                      initials: _initials(_displayName(e)),
                      specialties: e.specialties,
                      hasShiftToday: _hasShiftToday(e),
                      feeLabel: _feeLabel(e),
                      isVerified: e.isVerified,
                      licenseExpiringSoon: e.licenseExpiringSoon,
                      canEdit: canManageProviders,
                      onCalendar: _openScheduler,
                      onEditClinical: () => _openClinicalEdit(e),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CounselorCard extends StatelessWidget {
  const _CounselorCard({
    required this.name,
    required this.initials,
    required this.specialties,
    required this.hasShiftToday,
    required this.feeLabel,
    required this.isVerified,
    required this.licenseExpiringSoon,
    required this.canEdit,
    required this.onCalendar,
    required this.onEditClinical,
  });

  final String name;
  final String initials;
  final List<String> specialties;
  final bool hasShiftToday;
  final String feeLabel;
  final bool isVerified;
  final bool licenseExpiringSoon;
  final bool canEdit;
  final VoidCallback onCalendar;
  final VoidCallback onEditClinical;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AdminTokens.surface(context),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AdminTokens.bluePale,
                child: Text(
                  initials,
                  style: AdminText.ts(15, FontWeight.w800, AdminTokens.blue),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(
                        15.5,
                        FontWeight.w800,
                        AdminTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        CommerceStatusBadge(
                          status: isVerified ? 'APPROVED' : 'PENDING',
                          label: isVerified ? 'تأییدشده' : 'در انتظار',
                        ),
                        if (licenseExpiringSoon)
                          const CommerceStatusBadge(
                            status: 'GRACE',
                            label: 'انقضای نزدیک',
                          ),
                        CommerceStatusBadge(
                          status: hasShiftToday ? 'ACTIVE' : 'INACTIVE',
                          label:
                              hasShiftToday ? 'شیفت امروز' : 'بدون شیفت',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (specialties.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in specialties.take(6))
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AdminTokens.tealPale,
                      borderRadius:
                          BorderRadius.circular(AdminTokens.radiusPill),
                      border: Border.all(
                        color: AdminTokens.teal.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      tag,
                      style: AdminText.ts(
                        11.5,
                        FontWeight.w600,
                        AdminTokens.teal,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                Icons.payments_outlined,
                size: 16,
                color: AdminTokens.muted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  feeLabel,
                  style: AdminText.ts(13, FontWeight.w700, AdminTokens.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AdminButton(
                label: 'تقویم مشاور',
                icon: Icons.calendar_month_outlined,
                kind: AdminButtonKind.ghost,
                height: 38,
                onPressed: onCalendar,
              ),
              if (canEdit)
                AdminButton(
                  label: 'ویرایش پروفایل تخصصی',
                  icon: Icons.edit_outlined,
                  kind: AdminButtonKind.primary,
                  height: 38,
                  onPressed: onEditClinical,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
