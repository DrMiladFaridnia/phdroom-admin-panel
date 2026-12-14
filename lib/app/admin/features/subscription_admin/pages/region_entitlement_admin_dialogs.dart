// lib/app/pages/customer/subscription_admin/region_entitlement_admin_dialogs.dart
// دیالوگ‌های صفحهٔ «دسترسی منطقه»: تخصیص سهمیهٔ منطقه به مرکز، تاریخ انقضای
// ماژول منطقه و جزئیات فقط‌خواندنی استخر. پوستهٔ مشترک: showAdminDialog.

import 'package:flutter/material.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/app/models/commerce/region_entitlement_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscription_admin_kit.dart';

// ============================================================
// تاریخ انقضای ماژول منطقه
// ============================================================

/// نتیجهٔ دیالوگ انقضا؛ `clear` یعنی تاریخ را بردار، `date` یعنی جایگزین کن.
class RegionExpiryResult {
  const RegionExpiryResult({this.date, this.clear = false});

  final DateTime? date;
  final bool clear;

  /// null یعنی هیچ تغییری داده نشد (انصراف).
  bool get changed => clear || date != null;
}

Future<RegionExpiryResult?> showRegionModuleExpiryDialog(
  BuildContext context, {
  required RegionModuleModel module,
}) {
  final draft = _ExpiryDraft(module.expireDate);
  return showAdminDialog<RegionExpiryResult>(
    context,
    title: 'تاریخ انقضای ماژول',
    subtitle: module.name,
    icon: Icons.event_outlined,
    width: 560,
    height: 420,
    body: _ExpiryForm(module: module, draft: draft),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      KitPrimaryButton(
        label: 'ثبت',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(
          RegionExpiryResult(clear: draft.clear, date: draft.date),
        ),
      ),
    ],
  );
}

/// حال مشترک بین فرم و دکمهٔ «ثبت» (دکمه بیرون از body است).
class _ExpiryDraft {
  _ExpiryDraft(this.date);

  DateTime? date;
  bool clear = false;
}

class _ExpiryForm extends StatefulWidget {
  const _ExpiryForm({required this.module, required this.draft});

  final RegionModuleModel module;
  final _ExpiryDraft draft;

  @override
  State<_ExpiryForm> createState() => _ExpiryFormState();
}

