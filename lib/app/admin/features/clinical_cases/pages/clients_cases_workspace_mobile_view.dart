// Admin · App-native «مراجعان و پرونده‌ها» — dedicated mobile experience.
// Shown in narrow browser + native app chrome (not a shrunk desktop layout).

import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_page_scaffold/mobile_page_scaffold.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_detail_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clients_cases_workspace_shared.dart';

class ClientsCasesWorkspaceMobileView extends ConsumerStatefulWidget {
  const ClientsCasesWorkspaceMobileView({
    super.key,
    this.initialClientId,
    this.initialCaseId,
  });

  final int? initialClientId;
  final int? initialCaseId;

  @override
  ConsumerState<ClientsCasesWorkspaceMobileView> createState() =>
      _ClientsCasesWorkspaceMobileViewState();
}

class _ClientsCasesWorkspaceMobileViewState
    extends ConsumerState<ClientsCasesWorkspaceMobileView>
    with ClientsCasesWorkspaceController<ClientsCasesWorkspaceMobileView> {
  bool _showingDetail = false;

  @override
  bool get autoSelectFirstOnLoad => false;

  @override
  void initState() {
    super.initState();
    bindWorkspace(
      initialClientId: widget.initialClientId,
      initialCaseId: widget.initialCaseId,
    );
    if (widget.initialClientId != null || widget.initialCaseId != null) {
      _showingDetail = true;
    }
  }

  @override
  void dispose() {
    disposeWorkspace();
    super.dispose();
  }

  Future<void> _openClient(ClientSummary client) async {
    HapticFeedback.selectionClick();
    setState(() => _showingDetail = true);
    await selectClient(client.clientId);
  }

  Future<void> _createCase(int clientId) async {
    HapticFeedback.selectionClick();
    setState(() => _showingDetail = true);
    await createCaseForClient(clientId);
  }

  void _backToList() {
    HapticFeedback.lightImpact();
    setState(() => _showingDetail = false);
  }

  @override
  Widget build(BuildContext context) {
    final canClients = ref.watch(canViewClientsProvider);
    final canCases = ref.watch(canViewClinicalCasesProvider);
    if (!canClients && !canCases) {
      return MobilePageScaffold(
        title: 'مراجعان و پرونده‌ها',
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 36,
                  color: AdminTokens.green.withValues(alpha: 0.85),
                ),
                const SizedBox(height: 14),
                Text(
                  'دسترسی ندارید',
                  style: AdminText.ts(18, FontWeight.w900, AdminTokens.ink),
                ),
                const SizedBox(height: 10),
                Text(
                  'برای مشاهدهٔ مراجعان یا پرونده‌ها مجوزی ندارید.',
                  textAlign: TextAlign.center,
                  style: AdminText.ts(13, FontWeight.w600, AdminTokens.muted),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) {
          final offset = Tween<Offset>(
            begin: const Offset(0.06, 0),
            end: Offset.zero,
          ).animate(anim);
          return FadeTransition(
            opacity: anim,
            child: SlideTransition(position: offset, child: child),
          );
        },
        child: _showingDetail
            ? (selectedCaseId != null || openingCase
                ? _MobileCaseShell(
                    key: const ValueKey('detail'),
                    caseId: selectedCaseId ?? 0,
                    opening: openingCase || selectedCaseId == null,
                    onBack: _backToList,
                    onOpenCase: onOpenCase,
                    onCaseUpdated: mergeCase,
                  )
                : _MobileNoCase(
                    key: const ValueKey('no-case'),
                    onBack: _backToList,
                    onCreateCase: selectedClientId != null &&
                            ref.watch(canManageClinicalCasesProvider)
                        ? () => createCaseForClient(selectedClientId!)
                        : null,
                  ))
            : _MobileClientList(
                key: const ValueKey('list'),
                loading: loading,
                error: error,
                onRetry: load,
                clients: visibleClients,
                filter: filter,
                searchCtrl: searchCtrl,
                todayClientIds: todayClientIds,
                caseForClient: caseForClient,
                totalCount: clients.where((c) => c.status != 'archived').length,
                activeCount: activeCaseCount,
                todayCount: todayClientIds.length,
                canCreate: ref.watch(canManageClientsProvider),
                canCreateCase: ref.watch(canManageClinicalCasesProvider),
                onFilter: (v) => setState(() => filter = v),
                onSearch: () => setState(() {}),
                onCreate: createClient,
                onOpen: _openClient,
                onCreateCase: _createCase,
                caseStatusText: caseStatusText,
              ),
      ),
    );
  }
}

