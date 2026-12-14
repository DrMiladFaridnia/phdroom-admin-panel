// دیالوگ‌های میز پذیرش — رزرو حضوری، درخواست پذیرش، دریافت پرداخت.
// بدون شناسهٔ خام؛ انتخاب با AdminOptionPicker و زمان با JalaliDateTimePicker.

import 'package:center_desk/center_desk.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:form_builder/form_builder.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_catalog/service_catalog.dart';
import 'package:waitlist/waitlist.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/app/admin/features/accounting/pages/accounting_print_templates.dart';

Future<bool?> showWalkInBookingDialog(
  BuildContext context, {
  required List<ClientSummary> clients,
  required List<ProviderSummary> providers,
  required List<ServiceData> services,
  ClientSummary? prefillClient,
}) {
  final formKey = GlobalKey<_WalkInBookingBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: DeskStrings.walkInBooking,
    subtitle: 'خدمت، متخصص، مراجع و زمان شروع را انتخاب کنید',
    icon: Icons.event_available_outlined,
    width: 620,
    height: 600,
    body: _WalkInBookingBody(
      key: formKey,
      busy: busy,
      clients: clients,
      providers: providers,
      services: services,
      prefillClient: prefillClient,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت رزرو',
        icon: Icons.check_rounded,
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

Future<bool?> showIntakeRequestDialog(
  BuildContext context, {
  required List<ClientSummary> clients,
  required List<FormResponseData> responses,
  ClientSummary? prefillClient,
}) {
  final formKey = GlobalKey<_IntakeRequestBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: DeskStrings.createIntake,
    subtitle: 'مراجع و پاسخ فرم پذیرش را انتخاب کنید',
    icon: Icons.assignment_outlined,
    width: 620,
    height: 600,
    body: _IntakeRequestBody(
      key: formKey,
      busy: busy,
      clients: clients,
      responses: responses,
      prefillClient: prefillClient,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت درخواست',
        icon: Icons.check_rounded,
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

Future<bool?> showCollectPaymentDialog(
  BuildContext context, {
  required List<ClientSummary> clients,
}) {
  final formKey = GlobalKey<_CollectPaymentBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: DeskStrings.collectPayment,
    subtitle: 'سفارش جدید بسازید یا پرداخت سفارش موجود را ثبت کنید',
    icon: Icons.payments_outlined,
    width: 620,
    height: 600,
    body: _CollectPaymentBody(key: formKey, busy: busy, clients: clients),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت پرداخت',
        icon: Icons.check_rounded,
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

/// Compact 2-second settle: POS / wallet / active package + optional receipt.
Future<bool?> showQuickSettleDialog(
  BuildContext context, {
  required ClientSummary client,
  int? bookingId,
  String? defaultAmount,
  String clientDisplayName = '',
}) {
  final formKey = GlobalKey<_QuickSettleBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: DeskStrings.settle,
    subtitle: clientDisplayName.isEmpty
        ? 'POS · کیف پول · بسته جلسات'
        : 'تسویه «$clientDisplayName»',
    icon: Icons.bolt_outlined,
    width: 620,
    height: 600,
    body: _QuickSettleBody(
      key: formKey,
      busy: busy,
      client: client,
      bookingId: bookingId,
      defaultAmount: defaultAmount,
      clientDisplayName: clientDisplayName,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      KitSecondaryButton(
        label: DeskStrings.printReceipt,
        icon: Icons.print_outlined,
        width: 140,
        onPressed: () => formKey.currentState?.submit(printAfter: true),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت تسویه',
        icon: Icons.check_rounded,
        onPressed: () => formKey.currentState?.submit(printAfter: false),
      ),
    ],
  );
}

Future<bool?> showOneClickIntakeDialog(
  BuildContext context, {
  required List<ClientSummary> clients,
  required List<ProviderSummary> providers,
  required List<ServiceData> services,
}) {
  final formKey = GlobalKey<_OneClickIntakeBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: DeskStrings.oneClickIntake,
    subtitle: 'مراجع، مشاور، خدمت و زمان را در یک مرحله ثبت کنید',
    icon: Icons.person_add_alt_1_outlined,
    width: 620,
    height: 600,
    body: _OneClickIntakeBody(
      key: formKey,
      busy: busy,
      clients: clients,
      providers: providers,
      services: services,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت پذیرش',
        icon: Icons.check_rounded,
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

Future<bool?> showWaitlistReplacementDialog(
  BuildContext context, {
  required List<WaitlistEntryData> entries,
  required List<ClientSummary> clients,
  required List<ProviderSummary> providers,
  required List<ServiceData> services,
}) {
  return showAdminDialog<bool>(
    context,
    title: DeskStrings.waitlistCandidatesTitle,
    subtitle: 'نامزدهای پیشنهادشده پس از لغو نوبت',
    icon: Icons.queue_outlined,
    width: 620,
    height: 600,
    body: _WaitlistReplacementBody(
      entries: entries,
      clients: clients,
      providers: providers,
      services: services,
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
    ],
  );
}

class _WalkInBookingBody extends ConsumerStatefulWidget {
  const _WalkInBookingBody({
    super.key,
    required this.busy,
    required this.clients,
    required this.providers,
    required this.services,
    this.prefillClient,
  });

  final ValueNotifier<bool> busy;
  final List<ClientSummary> clients;
  final List<ProviderSummary> providers;
  final List<ServiceData> services;
  final ClientSummary? prefillClient;

  @override
  ConsumerState<_WalkInBookingBody> createState() => _WalkInBookingBodyState();
}

class _WalkInBookingBodyState extends ConsumerState<_WalkInBookingBody> {
  List<TaxonomyOption> _service = const [];
  List<TaxonomyOption> _provider = const [];
  List<TaxonomyOption> _client = const [];
  DateTime? _startAt;
  String? _error;

  @override
  void initState() {
    super.initState();
    final c = widget.prefillClient;
    if (c != null) {
      _client = [
        TaxonomyOption(
          value: c.clientId,
          label: c.fullName.isEmpty ? 'مراجع' : c.fullName,
        ),
      ];
    }
  }

  List<TaxonomyOption> get _serviceOpts => [
        for (final s in widget.services)
          if (s.isActive)
            TaxonomyOption(
              value: s.id,
              label: s.name.isEmpty ? 'خدمت' : s.name,
            ),
      ];

  List<TaxonomyOption> get _providerOpts => [
        for (final p in widget.providers)
          TaxonomyOption(
            value: p.id,
            label: p.fullName.isEmpty ? 'متخصص' : p.fullName,
          ),
      ];

  List<TaxonomyOption> get _clientOpts => [
        for (final c in widget.clients)
          if (c.status != 'archived')
            TaxonomyOption(
              value: c.clientId,
              label: c.fullName.isEmpty ? 'مراجع' : c.fullName,
            ),
      ];

  Future<void> _pickStart() async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: _startAt ?? DateTime.now(),
        includeTime: true,
      ),
    );
    if (picked != null) setState(() => _startAt = picked);
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final serviceId = _service.isEmpty
        ? null
        : int.tryParse('${_service.first.value}');
    final providerId = _provider.isEmpty
        ? null
        : int.tryParse('${_provider.first.value}');
    final clientId =
        _client.isEmpty ? null : int.tryParse('${_client.first.value}');
    if (serviceId == null ||
        providerId == null ||
        clientId == null ||
        _startAt == null) {
      setState(() => _error = 'همهٔ فیلدها لازم است');
      return;
    }
    ServiceData? selectedService;
    for (final s in widget.services) {
      if (s.id == serviceId) {
        selectedService = s;
        break;
      }
    }
    if (selectedService != null &&
        selectedService.needsResourceCompletion &&
        selectedService.deliveryModes.contains('in_person')) {
      setState(
        () => _error =
            selectedService!.resourceCompletionStatus ??
                'نیازمند تکمیل منابع — ابتدا گروه‌های منابع خدمت را تکمیل کنید',
      );
      return;
    }
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final result =
          await ref.read(receptionRepositoryProvider).createWalkInBooking(
                centerId: center.centerId,
                regionId: center.regionId,
                holdBody: {
                  'service_id': serviceId,
                  'provider_id': providerId,
                  'client_id': clientId,
                  'start_at': _startAt!.toUtc().toIso8601String(),
                  'mode': 'in_person',
                },
                idempotencyKey:
                    'desk-walkin-$clientId-${_startAt!.millisecondsSinceEpoch}',
              );
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        'رزرو «${result.code}» با وضعیت ${_faStatus(result.status)} ثبت شد',
      );
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      setState(
        () => _error = msg.isNotEmpty ? msg : 'ثبت رزرو حضوری ناموفق بود',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
                AdminOptionPicker(
                  label: 'خدمت',
                  hint: 'جستجو و انتخاب خدمت',
                  searchHint: 'نام خدمت…',
                  multiple: false,
                  required: true,
                  icon: Icons.medical_services_outlined,
                  staticOptions: _serviceOpts,
                  selected: _service,
                  onChanged: (v) => setState(() => _service = v),
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'متخصص',
                  hint: 'جستجو و انتخاب متخصص',
                  searchHint: 'نام متخصص…',
                  multiple: false,
                  required: true,
                  icon: Icons.person_outline,
                  staticOptions: _providerOpts,
                  selected: _provider,
                  onChanged: (v) => setState(() => _provider = v),
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'مراجع',
                  hint: 'جستجو و انتخاب مراجع',
                  searchHint: 'نام مراجع…',
                  multiple: false,
                  required: true,
                  icon: Icons.person_search_outlined,
                  staticOptions: _clientOpts,
                  selected: _client,
                  onChanged: (v) => setState(() => _client = v),
                ),
                const SizedBox(height: 14),
                const KitFieldLabel('زمان شروع', required: true),
                InkWell(
                  onTap: _pickStart,
                  borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
                  child: Container(
                    height: DialogKit.inputHeight,
                    decoration: BoxDecoration(
                      color: context.cardBackground,
                      borderRadius:
                          BorderRadius.circular(DialogKit.fieldRadius),
                      border: Border.all(color: context.outlineVariant),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_month_outlined,
                          size: 20,
                          color: context.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _startAt == null
                                ? 'انتخاب تاریخ و ساعت شمسی'
                                : CommerceFormat.dateTime(_startAt),
                            style: AdminText.ts(
                              AdminText.field,
                              FontWeight.w600,
                              context.onSurface,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: context.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: AdminText.ts(
                      AdminText.sectionHelp,
                      FontWeight.w600,
                      context.error,
                    ),
                  ),
                ],
              ],
      ),
    );
  }
}

class _IntakeRequestBody extends ConsumerStatefulWidget {
  const _IntakeRequestBody({
    super.key,
    required this.busy,
    required this.clients,
    required this.responses,
    this.prefillClient,
  });

  final ValueNotifier<bool> busy;
  final List<ClientSummary> clients;
  final List<FormResponseData> responses;
  final ClientSummary? prefillClient;

  @override
  ConsumerState<_IntakeRequestBody> createState() => _IntakeRequestBodyState();
}

class _IntakeRequestBodyState extends ConsumerState<_IntakeRequestBody> {
  List<TaxonomyOption> _client = const [];
  List<TaxonomyOption> _response = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    final c = widget.prefillClient;
    if (c != null) {
      _client = [
        TaxonomyOption(
          value: c.clientId,
          label: c.fullName.isEmpty ? 'مراجع' : c.fullName,
        ),
      ];
    }
  }

  List<TaxonomyOption> get _clientOpts => [
        for (final c in widget.clients)
          if (c.status != 'archived')
            TaxonomyOption(
              value: c.clientId,
              label: c.fullName.isEmpty ? 'مراجع' : c.fullName,
            ),
      ];

  List<TaxonomyOption> get _responseOpts {
    final clientId =
        _client.isEmpty ? null : '${_client.first.value}';
    return [
      for (final r in widget.responses)
        if (r.status == 'submitted' || r.status == 'locked')
          if (clientId == null ||
              (r.subjectType == 'client' && r.subjectId == clientId))
            TaxonomyOption(
              value: r.id,
              label:
                  'پاسخ فرم · ${CommerceFormat.dateTime(DateTime.tryParse(r.submittedAt ?? ''))}',
            ),
    ];
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final clientId =
        _client.isEmpty ? null : int.tryParse('${_client.first.value}');
    final responseId =
        _response.isEmpty ? null : int.tryParse('${_response.first.value}');
    if (clientId == null || responseId == null) {
      setState(() => _error = 'مراجع و پاسخ فرم لازم است');
      return;
    }
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final result =
          await ref.read(receptionRepositoryProvider).createIntakeRequest(
                centerId: center.centerId,
                regionId: center.regionId,
                body: {
                  'client_id': clientId,
                  'form_response_id': responseId,
                },
              );
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        'درخواست پذیرش با وضعیت ${_faStatus(result.status)} ثبت شد',
      );
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      setState(
        () =>
            _error = msg.isNotEmpty ? msg : 'ثبت درخواست پذیرش ناموفق بود',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
                AdminOptionPicker(
                  label: 'مراجع',
                  hint: 'جستجو و انتخاب مراجع',
                  searchHint: 'نام مراجع…',
                  multiple: false,
                  required: true,
                  icon: Icons.person_search_outlined,
                  staticOptions: _clientOpts,
                  selected: _client,
                  onChanged: (v) => setState(() {
                    _client = v;
                    _response = const [];
                  }),
                ),
                const SizedBox(height: 14),
                if (_responseOpts.isEmpty)
                  Text(
                    'پاسخ فرم تأییدشده‌ای برای این مراجع نیست. ابتدا فرم پذیرش را تکمیل کنید.',
                    style: adminSoftCellStyle(),
                  )
                else
                  AdminOptionPicker(
                    label: 'پاسخ فرم',
                    hint: 'انتخاب پاسخ فرم پذیرش',
                    searchHint: 'جستجو…',
                    multiple: false,
                    required: true,
                    icon: Icons.description_outlined,
                    staticOptions: _responseOpts,
                    selected: _response,
                    onChanged: (v) => setState(() => _response = v),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: AdminText.ts(
                      AdminText.sectionHelp,
                      FontWeight.w600,
                      context.error,
                    ),
                  ),
                ],
              ],
      ),
    );
  }
}

