// دیالوگ شروع چیدن خودکار — شعبه، بازه تاریخ، منابع تقاضا.

import 'package:access_actions/access_actions.dart';
import 'package:centers/centers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:resources/resources.dart';
import 'package:scheduling/scheduling.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/planning_run_result_dialog.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/studio_models.dart';

String _dioText(Object error, String fallback) {
  if (error is DioException) {
    final msg = error.friendlyMessage.trim();
    if (msg.isNotEmpty) return msg;
  }
  final text = error.toString().trim();
  return text.isEmpty ? fallback : text;
}

/// باز کردن دیالوگ پارامترهای چیدن خودکار؛ در صورت موفقیت نتیجهٔ پیش‌نویس را نشان می‌دهد.
Future<bool> showAutoPlanStartDialog({
  required BuildContext context,
  required WidgetRef ref,
  required List<BranchData> branches,
  List<ClientSummary> clients = const [],
  List<ProviderSummary> providers = const [],
  List<ServiceData> services = const [],
  List<ResourceData> rooms = const [],
  int? branchId,
  DateTime? weekAnchor,
}) async {
  if (!ref.readCanAction(SchedulingActions.planRun)) {
    ToastService().showError(context, 'مجوز اجرای برنامه‌ریزی خودکار را ندارید');
    return false;
  }

  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_AutoPlanStartBodyState>();

  try {
    final run = await showAdminDialog<PlanningRunData>(
      context,
      title: 'شروع برنامه‌ریزی',
      subtitle: 'چیدن خودکار بر اساس تقاضاهای باز',
      icon: Icons.auto_awesome_rounded,
      width: 560,
      height: 560,
      body: _AutoPlanStartBody(
        key: formKey,
        ref: ref,
        busy: busy,
        branches: branches,
        initialBranchId: branchId,
        weekAnchor: weekAnchor ?? DateTime.now(),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'چیدن خودکار',
          icon: Icons.playlist_add_check_rounded,
          onPressed: () => formKey.currentState?.submit(),
        ),
      ],
    );
    if (run == null || !context.mounted) return false;
    return await showPlanningRunResultDialog(
      context: context,
      ref: ref,
      run: run,
      clients: clients,
      providers: providers,
      services: services,
      rooms: rooms,
    );
  } finally {
    busy.dispose();
  }
}

class _AutoPlanStartBody extends StatefulWidget {
  const _AutoPlanStartBody({
    super.key,
    required this.ref,
    required this.busy,
    required this.branches,
    required this.initialBranchId,
    required this.weekAnchor,
  });

  final WidgetRef ref;
  final ValueNotifier<bool> busy;
  final List<BranchData> branches;
  final int? initialBranchId;
  final DateTime weekAnchor;

  @override
  State<_AutoPlanStartBody> createState() => _AutoPlanStartBodyState();
}

class _AutoPlanStartBodyState extends State<_AutoPlanStartBody> {
  late int? _branchId;
  late DateTime _dateFrom;
  late DateTime _dateTo;
  final Set<String> _sources = {
    PlanningDemandSources.waitlist,
    PlanningDemandSources.carePlan,
    PlanningDemandSources.planningRequest,
  };
  String? _error;

  static const _sourceLabels = <String, String>{
    PlanningDemandSources.waitlist: 'لیست انتظار',
    PlanningDemandSources.carePlan: 'طرح درمان',
    PlanningDemandSources.planningRequest: 'درخواست‌های برنامه‌ریزی',
  };

  @override
  void initState() {
    super.initState();
    _branchId = widget.initialBranchId;
    final weekStart = studioWeekStart(widget.weekAnchor);
    _dateFrom = weekStart;
    _dateTo = weekStart.add(const Duration(days: 6));
  }

  CenterProvider get _scope =>
      p.Provider.of<CenterProvider>(context, listen: false);

  Future<void> submit() async {
    if (widget.busy.value) return;
    if (_sources.isEmpty) {
      setState(() => _error = 'دست‌کم یک منبع تقاضا را انتخاب کنید');
      return;
    }
    if (_dateFrom.isAfter(_dateTo)) {
      setState(() => _error = 'بازه تاریخ نامعتبر است');
      return;
    }
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final scope = _scope;
      final run = await widget.ref.read(schedulingRepositoryProvider).createPlanningRun(
            {
              if (_branchId != null && _branchId! > 0) 'branch_id': _branchId,
              'date_from': studioIsoDate(_dateFrom),
              'date_to': studioIsoDate(_dateTo),
              'sources': _sources.toList(),
            },
            centerId: scope.centerId,
            regionId: scope.regionId,
          );
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(run);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = _dioText(e, 'چیدن خودکار ناموفق بود'));
    } finally {
      widget.busy.value = false;
    }
  }

  Future<void> _pick(bool from) async {
    final initial = from ? _dateFrom : _dateTo;
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: initial,
        includeTime: false,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (from) {
        _dateFrom = studioDateOnly(picked);
        if (_dateFrom.isAfter(_dateTo)) _dateTo = _dateFrom;
      } else {
        _dateTo = studioDateOnly(picked);
        if (_dateTo.isBefore(_dateFrom)) _dateFrom = _dateTo;
      }
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final branchItems = <(int, String)>[
      (studioAllBranches, 'همه شعب / آنلاین'),
      for (final b in widget.branches)
        if (b.isActive) (b.id, b.name.trim().isEmpty ? 'شعبه' : b.name.trim()),
    ];
    final branchValue = _branchId ?? studioAllBranches;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        children: [
          KitSectionCard(
            icon: Icons.tune_rounded,
            title: 'پارامترهای چیدن',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const KitFieldLabel('شعبه'),
                  AdminDropdown<int>(
                    value: branchItems.any((e) => e.$1 == branchValue)
                        ? branchValue
                        : studioAllBranches,
                    items: branchItems,
                    onChanged: (v) => setState(() {
                      _branchId =
                          v == null || v == studioAllBranches ? null : v;
                    }),
                  ),
                  const SizedBox(height: 12),
                  const KitFieldLabel('از تاریخ', required: true),
                  _DateTapField(
                    text: DateHelper.toPersianDateShort(_dateFrom),
                    onTap: () => _pick(true),
                  ),
                  const SizedBox(height: 12),
                  const KitFieldLabel('تا تاریخ', required: true),
                  _DateTapField(
                    text: DateHelper.toPersianDateShort(_dateTo),
                    onTap: () => _pick(false),
                  ),
                  const SizedBox(height: 14),
                  const KitFieldLabel('منابع تقاضا', required: true),
                  const SizedBox(height: 4),
                  for (final entry in _sourceLabels.entries)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        entry.value,
                        style: AdminText.ts(13.5, FontWeight.w600, AdminTokens.ink),
                      ),
                      value: _sources.contains(entry.key),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          _sources.add(entry.key);
                        } else {
                          _sources.remove(entry.key);
                        }
                        _error = null;
                      }),
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: AdminText.ts(
                        AdminText.caption,
                        FontWeight.w600,
                        AdminTokens.red,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateTapField extends StatelessWidget {
  const _DateTapField({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DialogKit.inputFill,
      borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        child: Container(
          height: DialogKit.inputHeight,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
            border: Border.all(color: DialogKit.inputBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: DialogKit.labelDark,
                  ),
                ),
              ),
              const Icon(Icons.calendar_month_outlined, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
