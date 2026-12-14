// lib/app/pages/customer/subscription_admin/subscription_features_view.dart
//
// «قابلیت‌های اشتراک» — سوار بر Admin UI Kit (مرجع: اخبار + KPI تخفیف‌ها).
// داده از API واقعی؛ فیلترها چون بک‌اند admin/features paginate/search
// نمی‌کند، روی کل لیستِ همان لود کلاینت‌ساید اعمال می‌شوند.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/features_admin_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscription_admin_kit.dart';

// ============================================================
// 📊 مدل داده قابلیت
// ============================================================

enum FeatType { quota, access, limit, benefit }

class _Feature {
  const _Feature({
    required this.title,
    required this.code,
    required this.module,
    required this.moduleIcon,
    required this.tone,
    required this.type,
    required this.unit,
    required this.scope,
    required this.reset,
    required this.measurable,
    required this.addon,
    required this.active,
    this.id = 0,
  });

  final String title;
  final String code;
  final String module;
  final IconData moduleIcon;
  final String tone;
  final FeatType type;
  final String unit;
  final String scope;
  final String reset;
  final bool measurable;
  final bool addon;
  final bool active;
  final int id;

  static const Map<String, IconData> _moduleIcons = {
    'matchmaking': Icons.favorite_border_rounded,
    'learning': Icons.school_outlined,
    'tests': Icons.assignment_outlined,
    'consultation': Icons.chat_bubble_outline_rounded,
    'profile': Icons.person_outline_rounded,
  };

  static FeatType _typeOf(String t) => switch (t) {
        'ACCESS' => FeatType.access,
        'LIMIT' => FeatType.limit,
        'BENEFIT' => FeatType.benefit,
        _ => FeatType.quota,
      };

  static String _unitFa(String u) => switch (u) {
        'count' => 'تعداد',
        'request' => 'درخواست',
        'user' => 'کاربر',
        'case' => 'پرونده',
        'gb' => 'گیگابایت',
        'percent' => 'درصد',
        'toman' => 'تومان',
        'boolean' => 'بله/خیر',
        _ => u,
      };

  static String _scopeFa(String s) => switch (s) {
        'CUSTOMER' => 'متقاضی',
        'USER' => 'کاربر',
        'CENTER' => 'مرکز',
        'REGION' => 'موسسه',
        _ => s,
      };

  static String _resetFa(String r) => switch (r) {
        'MONTHLY' => 'ماهانه',
        'DAILY' => 'روزانه',
        'WEEKLY' => 'هفتگی',
        'SUBSCRIPTION_PERIOD' => 'دورهٔ اشتراک',
        _ => 'بدون بازنشانی',
      };

  String get typeFa => switch (type) {
        FeatType.quota => 'سهمیه',
        FeatType.access => 'دسترسی',
        FeatType.limit => 'سقف',
        FeatType.benefit => 'مزیت',
      };

  factory _Feature.fromApi(FeatureModel f) {
    final modCode =
        f.moduleCode.isNotEmpty ? f.moduleCode : f.code.split('.').first;
    return _Feature(
      id: f.id,
      title: f.title,
      code: f.fullKey.isEmpty ? f.code : f.fullKey,
      module: modCode,
      moduleIcon: _moduleIcons[modCode] ?? Icons.extension_outlined,
      tone: modCode == 'matchmaking' ? 'pink' : 'blue',
      type: _typeOf(f.featureType),
      unit: _unitFa(f.unit),
      scope: _scopeFa(f.scopeType),
      reset: _resetFa(f.defaultResetType),
      measurable: f.isMetered,
      addon: f.supportsAddon,
      active: f.isActive,
    );
  }
}

class SubscriptionFeaturesView extends StatefulWidget {
  const SubscriptionFeaturesView({super.key});

  @override
  State<SubscriptionFeaturesView> createState() =>
      _SubscriptionFeaturesViewState();
}

class _SubscriptionFeaturesViewState extends State<SubscriptionFeaturesView> {
  final SubscriptionAdminService _service = SubscriptionAdminService();
  static const int _pageSize = 20;

  bool _loading = true;
  String _error = '';
  List<FeatureModel> _all = const [];
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  String _fModule = 'همه ماژول‌ها';
  String _fType = 'همه انواع';
  String _fScope = 'همه';
  String _fMetered = 'همه';
  String _fStatus = 'همه';
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  List<_Feature> get _features => _all.map(_Feature.fromApi).toList();