class _QuickSettleBody extends ConsumerStatefulWidget {
  const _QuickSettleBody({
    super.key,
    required this.busy,
    required this.client,
    this.bookingId,
    this.defaultAmount,
    this.clientDisplayName = '',
  });

  final ValueNotifier<bool> busy;
  final ClientSummary client;
  final int? bookingId;
  final String? defaultAmount;
  final String clientDisplayName;

  @override
  ConsumerState<_QuickSettleBody> createState() => _QuickSettleBodyState();
}

class _QuickSettleBodyState extends ConsumerState<_QuickSettleBody> {
  late final TextEditingController _amountCtrl;
  int _method = 0; // 0 pos, 1 wallet, 2 package
  String? _error;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(
      text: (widget.defaultAmount ?? '').trim().isEmpty
          ? '100000'
          : widget.defaultAmount!.trim(),
    );
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _printReceipt(DeskQuickSettleResult result) async {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final name = center.currentCenter?.name.trim().isNotEmpty == true
        ? center.currentCenter!.name
        : 'مرکز';
    final logo = center.currentCenter?.bestLogoUrl ?? '';
    final clientName = widget.clientDisplayName.trim().isNotEmpty
        ? widget.clientDisplayName.trim()
        : (widget.client.fullName.trim().isEmpty
            ? 'مراجع'
            : widget.client.fullName.trim());
    try {
      final bytes = await AccountingPrintTemplates.clientPaymentReceipt(
        centerName: name,
        logoUrl: logo,
        clientName: clientName,
        amountLabel: result.method == 'package'
            ? (result.packageLabel.isEmpty
                ? '۱ واحد از بسته جلسات'
                : '۱ واحد · ${result.packageLabel}')
            : CommerceFormat.money(num.tryParse(result.amount) ?? 0),
        trackingCode: result.trackingCode,
        methodLabel: result.receiptMethodLabel.isEmpty
            ? result.method
            : result.receiptMethodLabel,
        notes: result.remainingUnits == null
            ? ''
            : 'مانده بسته: ${result.remainingUnits}',
      );
      if (!mounted) return;
      await AccountingPrintTemplates.savePdf(
        bytes,
        'receipt-desk-${DateTime.now().millisecondsSinceEpoch}.pdf',
        context: context,
      );
    } catch (_) {
      if (!mounted) return;
      ToastService().showError(context, 'چاپ رسید ناموفق بود');
    }
  }

