// Admin · secure documents list (Admin UI Kit).

import 'package:documents/documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class DocumentsManageView extends ConsumerStatefulWidget {
  const DocumentsManageView({super.key});

  @override
  ConsumerState<DocumentsManageView> createState() =>
      _DocumentsManageViewState();
}

class _DocumentsManageViewState extends ConsumerState<DocumentsManageView> {
  bool _loading = true;
  String? _error;
  List<DocumentData> _items = const [];
  final _searchCtrl = TextEditingController();
  /// GW3-05 · filter existing docs menu for teaching contracts (no new menu).
  String _entityFilter = 'همه';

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

  Future<void> _load() async {
    if (!ref.read(canViewDocumentsProvider)) {
      setState(() {
        _loading = false;
        _items = const [];
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final entityType =
          _entityFilter == 'قرارداد مدرس' ? 'teaching_contract' : null;
      final items = await ref.read(documentsRepositoryProvider).listDocuments(
            centerId: center.centerId,
            regionId: center.regionId,
            entityType: entityType,
          );
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'بارگذاری اسناد ناموفق بود';
      });
    }
  }

  List<DocumentData> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _items;
    return _items
        .where((e) => e.title.contains(q) || e.contentType.contains(q))
        .toList();
  }

  String _formatBytes(int n) {
    if (n < 1024) return '$n B';
    if (n < 1024 * 1024) return '${(n / 1024).toStringAsFixed(1)} KB';
    return '${(n / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canViewDocumentsProvider)) {
      return const Scaffold(
        body: Center(child: Text(DocumentsStrings.noPermission)),
      );
    }

    final rows = _filtered;
    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      empty: !_loading && _error == null && rows.isEmpty,
      emptyTitle: DocumentsStrings.empty,
      emptySubtitle: DocumentsStrings.listTitle,
      kpis: [
        AdminKpiData(
          label: DocumentsStrings.listTitle,
          value: CommerceFormat.qty(_items.length),
          icon: Icons.folder_open_outlined,
          tone: KpiTone.blue,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminSearchField(
            controller: _searchCtrl,
            hint: 'جستجوی عنوان سند…',
            onChanged: (_) => setState(() {}),
            width: 280,
          ),
          SizedBox(
            width: 180,
            child: AdminDropdown<String>(
              value: _entityFilter,
              items: const [
                ('همه', 'همه اسناد'),
                ('قرارداد مدرس', 'قرارداد مدرس'),
              ],
              onChanged: (v) {
                setState(() => _entityFilter = v ?? 'همه');
                _load();
              },
            ),
          ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh,
            kind: AdminButtonKind.ghost,
            onPressed: _loading
                ? null
                : () {
                    setState(() {
                      _entityFilter = 'همه';
                      _searchCtrl.clear();
                    });
                    _load();
                  },
          ),
        ],
      ),
      child: AdminTableBox(
        columns: const [
          AdminColumn('عنوان', flex: 3),
          AdminColumn('نوع', flex: 2),
          AdminColumn('حجم', flex: 1),
          AdminColumn('نسخه', flex: 1),
          AdminColumn('کلاس داده', flex: 1),
        ],
        rows: [
          for (final item in rows)
            AdminRowData(
              mobile: [
                AdminMobileField('عنوان', item.title),
                AdminMobileField('نوع', item.contentType),
                AdminMobileField('حجم', _formatBytes(item.sizeBytes)),
                AdminMobileField('نسخه', '${item.currentVersion}'),
                AdminMobileField('کلاس داده', item.dataClass),
              ],
              cells: [
                Text(item.title, style: adminCellStyle(bold: true)),
                Text(item.contentType, style: adminCellStyle()),
                Text(_formatBytes(item.sizeBytes), style: adminCellStyle()),
                Text('${item.currentVersion}', style: adminCellStyle()),
                Text(item.dataClass, style: adminCellStyle()),
              ],
            ),
        ],
      ),
    );
  }
}