  List<_Feature> get _filtered {
    final q = _search.text.trim().toLowerCase();
    return _features.where((f) {
      if (q.isNotEmpty &&
          !f.title.toLowerCase().contains(q) &&
          !f.code.toLowerCase().contains(q)) {
        return false;
      }
      if (_fModule != 'همه ماژول‌ها' && f.module != _fModule) return false;
      if (_fType != 'همه انواع') {
        final want = switch (_fType) {
          'QUOTA' => FeatType.quota,
          'ACCESS' => FeatType.access,
          'LIMIT' => FeatType.limit,
          _ => FeatType.benefit,
        };
        if (f.type != want) return false;
      }
      if (_fScope != 'همه' && f.scope != _fScope) return false;
      if (_fMetered == 'بله' && !f.measurable) return false;
      if (_fMetered == 'خیر' && f.measurable) return false;
      if (_fStatus == 'فعال' && !f.active) return false;
      if (_fStatus == 'غیرفعال' && f.active) return false;
      return true;
    }).toList();
  }

  List<String> get _moduleOptions {
    final mods = <String>{for (final f in _features) f.module};
    return ['همه ماژول‌ها', ...mods.toList()..sort()];
  }

  int get _pages =>
      (_filtered.length / _pageSize).ceil().clamp(1, 1 << 30);