  Future<void> submit({required bool printAfter}) async {
    if (widget.busy.value) return;
    final customerId = widget.client.customerId ?? widget.client.clientId;
    if (customerId <= 0) {
      setState(() => _error = 'شناسه مشتری معتبر نیست');
      return;
    }
    final method = switch (_method) {
      1 => 'wallet',
      2 => 'package',
      _ => 'pos',
    };
    if (method != 'package' && _amountCtrl.text.trim().isEmpty) {
      setState(() => _error = 'مبلغ لازم است');
      return;
    }
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final result = await ref.read(receptionRepositoryProvider).quickSettle(
            centerId: center.centerId,
            regionId: center.regionId,
            method: method,
            customerId: customerId,
            bookingId: widget.bookingId,
            amount: method == 'package' ? null : _amountCtrl.text.trim(),
            title: 'تسویه پذیرش',
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'تسویه ثبت شد');
      if (printAfter) {
        await _printReceipt(result);
      }
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      setState(
        () => _error = msg.isNotEmpty ? msg : 'تسویه ناموفق بود',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
                AdminChoiceGroup(
                  value: _method,
                  onSelected: (i) => setState(() => _method = i),
                  options: const [
                    AdminChoice(
                      label: DeskStrings.settlePos,
                      description: 'ثبت آنی روی کارتخوان',
                      icon: Icons.point_of_sale_outlined,
                    ),
                    AdminChoice(
                      label: DeskStrings.settleWallet,
                      description: 'برداشت از کیف پول مشتری',
                      icon: Icons.account_balance_wallet_outlined,
                    ),
                    AdminChoice(
                      label: DeskStrings.settlePackage,
                      description: 'کسر یک واحد از بسته فعال',
                      icon: Icons.card_membership_outlined,
                    ),
                  ],
                ),
                if (_method != 2) ...[
                  const SizedBox(height: 14),
                  KitTextField(
                    controller: _amountCtrl,
                    label: 'مبلغ (تومان)',
                    icon: Icons.payments_outlined,
                    ltr: true,
                    keyboardType: TextInputType.number,
                    required: true,
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: AdminText.ts(
                      AdminText.sectionHelp,
                      FontWeight.w600,
                      context.error,
                    ),
                  ),
                ],
              ],
      ),
    );
  }
}

