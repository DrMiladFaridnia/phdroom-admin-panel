// lib/app/pages/customer/wheel/wheels_admin_dialogs.dart
// DIALOGS (SHARED SHELL: KitModal): Wheel Create / Wheel Edit.
// فرم بخش‌های گردونه در wheel_segment_add_view.dart است.
// حذف فیزیکی بخش نداریم — deactivate می‌شود (§21).

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/campaigns_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wheels_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/campaign_appearance_form.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/campaign_budget_card.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart'
    hide CommerceErrorHandler;
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

/// ساخت گردونهٔ جدید (گام ۱ مشخصات، گام ۲ ویترین و ظاهر).
Future<int?> showWheelCreateDialog(BuildContext context) {
  final formKey = GlobalKey<_WheelFormState>();
  final busy = ValueNotifier<bool>(false);
  final lastStep = ValueNotifier<int>(0);
  return showAdminDialog<int>(
    context,
    title: 'ساخت گردونهٔ جدید',
    icon: Icons.control_camera_rounded,
    width: 700,
    height: 700,
    body: _WheelForm(key: formKey, busy: busy, lastStep: lastStep),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      ValueListenableBuilder<int>(
        valueListenable: lastStep,
        builder: (context, step, _) => AdminPrimaryButton(
          busy: busy,
          label: step >= _WheelForm.stepCount - 1 ? 'ایجاد' : 'گام بعد',
          onPressed: () => formKey.currentState?.advance(),
        ),
      ),
    ],
  );
}

/// ویرایش گردونه — مشخصات + ویترین/ظاهر + بنر.
Future<int?> showWheelEditDialog(BuildContext context, WheelModel wheel) {
  final formKey = GlobalKey<_WheelFormState>();
  final busy = ValueNotifier<bool>(false);
  final lastStep = ValueNotifier<int>(0);
  return showAdminDialog<int>(
    context,
    title: 'ویرایش گردونه',
    subtitle: wheel.title,
    icon: Icons.control_camera_rounded,
    width: 700,
    height: 700,
    body: _WheelForm(
      key: formKey,
      busy: busy,
      lastStep: lastStep,
      existing: wheel,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      ValueListenableBuilder<int>(
        valueListenable: lastStep,
        builder: (context, step, _) => AdminPrimaryButton(
          busy: busy,
          label: step >= _WheelForm.stepCount - 1 ? 'ذخیره' : 'گام بعد',
          onPressed: () => formKey.currentState?.advance(),
        ),
      ),
    ],
  );
}

class _WheelForm extends StatefulWidget {
  const _WheelForm({
    super.key,
    required this.busy,
    required this.lastStep,
    this.existing,
  });

  static const int stepCount = 2;
  static const List<String> stepLabels = ['مشخصات', 'ویترین و ظاهر'];

  final ValueNotifier<bool> busy;

  /// گام جاری را به دکمهٔ پاورقی دیالوگ اعلام می‌کند («گام بعد»/«ایجاد»).
  final ValueNotifier<int> lastStep;
  final WheelModel? existing;

  @override
  State<_WheelForm> createState() => _WheelFormState();
}

class _WheelFormState extends State<_WheelForm> {
  final _service = WheelsAdminService();
  final _appearanceKey = GlobalKey<CampaignAppearanceEditorState>();
  final _showcaseKey = GlobalKey<CampaignShowcaseEditorState>();

  /// انتخاب بنر — گامِ فرم عوض شود ویجت فیلد دور ریخته می‌شود، پس اینجا می‌ماند.
  BannerPick? _banner;

  int _step = 0;
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _spins = TextEditingController(text: '1');
  final _daySpins = TextEditingController(text: '1');
  DateTime? _start;
  DateTime? _end;
  String _err = '';

  List<CampaignModel> _campaigns = const [];
  int? _campaignId;

  /// دامنهٔ تأمین مالی جوایز ریالی + موجودی قابل استفاده‌اش (پیش از ذخیره).
  FundingOwnerPick? _owner;
  int? _ownerAvailable;

  CampaignDisplayConfig _display = const CampaignDisplayConfig();
  bool _showInList = true;
  bool _isFeatured = false;
  int _showcaseOrder = 0;

  @override
  void initState() {
    super.initState();
    _loadCampaigns();
    final e = widget.existing;
    if (e != null) {
      _title.text = e.title;
      _desc.text = e.description;
      _spins.text = '${e.maxSpinPerCustomer}';
      _daySpins.text = '${e.maxSpinPerDay}';
      _start = e.startsAt;
      _end = e.endsAt;
      _campaignId = e.campaign;
      _owner = e.center != null
          ? FundingOwnerPick('center', e.center!, e.budget.ownerName)
          : (e.region != null
                ? FundingOwnerPick('region', e.region!, e.budget.ownerName)
                : null);
      _display = e.display;
      _showInList = e.showInList;
      _isFeatured = e.isFeatured;
      _showcaseOrder = e.showcaseOrder;
    }
    widget.lastStep.value = _step;
  }

