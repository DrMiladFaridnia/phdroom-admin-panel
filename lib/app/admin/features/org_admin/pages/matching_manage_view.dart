// GHX-05 / GHX-FIX2 · مدیریت تطبیق شغلی — الگوی AdminPage + دیالوگ ایجاد تخفیف.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/ghadir_shared/ghadir_option_loaders.dart';
import 'package:smart_admin_app/app/services/services/ghadir_matching/ghadir_matching_service.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class MatchingManageView extends StatefulWidget {
  const MatchingManageView({super.key});

  @override
  State<MatchingManageView> createState() => _MatchingManageViewState();
}

class _MatchingManageViewState extends State<MatchingManageView> {
  final _service = GhadirMatchingService();
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _suggestions = const [];
  Map<String, dynamic> _weightsPayload = const {};
  bool _loading = true;
  String _error = '';
  String _filter = 'pending';

  static const _primaryKeys = ['skill', 'field_of_study', 'gpa', 'experience'];
  static const _labels = {
    'skill': 'مهارت',
    'field_of_study': 'رشته',
    'gpa': 'معدل',
    'experience': 'سابقه',
  };

  ({int centerId, int regionId}) get _scope {
    final c = context.read<CenterProvider>();
    return (centerId: c.centerId, regionId: c.regionId);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final s = _scope;
      final weights = await _service.listWeights(
        centerId: s.centerId,
        regionId: s.regionId,
      );
      final rows = await _service.listSuggestions(
        centerId: s.centerId,
        regionId: s.regionId,
        reviewStatus: _filter.isEmpty ? null : _filter,
      );
      if (!mounted) return;
      setState(() {
        _weightsPayload = weights;
        _suggestions = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Map<String, int> get _activeWeights {
    final items = _weightsPayload['items'];
    if (items is List) {
      for (final row in items) {
        if (row is Map && row['is_active'] == true && row['weights'] is Map) {
          return {
            for (final e in (row['weights'] as Map).entries)
              e.key.toString(): int.tryParse('${e.value}') ?? 0,
          };
        }
      }
    }
    final defaults = _weightsPayload['defaults'];
    if (defaults is Map && defaults['weights'] is Map) {
      return {
        for (final e in (defaults['weights'] as Map).entries)
          e.key.toString(): int.tryParse('${e.value}') ?? 0,
      };
    }
    return const {
      'skill': 25,
      'courses_certs': 15,
      'field_of_study': 15,
      'gpa': 10,
      'experience': 10,
      'interest': 10,
      'degree': 10,
      'work_conditions': 5,
    };
  }

  List<Map<String, dynamic>> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _suggestions;
    return _suggestions.where((row) {
      final hay =
          '${row['job_title'] ?? ''} ${row['dossier_label'] ?? ''} ${row['review_status'] ?? ''}';
      return hay.contains(q);
    }).toList();
  }

  Future<void> _editWeights() async {
    final current = Map<String, int>.from(_activeWeights);
    final controllers = {
      for (final k in _primaryKeys)
        k: TextEditingController(text: '${current[k] ?? 0}'),
    };
    final busy = ValueNotifier<bool>(false);
    final ok = await showAdminDialog<bool>(
      context,
      title: 'وزن معیارهای تطبیق',
      subtitle: 'جمع چهار معیار اصلی باید ۱۰۰ باشد',
      icon: Icons.tune_outlined,
      width: 660,
      height: 560,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'مهارت، رشته، معدل و سابقه را تنظیم کنید.',
            ),
            const SizedBox(height: 14),
            for (final k in _primaryKeys) ...[
              KitTextField(
                controller: controllers[k]!,
                label: _labels[k] ?? k,
                icon: Icons.percent_outlined,
                required: true,
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(false),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ذخیره و فعال‌سازی',
          onPressed: () async {
            final next = <String, int>{
              for (final k in _primaryKeys)
                k: int.tryParse(controllers[k]!.text.trim()) ?? 0,
            };
            final sum = next.values.fold<int>(0, (a, b) => a + b);
            if (sum != 100) return;
            busy.value = true;
            final nav = Navigator.of(context, rootNavigator: true);
            try {
              final s = _scope;
              final version = 'v${DateTime.now().millisecondsSinceEpoch}';
              await _service.createWeightSet(
                centerId: s.centerId,
                regionId: s.regionId,
                version: version,
                label: 'تنظیم کارشناس',
                weights: next,
                activate: true,
              );
              nav.pop(true);
            } finally {
              busy.value = false;
            }
          },
        ),
      ],
    );
    for (final c in controllers.values) {
      c.dispose();
    }
    if (ok == true) await _reload();
  }

  Future<void> _review(Map<String, dynamic> row, String status) async {
    final s = _scope;
    await _service.reviewScore(
      scoreId: row['id'] as int,
      centerId: s.centerId,
      regionId: s.regionId,
      reviewStatus: status,
    );
    await _reload();
  }

  Future<void> _introduce(Map<String, dynamic> row) async {
    final s = _scope;
    await _service.introduceScore(
      scoreId: row['id'] as int,
      centerId: s.centerId,
      regionId: s.regionId,
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeWeights;
    final rows = _filtered;
    final pending =
        _suggestions.where((r) => '${r['review_status']}' == 'pending').length;
    final approved = _suggestions
        .where((r) => '${r['review_status']}' == 'approved')
        .length;
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && rows.isEmpty,
      emptyTitle: 'پیشنهاد تطبیقی نیست',
      emptySubtitle: 'پس از اجرای تطبیق، پیشنهادها اینجا می‌آیند',
      onRetry: _reload,
      kpis: [
        AdminKpiData(
          label: 'پیشنهادها',
          value: CommerceFormat.qty(_suggestions.length),
          icon: Icons.handshake_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'در انتظار',
          value: CommerceFormat.qty(pending),
          icon: Icons.hourglass_empty,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'تأییدشده',
          value: CommerceFormat.qty(approved),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'جمع وزن اصلی',
          value: CommerceFormat.qty(
            _primaryKeys.fold<int>(0, (a, k) => a + (active[k] ?? 0)),
          ),
          icon: Icons.tune_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final status = SizedBox(
            width: 160,
            child: AdminDropdown<String>(
              value: _filter.isEmpty ? 'همه' : _filter,
              items: const [
                ('pending', 'در انتظار'),
                ('approved', 'تأییدشده'),
                ('rejected', 'ردشده'),
                ('همه', 'همه'),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() => _filter = v == 'همه' ? '' : v);
                _reload();
              },
            ),
          );
          final search = AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجو بر اساس آگهی یا پرونده…',
            width: narrow ? 280 : null,
            onChanged: (_) => setState(() {}),
          );
          final weightsBtn = AdminButton(
            label: 'وزن معیارها',
            icon: Icons.tune_outlined,
            kind: AdminButtonKind.ghost,
            onPressed: _editWeights,
          );
          final reset = AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _searchCtrl.clear();
              setState(() => _filter = 'pending');
              _reload();
            },
          );
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? [status, search, weightsBtn, reset]
                : [status, Expanded(child: search), weightsBtn, reset],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1000,
        columns: const [
          AdminColumn('آگهی', flex: 3),
          AdminColumn('امتیاز', flex: 1),
          AdminColumn('پرونده', flex: 2),
          AdminColumn('وضعیت بازبینی', flex: 2),
          AdminColumn('عملیات', flex: 3),
        ],
        rows: [
          for (final row in rows)
            AdminRowData(
              mobile: [
                AdminMobileField(
                  'آگهی',
                  '${row['job_title'] ?? 'آگهی'}',
                ),
                AdminMobileField(
                  'امتیاز',
                  '${row['effective_score'] ?? row['score'] ?? '—'}',
                ),
                AdminMobileField(
                  'وضعیت',
                  ghadirStatusFa('${row['review_status'] ?? ''}'),
                ),
              ],
              cells: [
                Text(
                  '${row['job_title'] ?? 'آگهی'}',
                  style: adminCellStyle(bold: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${row['effective_score'] ?? row['score'] ?? '—'}',
                  style: adminCellStyle(),
                ),
                Text(
                  '${row['dossier_label'] ?? row['student_name'] ?? 'پرونده'}',
                  style: adminCellStyle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  ghadirStatusFa('${row['review_status'] ?? ''}'),
                  style: adminCellStyle(),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.check_circle_outline,
                      tooltip: 'تأیید',
                      onTap: () => _review(row, 'approved'),
                    ),
                    const SizedBox(width: 6),
                    AdminRowActionIcon(
                      icon: Icons.cancel_outlined,
                      tooltip: 'رد',
                      onTap: () => _review(row, 'rejected'),
                    ),
                    if (row['can_introduce'] == true) ...[
                      const SizedBox(width: 6),
                      AdminRowActionIcon(
                        icon: Icons.send_outlined,
                        tooltip: 'ارسال به کارفرما',
                        onTap: () => _introduce(row),
                      ),
                    ],
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