class _CollectPaymentBody extends ConsumerStatefulWidget {
  const _CollectPaymentBody({super.key, required this.busy, required this.clients});

  final ValueNotifier<bool> busy;
  final List<ClientSummary> clients;

  @override
  ConsumerState<_CollectPaymentBody> createState() =>
      _CollectPaymentBodyState();
}

class _CollectPaymentBodyState extends ConsumerState<_CollectPaymentBody> {
  final _amountCtrl = TextEditingController(text: '100000');
  int _method = 0; // 0 test after create, 1 wallet after create
  List<TaxonomyOption> _customer = const [];
  List<TaxonomyOption> _package = const [];
  List<Map<String, dynamic>> _packages = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPackages());
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPackages() async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final res = await ApiClient().dio.get(
        '/api/v1/entitlements/packages/',
        queryParameters: {
          'center_id': center.centerId,
          'region_id': center.regionId,
        },
      );
      final raw = res.data;
      final list = raw is Map
          ? ((raw['data'] as List?) ?? const [])
          : (raw is List ? raw : const []);
      if (!mounted) return;
      setState(() {
        _packages = [
          for (final item in list)
            if (item is Map && item['is_active'] != false)
              Map<String, dynamic>.from(item),
        ];
      });
    } catch (_) {}
  }

  List<TaxonomyOption> get _customerOpts => [
        for (final c in widget.clients)
          if (c.status != 'archived')
            TaxonomyOption(
              value: c.customerId ?? c.clientId,
              label: c.fullName.isEmpty ? 'مشتری' : c.fullName,
            ),
      ];

  List<TaxonomyOption> get _packageOpts => [
        for (final pkg in _packages)
          TaxonomyOption(
            value: (pkg['id'] as num?)?.toInt() ?? 0,
            label:
                '${pkg['title'] ?? 'پکیج'} · ${pkg['units'] ?? '?'} جلسه',
          ),
      ];

  Future<void> submit() async {
    if (widget.busy.value) return;
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final repo = ref.read(receptionRepositoryProvider);
    final customerId = _customer.isEmpty
        ? null
        : int.tryParse('${_customer.first.value}');
    final packageId = _package.isEmpty
        ? null
        : int.tryParse('${_package.first.value}');
    final amount = _amountCtrl.text.trim();
    if (customerId == null || amount.isEmpty) {
      setState(() => _error = 'مشتری و مبلغ لازم است');
      return;
    }
    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final item = <String, dynamic>{
        'title': packageId == null
            ? 'خدمت پذیرش'
            : (_package.first.label),
        'quantity': 1,
        'amount': amount,
      };
      if (packageId != null && packageId > 0) {
        item['package_id'] = packageId;
      }
      final orderBody = {
        'customer_id': customerId,
        'idempotency_key':
            'desk-order-$customerId-${DateTime.now().millisecondsSinceEpoch}',
        'items': [item],
      };
      final DeskPaymentResult result;
      if (_method == 0) {
        result = await repo.createOrderAndPayTest(
          centerId: center.centerId,
          regionId: center.regionId,
          orderBody: orderBody,
        );
      } else {
        // ساخت سفارش با مسیر تست، سپس تسویه از کیف پول روی همان سفارش.
        final created = await repo.createOrderAndPayTest(
          centerId: center.centerId,
          regionId: center.regionId,
          orderBody: orderBody,
        );
        result = await repo.collectWalletPayment(
          centerId: center.centerId,
          regionId: center.regionId,
          orderId: created.orderId,
        );
      }
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        'پرداخت با وضعیت ${_faStatus(result.status)} ثبت شد',
      );
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      setState(
        () => _error = msg.isNotEmpty ? msg : 'عملیات پرداخت ناموفق بود',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
                const AdminFieldHeader(
                  'روش تسویه',
                  help: 'سفارش برای مشتری ساخته و همان‌جا تسویه می‌شود',
                ),
                AdminChoiceGroup(
                  value: _method,
                  onSelected: (i) => setState(() => _method = i),
                  options: const [
                    AdminChoice(
                      label: 'پرداخت تستی',
                      description: 'ثبت سفارش و پرداخت آزمایشی',
                      icon: Icons.payments_outlined,
                    ),
                    AdminChoice(
                      label: 'کیف پول',
                      description: 'ثبت سفارش و برداشت از کیف پول',
                      icon: Icons.account_balance_wallet_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                AdminOptionPicker(
                  label: 'مشتری',
                  hint: 'جستجو و انتخاب مشتری',
                  searchHint: 'نام…',
                  multiple: false,
                  required: true,
                  icon: Icons.person_outline,
                  staticOptions: _customerOpts,
                  selected: _customer,
                  onChanged: (v) => setState(() => _customer = v),
                ),
                if (_packageOpts.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  AdminOptionPicker(
                    label: 'پکیج جلسات (اختیاری)',
                    hint: 'مثلاً ۵ یا ۱۰ جلسه',
                    searchHint: 'جستجوی پکیج…',
                    multiple: false,
                    required: false,
                    icon: Icons.inventory_2_outlined,
                    staticOptions: _packageOpts,
                    selected: _package,
                    onChanged: (v) => setState(() => _package = v),
                  ),
                ],
                const SizedBox(height: 14),
                KitTextField(
                  controller: _amountCtrl,
                  label: 'مبلغ (تومان)',
                  icon: Icons.payments_outlined,
                  ltr: true,
                  keyboardType: TextInputType.number,
                  required: true,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: AdminText.ts(
                      AdminText.sectionHelp,
                      FontWeight.w600,
                      context.error,
                    ),
                  ),
                ],
              ],
      ),
    );
  }
}

