import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

/// Admin Kit summary for `/user-insights/admin` (W0-02).
class UserInsightsAdminView extends StatefulWidget {
  const UserInsightsAdminView({super.key});

  @override
  State<UserInsightsAdminView> createState() => _UserInsightsAdminViewState();
}

class _UserInsightsAdminViewState extends State<UserInsightsAdminView> {
  bool _loading = true;
  String _error = '';
  int _totalEvents = 0;
  int _errorCount = 0;
  double _errorRate = 0;
  List<Map<String, dynamic>> _topScreens = const [];
  List<Map<String, dynamic>> _funnel = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final res = await ApiClient().dio.get(
        '/api/v1/user-insights/admin/summary/',
        queryParameters: {
          'center_id': center.centerId,
          'region_id': center.regionId,
        },
      );
      final raw = res.data;
      final data = raw is Map && raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : (raw is Map
              ? Map<String, dynamic>.from(raw)
              : <String, dynamic>{});
      final screens = (data['top_screens'] as List?)
              ?.whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          const <Map<String, dynamic>>[];
      final funnel = (data['funnel'] as List?)
              ?.whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList() ??
          const <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        _totalEvents = (data['total_events'] as num?)?.toInt() ?? 0;
        _errorCount = (data['error_count'] as num?)?.toInt() ?? 0;
        _errorRate = (data['error_rate'] as num?)?.toDouble() ?? 0;
        _topScreens = screens;
        _funnel = funnel;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت خلاصه رفتار کاربران';
      });
    }
  }

  String _labelOf(Map<String, dynamic> row) {
    for (final key in ['screen', 'name', 'step', 'label', 'path']) {
      final v = row[key]?.toString().trim();
      if (v != null && v.isNotEmpty) return v;
    }
    return 'مورد';
  }

  int _countOf(Map<String, dynamic> row) {
    for (final key in ['count', 'events', 'value', 'total']) {
      final v = row[key];
      if (v is num) return v.toInt();
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading &&
          _error.isEmpty &&
          _topScreens.isEmpty &&
          _funnel.isEmpty &&
          _totalEvents == 0,
      emptyTitle: 'هنوز رویدادی ثبت نشده',
      emptySubtitle: 'پس از فعالیت کاربران، خلاصه رفتار اینجا نمایش داده می‌شود',
      kpis: [
        AdminKpiData(
          label: 'کل رویدادها',
          value: CommerceFormat.qty(_totalEvents),
          icon: Icons.insights_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'خطاها',
          value: CommerceFormat.qty(_errorCount),
          icon: Icons.error_outline,
          tone: KpiTone.orange,
        ),
        AdminKpiData(
          label: 'نرخ خطا',
          value: CommerceFormat.qty(_errorRate.round()),
          icon: Icons.percent_outlined,
          tone: KpiTone.purple,
        ),
        AdminKpiData(
          label: 'صفحات پرتکرار',
          value: CommerceFormat.qty(_topScreens.length),
          icon: Icons.web_asset_outlined,
          tone: KpiTone.green,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_topScreens.isNotEmpty) ...[
            Text(
              'صفحات پرتکرار',
              style: AdminText.ts(
                AdminText.sectionTitle,
                FontWeight.w700,
                AdminTokens.ink,
              ),
            ),
            const SizedBox(height: 10),
            AdminTableBox(
              columns: const [
                AdminColumn('صفحه', flex: 3),
                AdminColumn(
                  'تعداد',
                  flex: 1,
                  alignment: AlignmentDirectional.centerEnd,
                ),
              ],
              rows: [
                for (final row in _topScreens)
                  AdminRowData(
                    cells: [
                      Text(_labelOf(row)),
                      Text(CommerceFormat.qty(_countOf(row))),
                    ],
                    mobile: [
                      AdminMobileField('صفحه', _labelOf(row)),
                      AdminMobileField(
                        'تعداد',
                        CommerceFormat.qty(_countOf(row)),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 18),
          ],
          if (_funnel.isNotEmpty) ...[
            Text(
              'قیف رفتار',
              style: AdminText.ts(
                AdminText.sectionTitle,
                FontWeight.w700,
                AdminTokens.ink,
              ),
            ),
            const SizedBox(height: 10),
            AdminTableBox(
              columns: const [
                AdminColumn('گام', flex: 3),
                AdminColumn(
                  'تعداد',
                  flex: 1,
                  alignment: AlignmentDirectional.centerEnd,
                ),
              ],
              rows: [
                for (final row in _funnel)
                  AdminRowData(
                    cells: [
                      Text(_labelOf(row)),
                      Text(CommerceFormat.qty(_countOf(row))),
                    ],
                    mobile: [
                      AdminMobileField('گام', _labelOf(row)),
                      AdminMobileField(
                        'تعداد',
                        CommerceFormat.qty(_countOf(row)),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
