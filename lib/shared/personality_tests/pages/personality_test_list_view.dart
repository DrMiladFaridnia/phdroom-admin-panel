// کاتالوگ آزمون‌های شخصیت — مسیر مشتری /personality-tests/exams

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/providers/cart_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam_purchase_gate.dart';

class PersonalityTestListView extends StatefulWidget {
  const PersonalityTestListView({super.key});

  @override
  State<PersonalityTestListView> createState() =>
      _PersonalityTestListViewState();
}

class _ExamRow {
  const _ExamRow({
    required this.id,
    required this.name,
    required this.examType,
    required this.typeLabel,
    required this.hasAccess,
    required this.subscriptionCovered,
  });

  final int id;
  final String name;
  final String examType;
  final String typeLabel;
  final bool hasAccess;
  final bool subscriptionCovered;
}

class _PersonalityTestListViewState extends State<PersonalityTestListView> {
  static const _pageSizeDesktop = 6;

  List<_ExamRow> _all = const [];
  bool _loading = true;
  String? _typeFilter;
  String _query = '';
  int _page = 1;
  bool _grid = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final res = await ApiClient().dio.get('/api/personality-tests/exams/');
      final raw = res.data;
      List list;
      if (raw is Map && raw['data'] is List) {
        list = raw['data'] as List;
      } else if (raw is List) {
        list = raw;
      } else {
        list = const [];
      }
      final rows = <_ExamRow>[
        for (final e in list)
          if (e is Map)
            _ExamRow(
              id: (e['id'] as num?)?.toInt() ?? 0,
              name: '${e['name'] ?? ''}',
              examType: '${e['exam_type'] ?? ''}',
              typeLabel: '${e['exam_type_display'] ?? e['exam_type'] ?? ''}',
              hasAccess: e['has_access'] == true,
              subscriptionCovered: e['subscription_covered'] == true,
            ),
      ];
      // مرتب‌سازی نزولی id تا صفحهٔ ۱ آزمون‌های جدیدتر را نشان دهد
      rows.sort((a, b) => b.id.compareTo(a.id));
      if (!mounted) return;
      setState(() {
        _all = rows;
        _loading = false;
      });
    } on DioException {
      if (!mounted) return;
      setState(() => _loading = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<_ExamRow> get _filtered {
    var list = _all;
    if (_typeFilter != null && _typeFilter!.isNotEmpty) {
      list = list.where((e) => e.examType == _typeFilter).toList();
    }
    final q = _query.trim();
    if (q.isNotEmpty) {
      list = list.where((e) => e.name.contains(q)).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= 1100;
    final filtered = _filtered;
    final pageSize = desktop ? _pageSizeDesktop : filtered.length.clamp(1, 50);
    final total = filtered.length;
    final totalPages = total == 0 ? 1 : ((total - 1) ~/ pageSize) + 1;
    final page = _page.clamp(1, totalPages);
    final start = total == 0 ? 0 : (page - 1) * pageSize;
    final end = total == 0 ? 0 : (start + pageSize).clamp(0, total);
    final pageItems = filtered.sublist(start, end);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final typeSidebar = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'دسته‌بندی آزمون‌ها',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        _typeChip('همه آزمون‌ها', null),
        for (final t in {
          for (final e in _all) e.examType: e.typeLabel,
        }.entries)
          _typeChip(t.value.isEmpty ? t.key : t.value, t.key),
        const SizedBox(height: 16),
        const Text(
          'فیلترهای بیشتر',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: () => setState(() {}),
          child: const Text('اعمال فیلترها'),
        ),
      ],
    );

    final listBody = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'جستجو',
                  isDense: true,
                ),
                onChanged: (v) => setState(() {
                  _query = v;
                  _page = 1;
                }),
              ),
            ),
            IconButton(
              key: const ValueKey('exams-view-grid'),
              onPressed: () => setState(() => _grid = !_grid),
              icon: Icon(_grid ? Icons.view_list : Icons.grid_view),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          total == 0
              ? 'نمایش ۰ تا ۰ از ۰ آزمون'
              : 'نمایش ${start + 1} تا $end از $total آزمون',
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: pageItems.length,
            itemBuilder: (context, i) {
              final e = pageItems[i];
              final owned = e.hasAccess;
              return ListTile(
                title: Text(e.name),
                subtitle: Text(e.typeLabel),
                trailing: owned
                    ? TextButton(
                        onPressed: () {
                          context.go(
                            examWizardRoute(e.examType) ?? examCatalogRoute,
                          );
                        },
                        child: const Text('شروع آزمون'),
                      )
                    : e.subscriptionCovered
                        ? const Text('با اشتراک شما')
                        : TextButton(
                            onPressed: () {
                              try {
                                context.read<CartProvider>();
                              } catch (_) {}
                            },
                            child: const Text('افزودن به سبد خرید'),
                          ),
              );
            },
          ),
        ),
        if (desktop && totalPages > 1)
          Row(
            children: [
              for (var p = 1; p <= totalPages; p++)
                TextButton(
                  onPressed: () => setState(() => _page = p),
                  child: Text('$p'),
                ),
            ],
          ),
      ],
    );

    if (!desktop) {
      return Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _typeChip('همه', null),
                for (final t in {
                  for (final e in _all) e.examType: e.typeLabel,
                }.entries)
                  _typeChip(t.value.isEmpty ? t.key : t.value, t.key),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text('فیلترها'),
          Expanded(child: listBody),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: 260, child: SingleChildScrollView(child: typeSidebar)),
        const VerticalDivider(width: 1),
        Expanded(child: Padding(padding: const EdgeInsets.all(12), child: listBody)),
      ],
    );
  }

  Widget _typeChip(String label, String? code) {
    return InkWell(
      onTap: () => setState(() {
        _typeFilter = code;
        _page = 1;
      }),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        child: Text(
          label,
          style: TextStyle(
            fontWeight:
                _typeFilter == code ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