String _faStatus(String raw) {
  switch (raw.toLowerCase()) {
    case 'confirmed':
    case 'succeeded':
    case 'paid':
    case 'completed':
      return 'موفق';
    case 'pending':
    case 'held':
    case 'draft':
      return 'در انتظار';
    case 'failed':
    case 'cancelled':
      return 'ناموفق';
    default:
      return raw.isEmpty ? '—' : raw;
  }
}

class _OneClickIntakeBody extends ConsumerStatefulWidget {
  const _OneClickIntakeBody({
    super.key,
    required this.busy,
    required this.clients,
    required this.providers,
    required this.services,
  });

  final ValueNotifier<bool> busy;
  final List<ClientSummary> clients;
  final List<ProviderSummary> providers;
  final List<ServiceData> services;

  @override
  ConsumerState<_OneClickIntakeBody> createState() =>
      _OneClickIntakeBodyState();
}

class _OneClickIntakeBodyState extends ConsumerState<_OneClickIntakeBody> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _nidCtrl = TextEditingController();
  int _mode = 0; // 0 existing, 1 new
  List<TaxonomyOption> _client = const [];
  List<TaxonomyOption> _provider = const [];
  List<TaxonomyOption> _service = const [];
  String _sessionMode = 'in_person';
  DateTime? _startAt;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _nidCtrl.dispose();
    super.dispose();
  }

  List<TaxonomyOption> get _clientOpts => [
        for (final c in widget.clients)
          if (c.status != 'archived')
            TaxonomyOption(
              value: c.clientId,
              label: [
                c.fullName.isEmpty ? 'مراجع' : c.fullName,
                if (c.phone.trim().isNotEmpty) c.phone.trim(),
              ].join(' · '),
            ),
      ];

  List<TaxonomyOption> get _providerOpts => [
        for (final p in widget.providers)
          TaxonomyOption(
            value: p.id,
            label: p.fullName.isEmpty ? 'مشاور' : p.fullName,
          ),
      ];

  List<TaxonomyOption> get _serviceOpts => [
        for (final s in widget.services)
          if (s.isActive)
            TaxonomyOption(
              value: s.id,
              label: s.name.isEmpty ? 'خدمت' : s.name,
            ),
      ];

  Future<void> _pickStart() async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: _startAt ?? DateTime.now(),
        includeTime: true,
      ),
    );
    if (picked != null) setState(() => _startAt = picked);
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final providerId =
        _provider.isEmpty ? null : int.tryParse('${_provider.first.value}');
    final serviceId =
        _service.isEmpty ? null : int.tryParse('${_service.first.value}');
    if (providerId == null || serviceId == null || _startAt == null) {
      setState(() => _error = 'مشاور، خدمت و زمان شروع لازم است');
      return;
    }

    widget.busy.value = true;
    setState(() => _error = null);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      int? clientId;
      if (_mode == 0) {
        clientId =
            _client.isEmpty ? null : int.tryParse('${_client.first.value}');
        if (clientId == null) {
          widget.busy.value = false;
          setState(() => _error = 'مراجع را انتخاب کنید');
          return;
        }
      } else {
        final name = _nameCtrl.text.trim();
        final phone = _phoneCtrl.text.trim();
        final nid = _nidCtrl.text.trim();
        if (name.isEmpty ||
            phone.replaceAll(RegExp(r'\D'), '').length < 10 ||
            nid.replaceAll(RegExp(r'\D'), '').length != 10) {
          widget.busy.value = false;
          setState(
            () => _error = 'نام، موبایل معتبر و کد ملی ۱۰ رقمی لازم است',
          );
          return;
        }
        final created = await ref.read(profilesRepositoryProvider).createClient(
          {
            'full_name': name,
            'phone': phone,
            'national_id': nid,
          },
          centerId: center.centerId,
          regionId: center.regionId,
        );
        clientId = created.clientId;
      }

      await ref.read(receptionRepositoryProvider).oneClickIntake(
            centerId: center.centerId,
            regionId: center.regionId,
            body: {
              'client_id': clientId,
              'provider_id': providerId,
              'service_id': serviceId,
              'start_at': _startAt!.toUtc().toIso8601String(),
              'mode': _sessionMode,
            },
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'پذیرش و نوبت ثبت شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      setState(
        () => _error = msg.isNotEmpty ? msg : 'ثبت پذیرش ناموفق بود',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
                AdminChoiceGroup(
                  value: _mode,
                  onSelected: (i) => setState(() => _mode = i),
                  options: const [
                    AdminChoice(
                      label: 'موجود',
                      description: 'انتخاب از فهرست مراجعان',
                      icon: Icons.person_search_outlined,
                    ),
                    AdminChoice(
                      label: 'مراجع جدید',
                      description: 'ثبت نام، موبایل و کد ملی',
                      icon: Icons.person_add_alt_1_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_mode == 0)
                  AdminOptionPicker(
                    label: 'مراجع',
                    hint: 'جستجو و انتخاب مراجع',
                    searchHint: 'نام یا موبایل…',
                    multiple: false,
                    required: true,
                    icon: Icons.person_search_outlined,
                    staticOptions: _clientOpts,
                    selected: _client,
                    onChanged: (v) => setState(() => _client = v),
                  )
                else ...[
                  KitTextField(
                    controller: _nameCtrl,
                    label: 'نام و نام خانوادگی',
                    icon: Icons.badge_outlined,
                    required: true,
                  ),
                  const SizedBox(height: 12),
                  KitTextField(
                    controller: _phoneCtrl,
                    label: 'موبایل',
                    icon: Icons.phone_outlined,
                    ltr: true,
                    keyboardType: TextInputType.phone,
                    required: true,
                  ),
                  const SizedBox(height: 12),
                  KitTextField(
                    controller: _nidCtrl,
                    label: 'کد ملی',
                    icon: Icons.credit_card_outlined,
                    ltr: true,
                    keyboardType: TextInputType.number,
                    required: true,
                  ),
                ],
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'مشاور',
                  hint: 'جستجو و انتخاب مشاور',
                  searchHint: 'نام مشاور…',
                  multiple: false,
                  required: true,
                  icon: Icons.person_outline,
                  staticOptions: _providerOpts,
                  selected: _provider,
                  onChanged: (v) => setState(() => _provider = v),
                ),
                const SizedBox(height: 14),
                AdminOptionPicker(
                  label: 'خدمت',
                  hint: 'جستجو و انتخاب خدمت',
                  searchHint: 'نام خدمت…',
                  multiple: false,
                  required: true,
                  icon: Icons.medical_services_outlined,
                  staticOptions: _serviceOpts,
                  selected: _service,
                  onChanged: (v) => setState(() => _service = v),
                ),
                const SizedBox(height: 14),
                const KitFieldLabel('نحوه برگزاری', required: true),
                AdminDropdown<String>(
                  value: _sessionMode,
                  items: const [
                    ('in_person', DeskStrings.modeInPerson),
                    ('online', DeskStrings.modeOnline),
                  ],
                  onChanged: (v) =>
                      setState(() => _sessionMode = v ?? 'in_person'),
                ),
                const SizedBox(height: 14),
                const KitFieldLabel('زمان شروع', required: true),
                InkWell(
                  onTap: _pickStart,
                  borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
                  child: Container(
                    height: DialogKit.inputHeight,
                    decoration: BoxDecoration(
                      color: context.cardBackground,
                      borderRadius:
                          BorderRadius.circular(DialogKit.fieldRadius),
                      border: Border.all(color: context.outlineVariant),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_month_outlined,
                          size: 20,
                          color: context.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _startAt == null
                                ? 'انتخاب تاریخ و ساعت شمسی'
                                : CommerceFormat.dateTime(_startAt),
                            style: AdminText.ts(
                              AdminText.field,
                              FontWeight.w600,
                              context.onSurface,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: context.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: AdminText.ts(
                      AdminText.sectionHelp,
                      FontWeight.w600,
                      context.error,
                    ),
                  ),
                ],
              ],
      ),
    );
  }
}