// ── List screen ───────────────────────────────────────────────────────────

class _MobileClientList extends StatelessWidget {
  const _MobileClientList({
    super.key,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.clients,
    required this.filter,
    required this.searchCtrl,
    required this.todayClientIds,
    required this.caseForClient,
    required this.totalCount,
    required this.activeCount,
    required this.todayCount,
    required this.canCreate,
    required this.canCreateCase,
    required this.onFilter,
    required this.onSearch,
    required this.onCreate,
    required this.onOpen,
    required this.onCreateCase,
    required this.caseStatusText,
  });

  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final List<ClientSummary> clients;
  final ClientWorkspaceFilter filter;
  final TextEditingController searchCtrl;
  final Set<int> todayClientIds;
  final ClinicalCaseData? Function(int) caseForClient;
  final int totalCount;
  final int activeCount;
  final int todayCount;
  final bool canCreate;
  final bool canCreateCase;
  final ValueChanged<ClientWorkspaceFilter> onFilter;
  final VoidCallback onSearch;
  final VoidCallback onCreate;
  final ValueChanged<ClientSummary> onOpen;
  final ValueChanged<int> onCreateCase;
  final String Function(ClinicalCaseData? row) caseStatusText;

  @override
  Widget build(BuildContext context) {
    return MobilePageScaffold(
      title: 'مراجعان و پرونده‌ها',
      backgroundColor: const Color(0xFFF4F8F6),
      bodyScrollable: false,
      bottomAction: canCreate
          ? Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _MobileFab(onPressed: onCreate),
            )
          : null,
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? _MobileError(message: error!, onRetry: onRetry)
              : CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _HeroBanner(
                              total: totalCount,
                              active: activeCount,
                              today: todayCount,
                            ),
                            const SizedBox(height: 14),
                            _MobileSearch(
                              controller: searchCtrl,
                              onChanged: onSearch,
                            ),
                            const SizedBox(height: 12),
                            _MobileFilters(
                              value: filter,
                              onChanged: onFilter,
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Text(
                                  'فهرست مراجعان',
                                  style: AdminText.ts(
                                    14,
                                    FontWeight.w800,
                                    AdminTokens.ink,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${clients.length} نفر',
                                  style: AdminText.ts(
                                    12,
                                    FontWeight.w600,
                                    AdminTokens.muted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                          ],
                        ),
                      ),
                    ),
                    if (clients.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _MobileEmptyList(filter: filter),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                        sliver: SliverList.separated(
                          itemCount: clients.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final c = clients[i];
                            final caseRow = caseForClient(c.clientId);
                            return _MobileClientCard(
                              client: c,
                              caseRow: caseRow,
                              statusText: caseStatusText(caseRow),
                              today: todayClientIds.contains(c.clientId),
                              onTap: () => onOpen(c),
                              onCreateCase:
                                  (caseRow == null || caseRow.isClosed) &&
                                          canCreateCase
                                      ? () => onCreateCase(c.clientId)
                                      : null,
                            );
                          },
                        ),
                      ),
                  ],
                ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({
    required this.total,
    required this.active,
    required this.today,
  });

  final int total;
  final int active;
  final int today;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFF14986C),
            Color(0xFF18A879),
            Color(0xFF2BB88A),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AdminTokens.green.withValues(alpha: 0.32),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.folder_shared_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'فضای کار بالینی',
                      style: AdminText.ts(15, FontWeight.w800, Colors.white),
                    ),
                    Text(
                      'پرونده، جلسات و مدارک در یک نگاه',
                      style: AdminText.ts(
                        11.5,
                        FontWeight.w500,
                        Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _StatPill(label: 'مراجع', value: '$total')),
              const SizedBox(width: 8),
              Expanded(child: _StatPill(label: 'فعال', value: '$active')),
              const SizedBox(width: 8),
              Expanded(child: _StatPill(label: 'امروز', value: '$today')),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AdminText.ts(18, FontWeight.w900, Colors.white),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AdminText.ts(
              11,
              FontWeight.w600,
              Colors.white.withValues(alpha: 0.88),
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileSearch extends StatelessWidget {
  const _MobileSearch({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      style: AdminText.ts(14, FontWeight.w600, AdminTokens.ink),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        hintText: 'جستجوی نام، تلفن، کد ملی…',
        hintStyle: AdminText.ts(13, FontWeight.w500, AdminTokens.muted),
        prefixIcon: const Icon(Icons.search_rounded),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AdminTokens.border.withValues(alpha: 0.7)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AdminTokens.green, width: 1.4),
        ),
      ),
    );
  }
}