  List<_Feature> get _pageRows {
    final start = (_page - 1) * _pageSize;
    if (start >= _filtered.length) return const [];
    return _filtered.sublist(
        start, (start + _pageSize).clamp(0, _filtered.length));
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      setState(() => _page = 1);
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final rows = await _service.listFeatures();
      if (!mounted) return;
      setState(() {
        _all = rows;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _openForm([FeatureModel? existing]) async {
    final ok = await showFeatureFormDialog(context, existing: existing);
    if (ok == true) await _load();
  }

  /// مشاهدهٔ فقط‌خواندنی قابلیت؛ دکمهٔ «ویرایش» داخل دیالوگ، فرم را باز می‌کند.
  void _openDetails(FeatureModel raw) {
    showFeatureDetailsDialog(context, raw, onEdit: () => _openForm(raw));
  }

  void _clearFilters() {
    setState(() {
      _search.clear();
      _fModule = 'همه ماژول‌ها';
      _fType = 'همه انواع';
      _fScope = 'همه';
      _fMetered = 'همه';
      _fStatus = 'همه';
      _page = 1;
    });
  }

  String _rangeLabel() {
    final t = _filtered.length;
    if (t == 0) return 'بدون مورد';
    final from = (_page - 1) * _pageSize + 1;
    final to = (_page * _pageSize) > t ? t : _page * _pageSize;
    return 'نمایش ${CommerceFormat.qty(from)} تا ${CommerceFormat.qty(to)} '
        'از ${CommerceFormat.qty(t)} مورد';
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _filtered.isEmpty,
      emptyTitle: _features.isEmpty
          ? 'هنوز قابلیتی تعریف نشده است'
          : 'هیچ موردی با این فیلترها یافت نشد',
      emptySubtitle: _features.isEmpty ? '' : 'فیلترها را تغییر دهید',
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          Widget dd(double w, Widget child) => SizedBox(width: w, child: child);
          final fields = <Widget>[
            dd(
              170,
              AdminDropdown<String>(
                value: _fModule,
                items: [for (final m in _moduleOptions) (m, m)],
                onChanged: (v) => setState(() {
                  _fModule = v ?? 'همه ماژول‌ها';
                  _page = 1;
                }),
              ),
            ),
            dd(
              150,
              AdminDropdown<String>(
                value: _fType,
                items: const [
                  ('همه انواع', 'همه انواع'),
                  ('QUOTA', 'سهمیه'),
                  ('ACCESS', 'دسترسی'),
                  ('LIMIT', 'سقف'),
                  ('BENEFIT', 'مزیت'),
                ],
                onChanged: (v) => setState(() {
                  _fType = v ?? 'همه انواع';
                  _page = 1;
                }),
              ),
            ),
            dd(
              130,
              AdminDropdown<String>(
                value: _fScope,
                items: const [
                  ('همه', 'همه دامنه‌ها'),
                  ('متقاضی', 'متقاضی'),
                  ('مرکز', 'مرکز'),
                  ('موسسه', 'موسسه'),
                  ('کاربر', 'کاربر (قدیمی)'),
                ],
                onChanged: (v) => setState(() {
                  _fScope = v ?? 'همه';
                  _page = 1;
                }),
              ),
            ),
            dd(
              150,
              AdminDropdown<String>(
                value: _fMetered,
                items: const [
                  ('همه', 'اندازه‌گیری: همه'),
                  ('بله', 'قابل اندازه‌گیری'),
                  ('خیر', 'غیرقابل اندازه‌گیری'),
                ],
                onChanged: (v) => setState(() {
                  _fMetered = v ?? 'همه';
                  _page = 1;
                }),
              ),
            ),
            dd(
              120,
              AdminDropdown<String>(
                value: _fStatus,
                items: const [
                  ('همه', 'همه وضعیت‌ها'),
                  ('فعال', 'فعال'),
                  ('غیرفعال', 'غیرفعال'),
                ],
                onChanged: (v) => setState(() {
                  _fStatus = v ?? 'همه';
                  _page = 1;
                }),
              ),
            ),
            AdminSearchField(
              controller: _search,
              hint: 'جستجو بر اساس عنوان یا کد قابلیت...',
              onChanged: _onSearchChanged,
              width: narrow ? 280 : null,
            ),
            AdminButton(
              label: 'پاک کردن',
              icon: Icons.refresh_rounded,
              kind: AdminButtonKind.ghost,
              onPressed: _clearFilters,
            ),
            AdminButton(
              label: 'تعریف قابلیت جدید',
              onPressed: () => _openForm(),
            ),
          ];
          // در حالت عریض، سرچ باید Expanded باشد (وگرنه TextField
          // بی‌عرض شده و کل صفحه layout نمی‌شود)
          return AdminFilterBar(
            narrow: narrow,
            children: narrow
                ? fields
                : [
                    for (final f in fields)
                      if (f is AdminSearchField) Expanded(child: f) else f,
                  ],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1180,
        page: _page,
        pages: _pages,
        rangeText: _rangeLabel(),
        onPage: (p) => setState(() => _page = p),
        columns: const [
          AdminColumn('عنوان قابلیت', flex: 3),
          AdminColumn('کد', flex: 3),
          AdminColumn('ماژول', flex: 2),
          AdminColumn('نوع', flex: 1),
          AdminColumn('واحد', flex: 1),
          AdminColumn('دامنه', flex: 1),
          AdminColumn('بازنشانی', flex: 2),
          AdminColumn('اندازه‌گیری', flex: 1,
              alignment: AlignmentDirectional.center),
          AdminColumn('افزودنی', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('وضعیت', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('عملیات', flex: 2,
              alignment: AlignmentDirectional.center),
        ],
        rows: [
          for (final f in _pageRows)
            AdminRowData(
              onTap: () => _openDetails(_all.firstWhere((x) => x.id == f.id)),
              mobile: [
                AdminMobileField('عنوان', f.title),
                AdminMobileField('وضعیت', _ActiveDot(active: f.active)),
                AdminMobileField('کد', AdminLtrText(f.code, style: adminCellStyle())),
                AdminMobileField('ماژول', f.module),
                AdminMobileField('نوع', f.typeFa),
                AdminMobileField('دامنه', f.scope),
                AdminMobileField('بازنشانی', f.reset),
              ],
              cells: [
                Text(f.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: adminCellStyle(bold: true)),
                AdminLtrText(f.code,
                    style: adminCellStyle(
                        color: AdminTokens.blue, bold: true)),
                Row(
                  children: [
                    SaModuleIcon(icon: f.moduleIcon, tone: f.tone),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(f.module,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: adminCellStyle()),
                    ),
                  ],
                ),
                Text(f.typeFa, style: adminCellStyle()),
                Text(f.unit, style: adminCellStyle()),
                Text(f.scope, style: adminCellStyle()),
                Text(f.reset, style: adminCellStyle()),
                SaTrueFalseDot(ok: f.measurable),
                SaTrueFalseDot(ok: f.addon),
                _ActiveDot(active: f.active),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.eye,
                      tooltip: 'جزئیات',
                      onTap: () =>
                          _openDetails(_all.firstWhere((x) => x.id == f.id)),
                    ),
                    const SizedBox(width: 5),
                    AdminRowActionIcon(
                      icon: IconsaxPlusLinear.edit,
                      tooltip: 'ویرایش',
                      onTap: () =>
                          _openForm(_all.firstWhere((x) => x.id == f.id)),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ActiveDot extends StatelessWidget {
  const _ActiveDot({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    return SaBadge(
      label: active ? 'فعال' : 'غیرفعال',
      color: active ? AdminTokens.green : AdminTokens.red,
      bg: active ? AdminTokens.greenPale : AdminTokens.redPale,
    );
  }
}
