// Admin · Unified «مراجعان و پرونده‌ها» — desktop split workspace (Taban).

import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clinical_case_detail_view.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/clients_cases_workspace_shared.dart';

class ClientsCasesWorkspaceView extends ConsumerStatefulWidget {
  const ClientsCasesWorkspaceView({
    super.key,
    this.initialClientId,
    this.initialCaseId,
  });

  final int? initialClientId;
  final int? initialCaseId;

  @override
  ConsumerState<ClientsCasesWorkspaceView> createState() =>
      _ClientsCasesWorkspaceViewState();
}

class _ClientsCasesWorkspaceViewState
    extends ConsumerState<ClientsCasesWorkspaceView>
    with ClientsCasesWorkspaceController<ClientsCasesWorkspaceView> {
  @override
  bool get autoSelectFirstOnLoad => true;

  @override
  void initState() {
    super.initState();
    bindWorkspace(
      initialClientId: widget.initialClientId,
      initialCaseId: widget.initialCaseId,
    );
  }

  @override
  void dispose() {
    disposeWorkspace();
    super.dispose();
  }

  Widget _buildSidebar() {
    final rows = visibleClients;
    final accent = AdminTokens.green;
    final ink = AdminTokens.ink;

    return Container(
      width: 360,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(accent.withValues(alpha: 0.06), Colors.white),
            const Color(0xFFF7FAF9),
            Colors.white,
          ],
          stops: const [0, 0.22, 1],
        ),
        border: Border(
          left: BorderSide(color: AdminTokens.border.withValues(alpha: 0.9)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        accent,
                        Color.lerp(accent, const Color(0xFF0E7A5C), 0.45)!,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.28),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.folder_shared_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'مراجعان و پرونده‌ها',
                        style: AdminText.ts(16, FontWeight.w800, ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${rows.length} نفر در فهرست · فضای کار یکپارچه',
                        style: AdminText.ts(11.5, FontWeight.w500, AdminTokens.muted),
                      ),
                    ],
                  ),
                ),
                if (ref.watch(canManageClientsProvider))
                  _IconAction(
                    tooltip: 'مراجع جدید',
                    icon: Icons.person_add_alt_1_rounded,
                    onTap: createClient,
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _SearchField(
              controller: searchCtrl,
              onChanged: () => setState(() {}),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _FilterSegment(
              value: filter,
              onChanged: (v) {
                setState(() => filter = v);
                ensureVisibleSelection();
              },
            ),
          ),
          if (ref.watch(canManageClientsProvider))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: _PrimaryCta(
                label: 'مراجع جدید',
                icon: Icons.add_rounded,
                onPressed: createClient,
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: rows.isEmpty
                ? _EmptySidebarHint(
                    message: filter == ClientWorkspaceFilter.today
                        ? 'امروز مراجعی در نوبت نیست'
                        : 'مراجعی با این فیلتر نیست',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final c = rows[i];
                      final selected = c.clientId == selectedClientId;
                      final caseRow = caseForClient(c.clientId);
                      final today = todayClientIds.contains(c.clientId);
                      return _ClientRailCard(
                        client: c,
                        selected: selected,
                        statusText: caseStatusText(caseRow),
                        today: today,
                        onTap: () => selectClient(c.clientId),
                        onCreateCase: (caseRow == null || caseRow.isClosed) &&
                                ref.watch(canManageClinicalCasesProvider)
                            ? () => createCaseForClient(c.clientId)
                            : null,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMain() {
    if (openingCase) {
      return const Center(child: CircularProgressIndicator());
    }
    final caseId = selectedCaseId;
    if (caseId == null) {
      final clientId = selectedClientId;
      return _DesktopEmptyPane(
        hasClient: clientId != null,
        onCreateClient:
            ref.watch(canManageClientsProvider) ? createClient : null,
        onCreateCase: clientId != null &&
                ref.watch(canManageClinicalCasesProvider)
            ? () => createCaseForClient(clientId)
            : null,
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 14, 14),
      child: DecoratedBox(
        decoration: AdminTokens.surface(context, radius: AdminTokens.radiusXl),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AdminTokens.radiusXl),
          child: ClinicalCaseDetailView(
            key: ValueKey('case-$caseId'),
            caseId: caseId,
            embedded: true,
            onOpenCase: onOpenCase,
            onCaseUpdated: mergeCase,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canClients = ref.watch(canViewClientsProvider);
    final canCases = ref.watch(canViewClinicalCasesProvider);
    if (!canClients && !canCases) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFFF3F7F5),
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
                    border: Border.all(
                      color: AdminTokens.border.withValues(alpha: 0.9),
                    ),
                    boxShadow: AdminTokens.softShadow(context),
                  ),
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
                        style: AdminText.ts(
                          18,
                          FontWeight.w900,
                          AdminTokens.ink,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'برای مشاهدهٔ مراجعان یا پرونده‌ها مجوزی ندارید.',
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

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AdminPage(
        loading: loading,
        error: error ?? '',
        onRetry: load,
        empty: false,
        emptyTitle: '',
        emptySubtitle: '',
        child: ColoredBox(
          color: const Color(0xFFF3F7F5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSidebar(),
              Expanded(child: _buildMain()),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Desktop-only chrome ───────────────────────────────────────────────────

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      style: AdminText.ts(13.5, FontWeight.w600, AdminTokens.ink),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        hintText: 'جستجوی نام، تلفن، کد ملی…',
        hintStyle: AdminText.ts(13, FontWeight.w500, AdminTokens.muted),
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AdminTokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AdminTokens.border.withValues(alpha: 0.9)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AdminTokens.green, width: 1.4),
        ),
      ),
    );
  }
}

class _FilterSegment extends StatelessWidget {
  const _FilterSegment({required this.value, required this.onChanged});

  final ClientWorkspaceFilter value;
  final ValueChanged<ClientWorkspaceFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = <(ClientWorkspaceFilter, String, IconData)>[
      (ClientWorkspaceFilter.all, 'همه', Icons.people_alt_outlined),
      (ClientWorkspaceFilter.activeCases, 'فعال', Icons.folder_open_rounded),
      (ClientWorkspaceFilter.today, 'امروز', Icons.today_rounded),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: _SegChip(
                selected: value == item.$1,
                label: item.$2,
                icon: item.$3,
                onTap: () => onChanged(item.$1),
              ),
            ),
        ],
      ),
    );
  }
}

