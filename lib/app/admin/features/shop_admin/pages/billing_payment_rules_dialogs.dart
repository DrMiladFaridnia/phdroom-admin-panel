// Additive billing dialogs on the existing Admin UI Kit shell (no new style).
// Used by discounts_admin_view / refunds_admin_view for tenant billing APIs.

import 'package:billing/billing.dart';
import 'package:client_subscriptions/client_subscriptions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/taban_nav.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

Future<bool?> showBillingDiscountFormDialog(
  BuildContext context, {
  DiscountCodeInfo? existing,
}) {
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_BillingDiscountFormState>();
  return showAdminDialog<bool>(
    context,
    title: existing == null ? 'ایجاد کد تخفیف تننت' : 'ویرایش کد تخفیف تننت',
    subtitle: 'billing · دامنه خدمت/بسته',
    icon: Icons.local_offer_outlined,
    width: 560,
    height: 680,
    body: _BillingDiscountForm(key: formKey, busy: busy, existing: existing),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: existing == null ? 'ایجاد' : 'ذخیره',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _BillingDiscountForm extends ConsumerStatefulWidget {
  const _BillingDiscountForm({
    super.key,
    required this.busy,
    this.existing,
  });

  final ValueNotifier<bool> busy;
  final DiscountCodeInfo? existing;

  @override
  ConsumerState<_BillingDiscountForm> createState() =>
      _BillingDiscountFormState();
}

class _BillingDiscountFormState extends ConsumerState<_BillingDiscountForm> {
  late final TextEditingController _code;
  late final TextEditingController _value;
  late final TextEditingController _maxUses;
  late final TextEditingController _scopeRef;
  late String _kind;
  late String _scopeType;
  late bool _taban;
  List<TaxonomyOption> _scopePicked = const [];
  List<TaxonomyOption> _planOptions = const [];
  List<TaxonomyOption> _serviceOptions = const [];
  String _err = '';

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _code = TextEditingController(text: e?.code ?? '');
    _value = TextEditingController(text: e?.value ?? '');
    _maxUses = TextEditingController(
      text: e?.maxUses == null ? '' : '${e!.maxUses}',
    );
    _scopeRef = TextEditingController(text: e?.scopeRef ?? '');
    _kind = e?.kind == 'amount' ? 'amount' : 'percent';
    _scopeType = e?.scopeType.isNotEmpty == true ? e!.scopeType : 'any';
    _taban = false;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadTabanScopes());
  }

  Future<void> _loadTabanScopes() async {
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final taban = isTabanCenter(center.centerId);
    if (!taban) {
      if (mounted) setState(() => _taban = false);
      return;
    }
    var plans = <TaxonomyOption>[];
    var services = <TaxonomyOption>[];
    try {
      final rows = await ref.read(clientSubscriptionsRepositoryProvider).listPlans(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      plans = [for (final plan in rows) TaxonomyOption(value: plan.id, label: plan.title)];
    } catch (_) {}
    try {
      final rows = await ref.read(serviceCatalogRepositoryProvider).listServices(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      services = [
        for (final service in rows) TaxonomyOption(value: service.id, label: service.name),
      ];
    } catch (_) {}
    final selectedIds = widget.existing?.scopeIds.toSet() ?? const <int>{};
    final pool = _scopeType == 'client_plan'
        ? plans
        : _scopeType == 'service'
            ? services
            : const <TaxonomyOption>[];
    if (!mounted) return;
    setState(() {
      _taban = true;
      _planOptions = plans;
      _serviceOptions = services;
      _scopePicked = [
        for (final option in pool)
          if (option.value is int && selectedIds.contains(option.value)) option,
      ];
    });
  }

  @override
  void dispose() {
    _code.dispose();
    _value.dispose();
    _maxUses.dispose();
    _scopeRef.dispose();
    super.dispose();
  }

  List<(String, String)> get _scopeChoices {
    if (!_taban) {
      return const [
        ('any', 'همه'),
        ('service', 'خدمت'),
        ('package', 'بسته'),
      ];
    }
    return const [
      ('any', 'همه'),
      ('client_plan', 'پلن مراجع'),
      ('service', 'خدمت'),
    ];
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final code = _code.text.trim();
    final value = _value.text.trim();
    if (code.isEmpty || value.isEmpty) {
      setState(() => _err = 'کد و مقدار الزامی است.');
      return;
    }
    widget.busy.value = true;
    setState(() => _err = '');
    try {
      final repo = ref.read(discountRepositoryProvider);
      final scopeIds = _taban
          ? <int>[
              for (final item in _scopePicked)
                if (item.value is int) item.value as int,
            ]
          : null;
      final scopeRef = _taban ? '' : _scopeRef.text.trim();
      if (widget.existing == null) {
        await repo.createCode(
          code: code,
          kind: _kind,
          value: value,
          scopeType: _scopeType,
          scopeRef: scopeRef,
          scopeIds: scopeIds,
          maxUses: int.tryParse(_maxUses.text.trim()),
        );
      } else {
        await repo.updateCode(
          id: widget.existing!.id,
          patch: <String, dynamic>{
            'code': code,
            'kind': _kind,
            'value': value,
            'scope_type': _scopeType,
            'scope_ref': scopeRef,
            if (_taban) 'scope_ids': scopeIds,
            'max_uses': int.tryParse(_maxUses.text.trim()),
          },
        );
      }
      if (mounted) Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (mounted) setState(() => _err = e.toString());
    } finally {
      widget.busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        KitTextField(controller: _code, label: 'کد', hint: 'SAVE10'),
        const SizedBox(height: 12),
        KitFieldLabel('نوع'),
        const SizedBox(height: 6),
        Row(
          children: [
            ChoiceChip(
              label: const Text('درصد'),
              selected: _kind == 'percent',
              onSelected: (_) => setState(() => _kind = 'percent'),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('مبلغ'),
              selected: _kind == 'amount',
              onSelected: (_) => setState(() => _kind = 'amount'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        KitTextField(
          controller: _value,
          label: _kind == 'percent' ? 'درصد' : 'مبلغ',
          hint: '10',
        ),
        const SizedBox(height: 12),
        KitFieldLabel('دامنه'),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in _scopeChoices) ...[
              ChoiceChip(
                label: Text(item.$2),
                selected: _scopeType == item.$1,
                onSelected: (_) => setState(() {
                  _scopeType = item.$1;
                  _scopePicked = const [];
                }),
              ),
            ],
          ],
        ),
        if (_taban && (_scopeType == 'client_plan' || _scopeType == 'service')) ...[
          const SizedBox(height: 12),
          AdminOptionPicker(
            label: _scopeType == 'client_plan' ? 'پلن‌های مراجع' : 'خدمات',
            hint: 'خالی = همه',
            multiple: true,
            icon: _scopeType == 'client_plan'
                ? Icons.card_membership_outlined
                : Icons.medical_services_outlined,
            staticOptions: _scopeType == 'client_plan' ? _planOptions : _serviceOptions,
            selected: _scopePicked,
            onChanged: (value) => setState(() => _scopePicked = value),
          ),
          const SizedBox(height: 4),
          const Text('اگر چیزی انتخاب نشود، کد برای همهٔ همین دامنه است.'),
        ] else if (!_taban && _scopeType != 'any') ...[
          const SizedBox(height: 12),
          KitTextField(
            controller: _scopeRef,
            label: 'شناسه دامنه',
            hint: 'service_id یا package_id',
          ),
        ],
        const SizedBox(height: 12),
        KitTextField(
          controller: _maxUses,
          label: 'سقف استفاده (اختیاری)',
          hint: 'خالی = نامحدود',
        ),
        if (_err.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(_err, style: const TextStyle(color: Color(0xFFF0445E))),
        ],
      ],
    );
  }
}

Future<bool?> showBillingOrderRefundDialog(BuildContext context) {
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_BillingRefundFormState>();
  return showAdminDialog<bool>(
    context,
    title: 'استرداد سفارش خدمات',
    subtitle: 'billing · واریز به کیف پول',
    icon: Icons.undo_rounded,
    width: 520,
    height: 480,
    body: _BillingRefundForm(key: formKey, busy: busy),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت استرداد',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _BillingRefundForm extends ConsumerStatefulWidget {
  const _BillingRefundForm({super.key, required this.busy});

  final ValueNotifier<bool> busy;

  @override
  ConsumerState<_BillingRefundForm> createState() => _BillingRefundFormState();
}

class _BillingRefundFormState extends ConsumerState<_BillingRefundForm> {
  final _orderId = TextEditingController();
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  final _idem = TextEditingController(
    text: 'ui-${DateTime.now().millisecondsSinceEpoch}',
  );
  String _err = '';

  @override
  void dispose() {
    _orderId.dispose();
    _amount.dispose();
    _reason.dispose();
    _idem.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final orderId = int.tryParse(_orderId.text.trim());
    final amount = _amount.text.trim();
    if (orderId == null || amount.isEmpty) {
      setState(() => _err = 'شناسه سفارش و مبلغ الزامی است.');
      return;
    }
    widget.busy.value = true;
    setState(() => _err = '');
    try {
      await ref.read(refundRepositoryProvider).refundOrder(
            orderId: orderId,
            amount: amount,
            idempotencyKey: _idem.text.trim().isEmpty
                ? 'ui-${DateTime.now().millisecondsSinceEpoch}'
                : _idem.text.trim(),
            reason: _reason.text.trim(),
          );
      if (mounted) Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (mounted) setState(() => _err = e.toString());
    } finally {
      widget.busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        KitTextField(
          controller: _orderId,
          label: 'شناسه سفارش خدمات',
          hint: 'ServiceOrder id',
        ),
        const SizedBox(height: 12),
        KitTextField(controller: _amount, label: 'مبلغ', hint: '50000'),
        const SizedBox(height: 12),
        KitTextField(
          controller: _reason,
          label: 'دلیل',
          hint: 'اختیاری',
        ),
        const SizedBox(height: 12),
        KitTextField(
          controller: _idem,
          label: 'کلید idempotency',
          hint: 'unique-key',
        ),
        if (_err.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(_err, style: const TextStyle(color: Color(0xFFF0445E))),
        ],
      ],
    );
  }
}

Future<bool?> showBillingSettleCancelDialog(BuildContext context) {
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_SettleCancelFormState>();
  return showAdminDialog<bool>(
    context,
    title: 'تسویه جریمه لغو',
    subtitle: 'جریمه از policy_snapshot + استرداد باقیمانده',
    icon: Icons.gavel_outlined,
    width: 520,
    height: 460,
    body: _SettleCancelForm(key: formKey, busy: busy),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'اعمال تسویه',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _SettleCancelForm extends ConsumerStatefulWidget {
  const _SettleCancelForm({super.key, required this.busy});

  final ValueNotifier<bool> busy;

  @override
  ConsumerState<_SettleCancelForm> createState() => _SettleCancelFormState();
}

class _SettleCancelFormState extends ConsumerState<_SettleCancelForm> {
  final _bookingId = TextEditingController();
  final _orderId = TextEditingController();
  final _basePrice = TextEditingController(text: '0');
  String _err = '';
  String _result = '';

  @override
  void dispose() {
    _bookingId.dispose();
    _orderId.dispose();
    _basePrice.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final bookingId = int.tryParse(_bookingId.text.trim());
    if (bookingId == null) {
      setState(() => _err = 'شناسه رزرو الزامی است.');
      return;
    }
    widget.busy.value = true;
    setState(() {
      _err = '';
      _result = '';
    });
    try {
      final settlement = await ref.read(refundRepositoryProvider).settleCancel(
            bookingId: bookingId,
            orderId: int.tryParse(_orderId.text.trim()),
            basePrice: _basePrice.text.trim().isEmpty
                ? '0'
                : _basePrice.text.trim(),
          );
      setState(() {
        _result =
            'جریمه: ${settlement.penalty.amount} · استرداد: ${settlement.refund?.amount ?? '—'}'
            '${settlement.replayed ? ' (تکرار)' : ''}';
      });
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (mounted) Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (mounted) setState(() => _err = e.toString());
    } finally {
      widget.busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        KitTextField(
          controller: _bookingId,
          label: 'شناسه رزرو',
          hint: 'booking id',
        ),
        const SizedBox(height: 12),
        KitTextField(
          controller: _orderId,
          label: 'شناسه سفارش (اختیاری)',
          hint: 'ServiceOrder id',
        ),
        const SizedBox(height: 12),
        KitTextField(
          controller: _basePrice,
          label: 'قیمت پایه برای محاسبه درصد',
          hint: '100000',
        ),
        if (_result.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(_result),
        ],
        if (_err.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(_err, style: const TextStyle(color: Color(0xFFF0445E))),
        ],
      ],
    );
  }
}