  Future<void> _loadCampaigns() async {
    try {
      final all = await CampaignsAdminService().listCampaigns();
      if (!mounted) return;
      setState(() => _campaigns = all);
    } catch (_) {
      // انتخاب کمپین اختیاری است — خطا فقط همان بخش را بی‌اثر می‌کند
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _spins.dispose();
    _daySpins.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------
  // گام‌به‌گام
  // ------------------------------------------------------------
  void _goto(int step) {
    setState(() {
      _step = step.clamp(0, _WheelForm.stepCount - 1);
      _err = '';
    });
    widget.lastStep.value = _step;
  }

  String? _validateStep(int step) {
    if (step == 0) {
      if (_title.text.trim().isEmpty || _start == null || _end == null) {
        return 'عنوان و بازهٔ زمانی الزامی است';
      }
      return null;
    }
    return _showcaseKey.currentState?.validate() ??
        _appearanceKey.currentState?.validate();
  }

  Future<void> advance() async {
    if (widget.busy.value) return;
    final err = _validateStep(_step);
    if (err != null) {
      setState(() => _err = err);
      return;
    }
    if (_step < _WheelForm.stepCount - 1) {
      _goto(_step + 1);
      return;
    }
    await submit();
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    widget.busy.value = true;
    setState(() => _err = '');
    final e = widget.existing;
    final payload = <String, dynamic>{
      'title': _title.text.trim(),
      'description': _desc.text.trim(),
      if (_campaignId != null) 'campaign': _campaignId,
      'center': _owner?.kind == 'center' ? _owner!.id : null,
      'region': _owner?.kind == 'region' ? _owner!.id : null,
      'max_spin_per_customer': int.tryParse(_spins.text) ?? 1,
      'max_spin_per_day': int.tryParse(_daySpins.text) ?? 1,
      'starts_at': _start!.toUtc().toIso8601String(),
      'ends_at': _end!.toUtc().toIso8601String(),
      'is_active': e?.isActive ?? true,
      'display_config': _display.toConfig(),
      'show_in_list': _showInList,
      'is_featured': _isFeatured,
      'showcase_order': _showcaseOrder,
    };
    try {
      final saved = e == null
          ? await _service.create(payload)
          : await _service.update(e.id, payload);
      final pick = _banner;
      if (pick != null) {
        await _service.uploadBanner(
          saved.id,
          bytes: pick.bytes,
          filename: pick.filename,
        );
      }
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(saved.id);
    } on CommerceApiException catch (err) {
      if (!mounted) return;
      widget.busy.value = false;
      final kind = CommerceErrorHandler.kindOf(err.code);
      var msg = CommerceErrorHandler.messageFor(err);
      final gap = CommerceErrorHandler.holdGapOf(err);
      if (gap.isNotEmpty) msg = '$msg · $gap';
      if (kind == CommerceErrorKind.budgetBlock ||
          kind == CommerceErrorKind.walletInsufficient) {
        _goto(0);
      }
      setState(() => _err = msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminWizardSteps(
          labels: _WheelForm.stepLabels,
          current: _step,
          onTap: (i) {
            if (i < _step) _goto(i);
          },
        ),
        Expanded(
          child: SingleChildScrollView(
            child: _step == 0 ? _stepSpecs(context) : _stepShowcase(),
          ),
        ),
        if (_err.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _err,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.required,
              ),
            ),
          ),
      ],
    );
  }