class _SegChip extends StatelessWidget {
  const _SegChip({
    required this.selected,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AdminTokens.green : Colors.transparent,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: AnimatedContainer(
          duration: AdminTokens.animFast,
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? Colors.white : AdminTokens.muted,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: AdminText.ts(
                  12,
                  FontWeight.w700,
                  selected ? Colors.white : AdminTokens.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrimaryCta extends StatelessWidget {
  const _PrimaryCta({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AdminTokens.green,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      shadowColor: AdminTokens.green.withValues(alpha: 0.35),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AdminTokens.green.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: AdminText.ts(14, FontWeight.w800, Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AdminTokens.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 18, color: AdminTokens.ink),
          ),
        ),
      ),
    );
  }
}

class _ClientRailCard extends StatelessWidget {
  const _ClientRailCard({
    required this.client,
    required this.selected,
    required this.statusText,
    required this.today,
    required this.onTap,
    this.onCreateCase,
  });

  final ClientSummary client;
  final bool selected;
  final String statusText;
  final bool today;
  final VoidCallback onTap;
  final VoidCallback? onCreateCase;

  @override
  Widget build(BuildContext context) {
    final name = client.fullName.trim().isEmpty ? 'مراجع' : client.fullName.trim();
    final initial = name.isEmpty ? '?' : String.fromCharCode(name.runes.first);
    final accent = AdminTokens.green;

    return Material(
      color: selected
          ? Color.alphaBlend(accent.withValues(alpha: 0.10), Colors.white)
          : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: AdminTokens.animMed,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? accent.withValues(alpha: 0.45)
                  : AdminTokens.border.withValues(alpha: 0.85),
              width: selected ? 1.4 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: selected
                        ? [
                            accent,
                            Color.lerp(accent, const Color(0xFF0B6B52), 0.4)!,
                          ]
                        : const [Color(0xFFE8F5F0), Color(0xFFD7EEE6)],
                  ),
                ),
                child: Text(
                  initial,
                  style: AdminText.ts(
                    16,
                    FontWeight.w800,
                    selected ? Colors.white : accent,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(
                        13.5,
                        FontWeight.w800,
                        AdminTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (client.phone.trim().isNotEmpty) client.phone.trim(),
                        statusText,
                      ].join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(
                        11.5,
                        FontWeight.w500,
                        AdminTokens.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onCreateCase != null)
                    TextButton(
                      onPressed: onCreateCase,
                      style: TextButton.styleFrom(
                        foregroundColor: AdminTokens.green,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'ایجاد پرونده',
                        style: AdminText.ts(
                          11.5,
                          FontWeight.w800,
                          AdminTokens.green,
                        ),
                      ),
                    ),
                  if (today)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AdminTokens.orangePale,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'امروز',
                        style: AdminText.ts(
                          10.5,
                          FontWeight.w800,
                          AdminTokens.orange,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySidebarHint extends StatelessWidget {
  const _EmptySidebarHint({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_search_rounded,
              size: 40,
              color: AdminTokens.muted.withValues(alpha: 0.55),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AdminText.ts(13, FontWeight.w600, AdminTokens.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _DesktopEmptyPane extends StatelessWidget {
  const _DesktopEmptyPane({
    required this.hasClient,
    this.onCreateClient,
    this.onCreateCase,
  });

  final bool hasClient;
  final VoidCallback? onCreateClient;
  final VoidCallback? onCreateCase;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      AdminTokens.green.withValues(alpha: 0.18),
                      AdminTokens.tealPale,
                    ],
                  ),
                ),
                child: Icon(
                  hasClient
                      ? Icons.folder_off_outlined
                      : Icons.touch_app_rounded,
                  size: 38,
                  color: AdminTokens.green,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                hasClient
                    ? 'پرونده‌ای برای نمایش نیست'
                    : 'یک مراجع را از فهرست انتخاب کنید',
                textAlign: TextAlign.center,
                style: AdminText.ts(17, FontWeight.w800, AdminTokens.ink),
              ),
              const SizedBox(height: 8),
              Text(
                hasClient
                    ? 'برای این مراجع هنوز پروندهٔ بالینی باز نشده است.'
                    : 'با انتخاب مراجع، پرونده، خط زمانی و جلسات در همین صفحه باز می‌شود.',
                textAlign: TextAlign.center,
                style: AdminText.ts(13, FontWeight.w500, AdminTokens.muted),
              ),
              if (hasClient && onCreateCase != null) ...[
                const SizedBox(height: 18),
                AdminButton(
                  label: 'ایجاد پرونده',
                  icon: Icons.folder_open_outlined,
                  onPressed: onCreateCase,
                ),
              ] else if (!hasClient && onCreateClient != null) ...[
                const SizedBox(height: 18),
                AdminButton(
                  label: 'ثبت مراجع جدید',
                  icon: Icons.person_add_alt_1_rounded,
                  onPressed: onCreateClient,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