class _ExpiryFormState extends State<_ExpiryForm> {
  Future<void> _pick() async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: widget.draft.date,
        includeTime: false,
      ),
    );
    if (picked == null) return;
    setState(() {
      widget.draft
        ..date = DateTime(picked.year, picked.month, picked.day, 23, 59)
        ..clear = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ListView(
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.all(6),
      children: [
        KitNotice(
          title: 'موسسه سقف مراکز زیرمجموعه است',
          message: 'با گذشت تاریخ انقضا، این ماژول از دسترس مراکز موسسه هم '
              'خارج می‌شود.',
          icon: Icons.info_outline_rounded,
        ),
        const SizedBox(height: 14),
        KitFieldLabel('تاریخ انقضا'),
        InkWell(
          onTap: _pick,
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          child: Container(
            height: DialogKit.inputHeight,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(color: DialogKit.inputBorder),
            ),
            padding: const EdgeInsetsDirectional.only(start: 10),
            child: Row(
              children: [
                Icon(Icons.calendar_month_outlined,
                    size: 18, color: palette.info),
                const SizedBox(width: 8),
                Text(
                  widget.draft.clear
                      ? 'بدون انقضا'
                      : widget.draft.date == null
                          ? 'انتخاب تاریخ'
                          : CommerceFormat.date(widget.draft.date),
                  style: AdminText.ts(
                      AdminText.field, FontWeight.w600, AdminTokens.ink),
                ),
                const Spacer(),
                Text('تغییر',
                    style: AdminText.ts(
                        AdminText.field, FontWeight.w600, AdminTokens.blue)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            KitToggle(
              value: widget.draft.clear,
              onChanged: (v) => setState(() {
                widget.draft
                  ..clear = v
                  ..date = v ? null : widget.draft.date;
              }),
            ),
            const SizedBox(width: 10),
            Text('بدون تاریخ انقضا ثبت شود',
                style: AdminText.ts(
                    AdminText.field, FontWeight.w600, AdminTokens.ink)),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// تخصیص سهمیهٔ منطقه به مرکز
// ============================================================

Future<bool?> showRegionAllocationDialog(
  BuildContext context, {
  required RegionPoolModel pool,
  required List<CenterModel> centers,
}) {
  final formKey = GlobalKey<_AllocationFormState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'تخصیص سهمیه به مرکز',
    subtitle: pool.feature,
    icon: Icons.dashboard_customize_outlined,
    width: 620,
    height: 520,
    body: _AllocationForm(key: formKey, busy: busy, pool: pool, centers: centers),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت تخصیص',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _AllocationForm extends StatefulWidget {
  const _AllocationForm({
    super.key,
    required this.busy,
    required this.pool,
    required this.centers,
  });

  final ValueNotifier<bool> busy;
  final RegionPoolModel pool;
  final List<CenterModel> centers;

  @override
  State<_AllocationForm> createState() => _AllocationFormState();
}

class _AllocationFormState extends State<_AllocationForm> {
  final TextEditingController _qty = TextEditingController();
  late int? _centerId = widget.centers.isEmpty ? null : widget.centers.first.id;
  String _qtyError = '';

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  /// سقف تازهٔ همان مرکز؛ مقدار پیش‌فرض، سهمیهٔ فعلی‌اش است.
  String get _currentForCenter {
    final id = _centerId;
    if (id == null) return '';
    final rows = widget.pool.centers.where((c) => c.centerId == id).toList();
    return rows.isEmpty ? '۰' : CommerceFormat.qty(rows.first.quantity);
  }

  Future<void> submit() async {
    final centerId = _centerId;
    if (centerId == null) {
      setState(() => _qtyError = 'ابتدا یک مرکز انتخاب کنید.');
      return;
    }
    final raw = _qty.text.trim().toEnglishDigit();
    final value = num.tryParse(raw.isEmpty ? '0' : raw);
    if (value == null || value < 0) {
      setState(() => _qtyError = 'مقدار سهمیه باید عدد نامنفی باشد.');
      return;
    }
    setState(() => _qtyError = '');
    widget.busy.value = true;
    try {
      await SubscriptionAdminService().allocateRegionQuota(
        widget.pool.regionId,
        centerId: centerId,
        feature: widget.pool.feature,
        quantity: value,
      );
      if (!mounted) return;
      CommerceErrorHandler.showSuccess(context, 'تخصیص سهمیه ثبت شد.');
      Navigator.of(context, rootNavigator: true).pop(true);
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      CommerceErrorHandler.show(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final free = widget.pool.unallocated;
    return ListView(
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.all(6),
      children: [
        KitNotice(
          title: widget.pool.unlimited
              ? 'خرید موسسهٔ این قابلیت نامحدود است'
              : 'مجموع سهمیهٔ مراکز از خرید موسسه بیشتر نمی‌شود',
          message: widget.pool.unlimited
              ? 'سقفی که اینجا می‌گذارید فقط برای کنترل داخلی مراکز است.'
              : 'هنوز ${CommerceFormat.qty(free)} واحد تخصیص‌نیافته باقی مانده '
                  'است.',
          icon: Icons.info_outline_rounded,
        ),
        const SizedBox(height: 14),
        KitFieldLabel('مرکز'),
        SizedBox(
          height: DialogKit.inputHeight,
          child: AdminDropdown<int>(
            value: _centerId,
            width: double.maxFinite,
            items: [
              for (final c in widget.centers)
                (c.id, c.name.isEmpty ? 'مرکز ${c.id}' : c.name)
            ],
            onChanged: (v) => setState(() => _centerId = v),
          ),
        ),
        if (widget.centers.isEmpty) ...[
          const SizedBox(height: 8),
          Text('این موسسه مرکزی ندارد.',
              style: AdminText.ts(
                  AdminText.field, FontWeight.w600, AdminTokens.red)),
        ],
        const SizedBox(height: 14),
        KitTextField(
          controller: _qty,
          label: 'سقف تازهٔ مرکز',
          hint: _currentForCenter,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          required: true,
          ltr: true,
          errorText: _qtyError.isEmpty ? null : _qtyError,
          suffixText: 'واحد',
        ),
        const SizedBox(height: 10),
        Text('صفر یعنی مرکز از این سهمیه بی‌سهم شود.',
            style: AdminText.ts(
                AdminText.caption, FontWeight.w500, AdminTokens.muted)),
      ],
    );
  }
}

// ============================================================
// جزئیات استخر یک قابلیت
// ============================================================

Future<void> showRegionPoolDetailsDialog(
  BuildContext context, {
  required RegionPoolModel pool,
  required List<CenterModel> centers,
  required Future<void> Function() onChanged,
}) {
  return showAdminDialog<void>(
    context,
    title: 'استخر سهمیهٔ موسسه',
    subtitle: pool.feature,
    icon: Icons.water_drop_outlined,
    width: 820,
    height: 620,
    body: _PoolDetailsBody(pool: pool, centers: centers),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      KitPrimaryButton(
        label: 'تخصیص تازه',
        onPressed: () async {
          final ok = await showRegionAllocationDialog(
            context,
            pool: pool,
            centers: centers,
          );
          if (ok == true) await onChanged();
        },
      ),
    ],
  );
}

class _PoolDetailsBody extends StatelessWidget {
  const _PoolDetailsBody({required this.pool, required this.centers});

  final RegionPoolModel pool;
  final List<CenterModel> centers;

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.all(6),
      children: [
        AdminKpiRow(
          compact: true,
          cards: [
            AdminKpiData(
              label: 'خرید موسسه',
              value: pool.unlimited
                  ? 'نامحدود'
                  : CommerceFormat.qty(pool.purchased),
              icon: Icons.shopping_bag_outlined,
            ),
            AdminKpiData(
              label: 'تخصیص‌یافته',
              value: CommerceFormat.qty(pool.allocated),
              icon: Icons.call_made_outlined,
              tone: KpiTone.purple,
            ),
            AdminKpiData(
              label: 'تخصیص‌نیافته',
              value: pool.unlimited
                  ? '∞'
                  : CommerceFormat.qty(pool.unallocated),
              icon: Icons.hourglass_empty_rounded,
              tone: KpiTone.green,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (pool.centers.isEmpty)
          const KitNotice(
            title: 'هیچ مرکزی از این قابلیت سهمیه ندارد',
            message: 'تا وقتی سهم موسسه به مراکز تخصیص نیابد، مصرف از این '
                'قابلیت برای مراکز ممکن نیست.',
            icon: Icons.error_outline_rounded,
          )
        else
          for (final row in pool.centers) _allocationRow(context, row),
      ],
    );
  }

  Widget _allocationRow(BuildContext context, RegionAllocationModel row) {
    final palette = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: AdminTokens.box(),
      child: Row(
        children: [
          Icon(Icons.apartment_outlined, size: 18, color: palette.info),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              row.center.isEmpty ? 'مرکز ${row.centerId}' : row.center,
              style: adminCellStyle(bold: true),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          _cell('سقف', CommerceFormat.qty(row.quantity)),
          _cell('مصرف', CommerceFormat.qty(row.used)),
          _cell('رزرو', CommerceFormat.qty(row.reserved)),
          _cell('مانده', CommerceFormat.qty(row.remaining)),
          SaBadge(
            label: row.isActive ? 'فعال' : 'بی‌سهم',
            color: row.isActive ? AdminTokens.green : AdminTokens.muted,
            bg: row.isActive ? AdminTokens.greenPale : AdminTokens.bluePale,
          ),
        ],
      ),
    );
  }

  Widget _cell(String label, String value) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(label,
                style: AdminText.ts(
                    AdminText.caption, FontWeight.w500, AdminTokens.muted)),
            const SizedBox(height: 2),
            Text(value, style: adminCellStyle(bold: true)),
          ],
        ),
      );
}