class _MobileFilters extends StatelessWidget {
  const _MobileFilters({required this.value, required this.onChanged});

  final ClientWorkspaceFilter value;
  final ValueChanged<ClientWorkspaceFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = <(ClientWorkspaceFilter, String)>[
      (ClientWorkspaceFilter.all, 'همه'),
      (ClientWorkspaceFilter.activeCases, 'پرونده فعال'),
      (ClientWorkspaceFilter.today, 'امروز'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final item in items) ...[
            _Chip(
              label: item.$2,
              selected: value == item.$1,
              onTap: () => onChanged(item.$1),
            ),
            const SizedBox(width: 8),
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
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AdminTokens.green : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AdminTokens.green : AdminTokens.border,
            ),
          ),
          child: Text(
            label,
            style: AdminText.ts(
              12.5,
              FontWeight.w700,
              selected ? Colors.white : AdminTokens.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileClientCard extends StatelessWidget {
  const _MobileClientCard({
    required this.client,
    required this.caseRow,
    required this.statusText,
    required this.today,
    required this.onTap,
    this.onCreateCase,
  });

  final ClientSummary client;
  final ClinicalCaseData? caseRow;
  final String statusText;
  final bool today;
  final VoidCallback onTap;
  final VoidCallback? onCreateCase;

  @override
  Widget build(BuildContext context) {
    final name =
        client.fullName.trim().isEmpty ? 'مراجع' : client.fullName.trim();
    final initial = name.isEmpty ? '?' : String.fromCharCode(name.runes.first);
    final active = caseRow?.isActive == true;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AdminTokens.border.withValues(alpha: 0.85)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: active
                        ? const [Color(0xFF18A879), Color(0xFF0E7A5C)]
                        : const [Color(0xFFE7F4EF), Color(0xFFD5EBE3)],
                  ),
                ),
                child: Text(
                  initial,
                  style: AdminText.ts(
                    18,
                    FontWeight.w900,
                    active ? Colors.white : AdminTokens.green,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(15, FontWeight.w800, AdminTokens.ink),
                    ),
                    const SizedBox(height: 4),
                    if (client.phone.trim().isNotEmpty)
                      Text(
                        client.phone.trim(),
                        style: AdminText.ts(
                          12.5,
                          FontWeight.w500,
                          AdminTokens.muted,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _MiniBadge(
                          label: statusText,
                          color: active ? AdminTokens.green : AdminTokens.muted,
                        ),
                        if (today)
                          const _MiniBadge(
                            label: 'نوبت امروز',
                            color: AdminTokens.orange,
                          ),
                        if (caseRow?.consentMissing == true)
                          const _MiniBadge(
                            label: 'نیاز به امضا',
                            color: AdminTokens.orange,
                          ),
                        if (onCreateCase != null)
                          TextButton(
                            onPressed: onCreateCase,
                            style: TextButton.styleFrom(
                              foregroundColor: AdminTokens.green,
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              'ایجاد پرونده',
                              style: AdminText.ts(
                                12,
                                FontWeight.w800,
                                AdminTokens.green,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AdminTokens.greenPale,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.chevron_left_rounded,
                  color: AdminTokens.green,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AdminText.ts(10.5, FontWeight.w800, color),
      ),
    );
  }
}

class _MobileFab extends StatelessWidget {
  const _MobileFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AdminTokens.green,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AdminTokens.green.withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.person_add_alt_1_rounded, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                'مراجع جدید',
                style: AdminText.ts(15, FontWeight.w800, Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileEmptyList extends StatelessWidget {
  const _MobileEmptyList({required this.filter});

  final ClientWorkspaceFilter filter;

  @override
  Widget build(BuildContext context) {
    final msg = switch (filter) {
      ClientWorkspaceFilter.today => 'امروز مراجعی در نوبت نیست',
      ClientWorkspaceFilter.activeCases => 'پروندهٔ فعالی نیست',
      ClientWorkspaceFilter.all => 'هنوز مراجعی ثبت نشده',
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AdminTokens.greenPale,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_search_rounded,
                size: 34,
                color: AdminTokens.green,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              msg,
              textAlign: TextAlign.center,
              style: AdminText.ts(15, FontWeight.w800, AdminTokens.ink),
            ),
          ],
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
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, style: AdminText.ts(14, FontWeight.w600, AdminTokens.muted)),
            const SizedBox(height: 12),
            AdminButton(
              label: 'تلاش دوباره',
              kind: AdminButtonKind.ghost,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Detail shell (full-screen app push feel) ──────────────────────────────

class _MobileNoCase extends StatelessWidget {
  const _MobileNoCase({
    super.key,
    required this.onBack,
    this.onCreateCase,
  });

  final VoidCallback onBack;
  final VoidCallback? onCreateCase;

  @override
  Widget build(BuildContext context) {
    return MobilePageScaffold(
      title: 'پرونده بالینی',
      showBackButton: true,
      onBack: onBack,
      backgroundColor: const Color(0xFFF4F8F6),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.folder_off_outlined,
                size: 42,
                color: AdminTokens.green,
              ),
              const SizedBox(height: 14),
              Text(
                'پرونده‌ای برای نمایش نیست',
                textAlign: TextAlign.center,
                style: AdminText.ts(16, FontWeight.w800, AdminTokens.ink),
              ),
              const SizedBox(height: 8),
              Text(
                'برای این مراجع هنوز پروندهٔ بالینی باز نشده است.',
                textAlign: TextAlign.center,
                style: AdminText.ts(13, FontWeight.w500, AdminTokens.muted),
              ),
              if (onCreateCase != null) ...[
                const SizedBox(height: 18),
                AdminButton(
                  label: 'ایجاد پرونده',
                  icon: Icons.folder_open_outlined,
                  onPressed: onCreateCase,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileCaseShell extends StatelessWidget {
  const _MobileCaseShell({
    super.key,
    required this.caseId,
    required this.opening,
    required this.onBack,
    required this.onOpenCase,
    required this.onCaseUpdated,
  });

  final int caseId;
  final bool opening;
  final VoidCallback onBack;
  final ValueChanged<int> onOpenCase;
  final ValueChanged<ClinicalCaseData> onCaseUpdated;

  @override
  Widget build(BuildContext context) {
    return MobilePageScaffold(
      title: 'پرونده بالینی',
      showBackButton: true,
      onBack: onBack,
      backgroundColor: const Color(0xFFF4F8F6),
      bodyScrollable: false,
      body: opening
          ? const Center(child: CircularProgressIndicator())
          : ClinicalCaseDetailView(
              key: ValueKey('m-case-$caseId'),
              caseId: caseId,
              embedded: true,
              onOpenCase: onOpenCase,
              onCaseUpdated: onCaseUpdated,
            ),
    );
  }
}
