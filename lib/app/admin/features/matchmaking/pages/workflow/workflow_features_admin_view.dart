// lib/app/pages/matchmaking/views/workflow/workflow_features_admin_view.dart
// «مدیریت ویژگی‌های گردش‌کار» — رجیستری قابلیت‌های سامانه. این داده‌ها را
// کد/سید بک‌اند می‌سازد و endpoint نوشتنی ندارد، پس صفحه فقط‌خواندنی است و
// Schema تنظیمات هر ویژگی را از همان پاسخ بک‌اند رندر می‌کند.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/models/workflow_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/services/workflow_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscription_admin_kit.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/workflow/workflow_admin_shared.dart';

class WorkflowFeaturesAdminView extends StatefulWidget {
  const WorkflowFeaturesAdminView({super.key});

  @override
  State<WorkflowFeaturesAdminView> createState() =>
      _WorkflowFeaturesAdminViewState();
}

class _WorkflowFeaturesAdminViewState extends State<WorkflowFeaturesAdminView> {
  List<WorkflowFeatureModel> _features = const [];
  bool _loading = true;
  String _error = '';
  String _fPlacement = 'ALL';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    final scope = context.read<CenterProvider>();
    try {
      final features = await WorkflowAdminService().features(
        centerId: scope.centerId,
        regionId: scope.regionId,
      );
      if (!mounted) return;
      setState(() {
        _features = features;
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

  List<WorkflowFeatureModel> get _rows => _fPlacement == 'ALL'
      ? _features
      : _features.where((f) => f.placementType == _fPlacement).toList();

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'ویژگی‌ای ثبت نشده',
      emptySubtitle: 'سید اولیهٔ گردش‌کار روی پایگاه داده اجرا نشده است',
      kpis: [
        AdminKpiData(
          label: 'کل ویژگی‌ها',
          value: CommerceFormat.qty(_features.length),
          icon: Icons.category_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'اجباری',
          value: CommerceFormat.qty(_features.where((f) => f.isLocked).length),
          icon: Icons.lock_outline_rounded,
          tone: KpiTone.red,
        ),
        AdminKpiData(
          label: 'اختیاری',
          value: CommerceFormat.qty(
              _features.where((f) => f.placementType == 'OPTIONAL').length),
          icon: Icons.tune_rounded,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'دارای تنظیمات',
          value: CommerceFormat.qty(
              _features.where((f) => f.hasSettings).length),
          icon: Icons.settings_outlined,
          tone: KpiTone.purple,
        ),
      ],
      filter: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < AdminTokens.filterWrapBreakpoint;
          final placement = SizedBox(
            width: 170,
            child: AdminDropdown<String>(
              value: _fPlacement,
              items: const [
                ('ALL', 'همه جایگاه‌ها'),
                ('FIXED_START', 'شروع ثابت'),
                ('REQUIRED', 'اجباری'),
                ('OPTIONAL', 'اختیاری'),
                ('FIXED_END', 'پایان ثابت'),
              ],
              onChanged: (v) => setState(() => _fPlacement = v ?? 'ALL'),
            ),
          );
          return AdminFilterBar(
            narrow: narrow,
            children: [
              placement,
              if (!narrow) const Spacer(),
              AdminButton(
                label: 'بازخوانی',
                icon: Icons.refresh_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: _load,
              ),
            ],
          );
        },
      ),
      child: AdminTableBox(
        minRowWidth: 1180,
        columns: const [
          AdminColumn('ویژگی', flex: 3),
          AdminColumn('کد', flex: 2),
          AdminColumn('جایگاه', flex: 2),
          AdminColumn('ترتیب پیش‌فرض', flex: 1,
              alignment: AlignmentDirectional.center),
          AdminColumn('قفل', flex: 1, alignment: AlignmentDirectional.center),
          AdminColumn('جابه‌جایی', flex: 1,
              alignment: AlignmentDirectional.center),
          AdminColumn('نقش مسئول', flex: 1,
              alignment: AlignmentDirectional.center),
          AdminColumn('تنظیمات داخلی', flex: 4),
        ],
        rows: [
          for (final f in _rows)
            AdminRowData(
              mobile: [
                AdminMobileField('ویژگی', f.title),
                AdminMobileField('کد',
                    AdminLtrText(f.code, style: adminCellStyle())),
                AdminMobileField('جایگاه', f.placementLabel),
                AdminMobileField('تنظیمات', workflowSettingsText(
                    f.settingsSchema, f.defaultSettings)),
              ],
              cells: [
                Text(f.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: adminCellStyle(bold: true)),
                AdminLtrText(f.code, style: adminCellStyle()),
                Text(f.placementLabel, style: adminCellStyle()),
                Text(CommerceFormat.qty(f.defaultPosition),
                    style: adminCellStyle()),
                SaTrueFalseDot(ok: f.isLocked),
                SaTrueFalseDot(ok: f.isMovable),
                SaTrueFalseDot(ok: f.canAssignRole),
                Text(
                    workflowSettingsText(f.settingsSchema, f.defaultSettings),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: adminCellStyle()),
              ],
            ),
        ],
      ),
    );
  }
}