  // ------------------------------------------------------------
  // گام ۱ — مشخصات
  // ------------------------------------------------------------
  Widget _stepSpecs(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitTextField(
          controller: _title,
          label: 'عنوان',
          icon: Icons.text_fields_rounded,
          required: true,
        ),
        const SizedBox(height: 10),
        KitTextField(
          controller: _desc,
          label: 'توضیح (اختیاری)',
          icon: Icons.notes_rounded,
        ),
        const SizedBox(height: 10),
        _campaignPicker(context),
        const SizedBox(height: 10),
        MFormRow(
          children: [
            KitTextField(
              controller: _spins,
              label: 'چرخش/کاربر',
              icon: Icons.sync_alt,
              keyboardType: TextInputType.number,
            ),
            KitTextField(
              controller: _daySpins,
              label: 'چرخش/روز',
              icon: Icons.calendar_today_outlined,
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        const SizedBox(height: 10),
        MFormRow(
          children: [
            _dateTile(
              context,
              'شروع',
              Icons.calendar_month_outlined,
              _start,
              (d) => setState(() => _start = d),
            ),
            _dateTile(
              context,
              'پایان',
              Icons.event_outlined,
              _end,
              (d) => setState(() => _end = d),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FundingOwnerField(
          initial: _owner,
          onChanged: (pick, available) => setState(() {
            _owner = pick;
            _ownerAvailable = available;
          }),
        ),
        const SizedBox(height: 10),
        CampaignBudgetCard(
          budget: widget.existing?.budget ?? BudgetBlockModel.empty,
          title: 'بلوک بودجهٔ جوایز ریالی',
          ownerLabelOverride: _owner?.label,
          availableOverride: _ownerAvailable,
        ),
      ],
    );
  }

  // ------------------------------------------------------------
  // گام ۲ — ویترین، ظاهر و بنر
  // ------------------------------------------------------------
  Widget _stepShowcase() {
    final e = widget.existing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CampaignShowcaseEditor(
          key: _showcaseKey,
          showInList: _showInList,
          isFeatured: _isFeatured,
          showcaseOrder: _showcaseOrder,
          rules: e?.rules ?? const [],
          rulesTitle: 'قوانین واقعی این گردونه (از پیکربندی ساخته می‌شود)',
          onChanged:
              ({
                required bool showInList,
                required bool isFeatured,
                required int showcaseOrder,
              }) {
                _showInList = showInList;
                _isFeatured = isFeatured;
                _showcaseOrder = showcaseOrder;
              },
        ),
        const SizedBox(height: 16),
        CampaignAppearanceEditor(
          key: _appearanceKey,
          initial: _display,
          // گردونهٔ وابسته: فیلد خالی یعنی «از کمپین ارث ببر»
          inheritsFromCampaign: _campaignId != null,
          onChanged: (v) => _display = v,
        ),
        const SizedBox(height: 16),
        BannerPickerField(
          currentUrl: e?.bannerImage,
          initialPick: _banner,
          onPicked: (p) => _banner = p,
        ),
      ],
    );
  }

  /// آیتم‌های دراپ‌داون؛ کمپین والدِ ذخیره‌شده همیشه آیتم خودش را دارد،
  /// وگرنه DropdownButton روی مقدار یافت‌نشدنی assert می‌کند.
  List<DropdownMenuItem<int>> _campaignItems() {
    final items = [
      for (final c in _campaigns)
        DropdownMenuItem(
          value: c.id,
          child: Text(
            '${c.title} (${c.code})',
            style: const TextStyle(fontFamily: DialogKit.font),
          ),
        ),
    ];
    final id = _campaignId;
    if (id != null && !items.any((i) => i.value == id)) {
      items.insert(
        0,
        DropdownMenuItem(
          value: id,
          child: Text(
            'کمپین والد #${NumberHelper.toPersian(id)} (خارج از فهرست فعال)',
            style: const TextStyle(fontFamily: DialogKit.font),
          ),
        ),
      );
    }
    return items;
  }

  /// انتخاب کمپین والد — شانس‌های موتور پاداش فقط روی گردونه‌های همین کمپین
  /// اعمال می‌شود.
  Widget _campaignPicker(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const KitFieldLabel('کمپین والد (اختیاری — برای شانس خرید)'),
        Container(
          height: DialogKit.inputHeight,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
            border: Border.all(color: DialogKit.inputBorder),
          ),
          padding: const EdgeInsetsDirectional.only(start: 6),
          child: Row(
            children: [
              _iconBox(context, Icons.campaign_outlined),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: _campaignId,
                    hint: const Text(
                      'بدون کمپین',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 13.5,
                        color: DialogKit.muted,
                      ),
                    ),
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    items: _campaignItems(),
                    onChanged: (v) => setState(() => _campaignId = v),
                  ),
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: palette.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
            ],
          ),
        ),
      ],
    );
  }
}

/// مربع آیکن رنگ‌خوردهٔ یکسان با KitTextField (پیشوند اینپوت‌ها).
Widget _iconBox(BuildContext context, IconData icon) {
  final palette = context.palette;
  return Container(
    width: 40,
    height: 40,
    margin: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: palette.primary500.withValues(alpha: 0.09),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Icon(icon, size: 20, color: palette.primary500),
  );
}

Widget _dateTile(
  BuildContext context,
  String label,
  IconData icon,
  DateTime? d,
  ValueChanged<DateTime> onPick,
) {
  final palette = context.palette;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      KitFieldLabel(label),
      InkWell(
        onTap: () async {
          final picked = await showDialog<DateTime>(
            context: context,
            builder: (_) =>
                JalaliDateTimePickerDialog(initial: d, includeTime: false),
          );
          if (picked != null) onPick(picked);
        },
        child: Container(
          height: DialogKit.inputHeight,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
            border: Border.all(color: DialogKit.inputBorder),
          ),
          padding: const EdgeInsetsDirectional.only(start: 6),
          child: Row(
            children: [
              _iconBox(context, icon),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  d == null ? 'انتخاب تاریخ' : CommerceFormat.date(d),
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 14,
                  ),
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: palette.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
            ],
          ),
        ),
      ),
    ],
  );
}