class _WaitlistReplacementBody extends ConsumerStatefulWidget {
  const _WaitlistReplacementBody({
    required this.entries,
    required this.clients,
    required this.providers,
    required this.services,
  });

  final List<WaitlistEntryData> entries;
  final List<ClientSummary> clients;
  final List<ProviderSummary> providers;
  final List<ServiceData> services;

  @override
  ConsumerState<_WaitlistReplacementBody> createState() =>
      _WaitlistReplacementBodyState();
}

class _WaitlistReplacementBodyState
    extends ConsumerState<_WaitlistReplacementBody> {
  late List<WaitlistEntryData> _rows;
  final _busyIds = <int>{};

  @override
  void initState() {
    super.initState();
    _rows = List<WaitlistEntryData>.from(widget.entries);
  }

  String _clientName(int clientId) {
    for (final c in widget.clients) {
      if (c.clientId == clientId) {
        return c.fullName.isEmpty ? 'مراجع' : c.fullName;
      }
    }
    return 'مراجع';
  }

  String _serviceName(int serviceId) {
    for (final s in widget.services) {
      if (s.id == serviceId) {
        return s.name.isEmpty ? 'خدمت' : s.name;
      }
    }
    return 'خدمت';
  }

  String _providerName(int? providerId) {
    if (providerId == null || providerId <= 0) return 'بدون ترجیح';
    for (final p in widget.providers) {
      if (p.id == providerId) {
        return p.fullName.isEmpty ? 'مشاور' : p.fullName;
      }
    }
    return 'مشاور';
  }

  Future<void> _accept(WaitlistEntryData row) async {
    if (_busyIds.contains(row.id)) return;
    setState(() => _busyIds.add(row.id));
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final result = await ref.read(waitlistRepositoryProvider).acceptOffer(
            row.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        result.bookingCode.isEmpty
            ? DeskStrings.convertToAppointment
            : 'رزرو «${result.bookingCode}» ثبت شد',
      );
      setState(() {
        _rows = _rows.where((e) => e.id != row.id).toList();
        _busyIds.remove(row.id);
      });
      if (_rows.isEmpty) {
        Navigator.of(context, rootNavigator: true).pop(true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _busyIds.remove(row.id));
      ToastService().showError(context, 'تبدیل به نوبت ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_rows.isEmpty) {
      return SingleChildScrollView(
        child: Text('نامزد دیگری نیست', style: adminSoftCellStyle()),
      );
    }

    return SingleChildScrollView(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final row = _rows[i];
              final busy = _busyIds.contains(row.id);
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AdminTokens.card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AdminTokens.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _clientName(row.clientId),
                            style: adminCellStyle(bold: true),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AdminTokens.orangePale,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            WaitlistStrings.priorityLabel(row.priority),
                            style: AdminText.ts(
                              AdminText.caption,
                              FontWeight.w600,
                              AdminTokens.orange,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${_serviceName(row.serviceId)} · ${_providerName(row.offeredProviderId ?? row.providerId)}',
                      style: adminSoftCellStyle(),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: AdminButton(
                        label: WaitlistStrings.convertToBooking,
                        icon: Icons.event_available_outlined,
                        onPressed: busy ? null : () => _accept(row),
                      ),
                    ),
                  ],
                ),
              );
            },
      ),
    );
  }
}
