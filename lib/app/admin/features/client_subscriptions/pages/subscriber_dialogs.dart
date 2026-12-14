import 'package:client_subscriptions/client_subscriptions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:organizations/organizations.dart';
import 'package:profiles/profiles.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/fa_number_field.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/client_subscriptions_ui.dart';

Future<List<TaxonomyOption>> _clientOptions(
  WidgetRef ref,
  int centerId,
  int regionId,
) async {
  final clients = await ref.read(profilesRepositoryProvider).listClients(
        centerId: centerId,
        regionId: regionId,
      );
  return [
    for (final client in clients)
      if (client.customerId != null)
        TaxonomyOption(
          value: client.customerId!,
          label: [
            client.fullName.isEmpty ? 'مراجع' : client.fullName,
            if (client.phone.trim().isNotEmpty) client.phone.trim(),
          ].join(' · '),
        ),
  ];
}

int _maxBeneficiaries(ClientSubscriptionData sub, ClientPlanData plan) {
  final rules = sub.planSnapshot['rules'];
  if (rules is Map) {
    final raw = rules['max_beneficiaries'];
    if (raw is num && raw.toInt() > 0) return raw.toInt();
    final parsed = int.tryParse('$raw');
    if (parsed != null && parsed > 0) return parsed;
  }
  return plan.maxBeneficiaries < 1 ? 1 : plan.maxBeneficiaries;
}

Future<bool?> showPlanSubscribersDialog(
  BuildContext context, {
  required ClientPlanData plan,
}) {
  final changed = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'مشترکین',
    subtitle: plan.title,
    icon: Icons.people_outline,
    width: 980,
    height: 720,
    onClose: () => Navigator.of(context, rootNavigator: true).pop(changed.value),
    body: _SubscribersBody(plan: plan, changed: changed),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () =>
            Navigator.of(context, rootNavigator: true).pop(changed.value),
      ),
    ],
  ).whenComplete(changed.dispose);
}

class _SubscribersBody extends ConsumerStatefulWidget {
  const _SubscribersBody({required this.plan, required this.changed});

  final ClientPlanData plan;
  final ValueNotifier<bool> changed;

  @override
  ConsumerState<_SubscribersBody> createState() => _SubscribersBodyState();
}

class _SubscribersBodyState extends ConsumerState<_SubscribersBody> {
  bool _loading = true;
  String _error = '';
  List<ClientSubscriptionData> _rows = const [];
  List<ClientPlanData> _plans = const [];
  List<TaxonomyOption> _clients = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      final repo = ref.read(clientSubscriptionsRepositoryProvider);
      final rows = await repo.listSubscriptions(
        centerId: scope.$1,
        regionId: scope.$2,
        planId: widget.plan.id,
      );
      var plans = <ClientPlanData>[widget.plan];
      try {
        plans = await repo.listPlans(
          centerId: scope.$1,
          regionId: scope.$2,
          status: 'active',
        );
      } catch (_) {}
      var clients = <TaxonomyOption>[];
      try {
        clients = await _clientOptions(ref, scope.$1, scope.$2);
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _plans = plans;
        _clients = clients;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = describeClientSubError(e);
      });
    }
  }

  String _clientName(int id, String fallback) {
    if (fallback.trim().isNotEmpty) return fallback;
    for (final option in _clients) {
      if (option.value == id) return option.label;
    }
    return id == 0 ? '—' : 'مراجع $id';
  }

  Future<void> _after(Future<bool?> action) async {
    final ok = await action;
    if (ok == true) {
      widget.changed.value = true;
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final canSell = ref.watch(canSellClientSubscriptionsProvider);
    final canOperate = ref.watch(canOperateClientSubscriptionsProvider);
    final canRefund = ref.watch(canRefundClientSubscriptionsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${CommerceFormat.qty(_rows.length)} اشتراک',
                style: AdminText.ts(14, FontWeight.w800, context.onSurface),
              ),
            ),
            if (canSell)
              AdminButton(
                label: ClientSubscriptionsStrings.sellSubscription,
                icon: Icons.point_of_sale_rounded,
                onPressed: () => _after(
                  showSellSubscriptionDialog(context, plan: widget.plan),
                ),
              ),
          ],
        ),
        if (widget.plan.isFamily)
          const ClientSubHint('برای خانواده، ذی‌نفع‌ها را جدا از مالک انتخاب کنید.')
        else if (widget.plan.isCorporate)
          const ClientSubHint('فروش سازمانی کد قرارداد می‌خواهد.')
        else
          const ClientSubHint('اشتراک برای یک مراجع ثبت می‌شود.'),
        if (_error.isNotEmpty)
          Text(
            _error,
            style: AdminText.ts(AdminText.field, FontWeight.w600, context.error),
          ),
        const SizedBox(height: 8),
        Expanded(
          child: _rows.isEmpty
              ? const Center(
                  child: Text(ClientSubscriptionsStrings.emptySubscribersSubtitle),
                )
              : ListView.separated(
                  itemCount: _rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final row = _rows[index];
                    return _SubscriberRow(
                      row: row,
                      plan: widget.plan,
                      name: _clientName(row.ownerCustomerId, row.ownerDisplayName),
                      canOperate: canOperate,
                      canRefund: canRefund,
                      onBeneficiaries: () => _after(
                        _showBeneficiaries(row),
                      ),
                      onPlanChange: () => _after(
                        _showPlanChange(row),
                      ),
                      onFreeze: () => _after(
                        row.status == 'frozen'
                            ? _showUnfreeze(row)
                            : _showFreeze(row),
                      ),
                      onExtend: () => _after(_showExtend(row)),
                      onCancel: () => _after(_showCancel(row)),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<bool?> _showBeneficiaries(ClientSubscriptionData row) {
    return showAdminDialog<bool>(
      context,
      title: 'مدیریت ذی‌نفعان',
      subtitle: _clientName(row.ownerCustomerId, row.ownerDisplayName),
      icon: Icons.groups_outlined,
      width: 640,
      height: 560,
      body: _BeneficiariesForm(
        subscription: row,
        clients: _clients,
        maxCount: _maxBeneficiaries(row, widget.plan),
      ),
    );
  }

  Future<bool?> _showPlanChange(ClientSubscriptionData row) {
    return showAdminDialog<bool>(
      context,
      title: 'ارتقا / تغییر پلن',
      subtitle: row.planTitle,
      icon: Icons.upgrade_rounded,
      width: 680,
      height: 520,
      body: _PlanChangeForm(
        subscription: row,
        plans: _plans.where((p) => p.isActive && p.id != row.planId).toList(),
      ),
    );
  }

  Future<bool?> _showFreeze(ClientSubscriptionData row) {
    return showAdminDialog<bool>(
      context,
      title: 'فریز',
      subtitle: row.planTitle,
      icon: Icons.ac_unit_rounded,
      width: 480,
      height: 360,
      body: _DaysForm(
        label: 'تعداد روز',
        hint: 'پایان اعتبار به اندازه همین روزها عقب می‌رود.',
        run: (days) async {
          final scope = readClientSubScope(context);
          if (scope == null) return;
          await ref.read(clientSubscriptionsRepositoryProvider).freeze(
                row.id,
                centerId: scope.$1,
                regionId: scope.$2,
                days: days,
              );
        },
      ),
    );
  }

  Future<bool?> _showUnfreeze(ClientSubscriptionData row) {
    return showAdminDialog<bool>(
      context,
      title: 'رفع فریز',
      subtitle: row.planTitle,
      icon: Icons.play_circle_outline,
      width: 480,
      height: 280,
      body: _ConfirmForm(
        message: 'اشتراک دوباره فعال می‌شود و روزهای فریزِ استفاده‌نشده برمی‌گردد.',
        confirm: 'رفع فریز',
        run: () async {
          final scope = readClientSubScope(context);
          if (scope == null) return;
          await ref.read(clientSubscriptionsRepositoryProvider).unfreeze(
                row.id,
                centerId: scope.$1,
                regionId: scope.$2,
              );
        },
      ),
    );
  }

  Future<bool?> _showExtend(ClientSubscriptionData row) {
    return showAdminDialog<bool>(
      context,
      title: 'تمدید دستی',
      subtitle: row.planTitle,
      icon: Icons.more_time_rounded,
      width: 480,
      height: 360,
      body: _DaysForm(
        label: 'روزهای اضافه‌شده',
        hint: 'فقط پایان همین دوره جابه‌جا می‌شود.',
        run: (days) async {
          final scope = readClientSubScope(context);
          if (scope == null) return;
          await ref.read(clientSubscriptionsRepositoryProvider).extend(
                row.id,
                centerId: scope.$1,
                regionId: scope.$2,
                days: days,
              );
        },
      ),
    );
  }

  Future<bool?> _showCancel(ClientSubscriptionData row) {
    return showAdminDialog<bool>(
      context,
      title: 'لغو',
      subtitle: row.planTitle,
      icon: Icons.money_off_rounded,
      width: 560,
      height: 460,
      body: _CancelForm(subscription: row),
    );
  }
}

class _SubscriberRow extends StatelessWidget {
  const _SubscriberRow({
    required this.row,
    required this.plan,
    required this.name,
    required this.canOperate,
    required this.canRefund,
    required this.onBeneficiaries,
    required this.onPlanChange,
    required this.onFreeze,
    required this.onExtend,
    required this.onCancel,
  });

  final ClientSubscriptionData row;
  final ClientPlanData plan;
  final String name;
  final bool canOperate;
  final bool canRefund;
  final VoidCallback onBeneficiaries;
  final VoidCallback onPlanChange;
  final VoidCallback onFreeze;
  final VoidCallback onExtend;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = clientSubscriptionStatusColors(row.status);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
        border: Border.all(color: context.outlineVariant.withValues(alpha: 0.75)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(14, FontWeight.w800, context.onSurface),
                ),
              ),
              ClientSubPill(
                label: ClientSubscriptionsStrings.subscriptionStatusLabel(row.status),
                colors: colors,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'ذی‌نفع ${CommerceFormat.qty(row.beneficiaries.length)} · مانده ${clientSubscriptionRemainingLabel(row)} · انقضا ${formatClientSubDate(row.periodEnd)}',
            style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
          ),
          Wrap(
            spacing: 4,
            children: [
              if (canOperate && plan.isFamily)
                _link('مدیریت ذی‌نفعان', onBeneficiaries),
              if (canOperate) _link('ارتقا / تغییر پلن', onPlanChange),
              if (canOperate)
                _link(row.status == 'frozen' ? 'رفع فریز' : 'فریز', onFreeze),
              if (canOperate) _link('تمدید دستی', onExtend),
              if (canRefund) _link('لغو', onCancel),
            ],
          ),
        ],
      ),
    );
  }

  Widget _link(String label, VoidCallback onTap) {
    return TextButton(
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: onTap,
      child: Text(label),
    );
  }
}

Future<bool?> showSellSubscriptionDialog(
  BuildContext context, {
  required ClientPlanData plan,
}) {
  final busy = ValueNotifier<bool>(false);
  final key = GlobalKey<_SellFormState>();
  return showAdminDialog<bool>(
    context,
    title: ClientSubscriptionsStrings.sellSubscription,
    subtitle: plan.title,
    icon: Icons.point_of_sale_rounded,
    width: 680,
    height: 620,
    body: _SellForm(key: key, busy: busy, plan: plan),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 8),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت فروش',
        onPressed: () => key.currentState?.submit(),
      ),
    ],
  ).whenComplete(busy.dispose);
}

class _SellForm extends ConsumerStatefulWidget {
  const _SellForm({super.key, required this.busy, required this.plan});

  final ValueNotifier<bool> busy;
  final ClientPlanData plan;

  @override
  ConsumerState<_SellForm> createState() => _SellFormState();
}

class _SellFormState extends ConsumerState<_SellForm> {
  List<TaxonomyOption> _clients = const [];
  List<TaxonomyOption> _owner = const [];
  List<TaxonomyOption> _beneficiaries = const [];
  final _manual = TextEditingController();
  final _discount = TextEditingController();
  final _contract = TextEditingController();
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _manual.dispose();
    _discount.dispose();
    _contract.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      final clients = await _clientOptions(ref, scope.$1, scope.$2);
      if (!mounted) return;
      setState(() {
        _clients = clients;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> submit() async {
    final customerId = _owner.isEmpty
        ? parseFaNumber(_manual.text)
        : _owner.first.value as int?;
    if (customerId == null) {
      setState(() => _error = 'مراجع را انتخاب کنید.');
      return;
    }
    if (widget.plan.isCorporate && _contract.text.trim().isEmpty) {
      setState(() => _error = 'کد قرارداد سازمانی را وارد کنید.');
      return;
    }
    final extras = [
      for (final item in _beneficiaries)
        if (item.value is int && item.value != customerId) item.value as int,
    ];
    if (widget.plan.isFamily && extras.length + 1 > widget.plan.maxBeneficiaries) {
      setState(
        () => _error = 'حداکثر ${widget.plan.maxBeneficiaries} ذی‌نفع، با احتساب مالک.',
      );
      return;
    }
    widget.busy.value = true;
    setState(() => _error = '');
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      final discount = _discount.text.trim();
      await ref.read(clientSubscriptionsRepositoryProvider).purchase(
        centerId: scope.$1,
        regionId: scope.$2,
        body: {
          'plan_id': widget.plan.id,
          'owner_customer_id': customerId,
          if (widget.plan.isFamily) 'beneficiary_customer_ids': extras,
          if (widget.plan.isCorporate) 'corporate_code': _contract.text.trim(),
          if (discount.isNotEmpty) 'discount_code': discount,
          'activate': true,
        },
      );
      if (!mounted) return;
      ToastService().showSuccess(context, 'اشتراک ثبت شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = describeClientSubError(e));
    } finally {
      widget.busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final ownerId = _owner.isEmpty ? null : _owner.first.value;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error.isNotEmpty)
            Text(
              _error,
              style: AdminText.ts(AdminText.field, FontWeight.w600, context.error),
            ),
          if (_clients.isNotEmpty)
            AdminOptionPicker(
              label: 'مراجع',
              hint: 'جستجو و انتخاب مراجع',
              searchHint: 'نام مراجع…',
              multiple: false,
              required: true,
              icon: Icons.person_search_outlined,
              staticOptions: _clients,
              selected: _owner,
              onChanged: (value) => setState(() => _owner = value),
            )
          else
            FaNumberField(
              controller: _manual,
              label: 'شناسه مشتری',
              icon: Icons.pin_outlined,
              required: true,
            ),
          const ClientSubHint('مالک اشتراک همین مراجع است.'),
          if (widget.plan.isFamily && _clients.isNotEmpty) ...[
            AdminOptionPicker(
              label: 'ذی‌نفعان',
              hint: 'اعضای خانواده، غیر از مالک',
              multiple: true,
              icon: Icons.groups_outlined,
              staticOptions: [
                for (final option in _clients)
                  if (option.value != ownerId) option,
              ],
              selected: _beneficiaries,
              onChanged: (value) => setState(() => _beneficiaries = value),
            ),
            ClientSubHint(
              'حداکثر ${widget.plan.maxBeneficiaries} نفر با احتساب مالک. خالی یعنی فقط مالک.',
            ),
          ],
          if (widget.plan.isCorporate) ...[
            KitTextField(
              controller: _contract,
              label: 'کد قرارداد',
              icon: Icons.apartment_outlined,
              ltr: true,
              required: true,
            ),
            const ClientSubHint('همان کدی که روی قرارداد سازمان ثبت شده است.'),
          ],
          KitTextField(
            controller: _discount,
            label: 'کد تخفیف',
            icon: Icons.local_offer_outlined,
            ltr: true,
          ),
          const ClientSubHint('اختیاری. کدهای تخفیف از صفحهٔ خودش مدیریت می‌شوند.'),
        ],
      ),
    );
  }
}

class _BeneficiariesForm extends ConsumerStatefulWidget {
  const _BeneficiariesForm({
    required this.subscription,
    required this.clients,
    required this.maxCount,
  });

  final ClientSubscriptionData subscription;
  final List<TaxonomyOption> clients;
  final int maxCount;

  @override
  ConsumerState<_BeneficiariesForm> createState() => _BeneficiariesFormState();
}

class _BeneficiariesFormState extends ConsumerState<_BeneficiariesForm> {
  late List<TaxonomyOption> _picked;
  String _error = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final ids = {
      for (final row in widget.subscription.beneficiaries)
        if (!row.isOwner) row.customerId,
    };
    _picked = [
      for (final option in widget.clients)
        if (option.value is int && ids.contains(option.value)) option,
    ];
  }

  Future<void> _save() async {
    final owner = widget.subscription.ownerCustomerId;
    final extras = [
      for (final item in _picked)
        if (item.value is int && item.value != owner) item.value as int,
    ];
    if (extras.length + 1 > widget.maxCount) {
      setState(() => _error = 'حداکثر ${widget.maxCount} ذی‌نفع مجاز است.');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      await ref.read(clientSubscriptionsRepositoryProvider).setBeneficiaries(
            widget.subscription.id,
            centerId: scope.$1,
            regionId: scope.$2,
            beneficiaryCustomerIds: extras,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'ذی‌نفعان ذخیره شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = describeClientSubError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.subscription.ownerCustomerId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error.isNotEmpty)
          Text(
            _error,
            style: AdminText.ts(AdminText.field, FontWeight.w600, context.error),
          ),
        AdminOptionPicker(
          label: 'ذی‌نفعان',
          hint: 'غیر از مالک',
          multiple: true,
          icon: Icons.groups_outlined,
          staticOptions: [
            for (final option in widget.clients)
              if (option.value != owner) option,
          ],
          selected: _picked,
          onChanged: (value) => setState(() => _picked = value),
        ),
        ClientSubHint('مالک همیشه عضو است. سقف ${widget.maxCount} نفر.'),
        const Spacer(),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AdminPrimaryButton(
            busy: ValueNotifier<bool>(_busy),
            label: 'ذخیره',
            onPressed: _busy ? null : _save,
          ),
        ),
      ],
    );
  }
}

class _PlanChangeForm extends ConsumerStatefulWidget {
  const _PlanChangeForm({required this.subscription, required this.plans});

  final ClientSubscriptionData subscription;
  final List<ClientPlanData> plans;

  @override
  ConsumerState<_PlanChangeForm> createState() => _PlanChangeFormState();
}

class _PlanChangeFormState extends ConsumerState<_PlanChangeForm> {
  int? _target;
  ProrationPreviewData? _preview;
  String _error = '';
  bool _busy = false;

  Future<void> _loadPreview(int id) async {
    setState(() {
      _target = id;
      _preview = null;
      _error = '';
    });
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      final preview = await ref
          .read(clientSubscriptionsRepositoryProvider)
          .planChangePreview(
            widget.subscription.id,
            centerId: scope.$1,
            regionId: scope.$2,
            targetPlanId: id,
          );
      if (!mounted) return;
      setState(() => _preview = preview);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = describeClientSubError(e));
    }
  }

  Future<void> _apply() async {
    final id = _target;
    if (id == null || _preview == null) {
      setState(() => _error = 'اول پلن مقصد را انتخاب کنید تا پیش‌نمایش بیاید.');
      return;
    }
    setState(() => _busy = true);
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      await ref.read(clientSubscriptionsRepositoryProvider).planChange(
            widget.subscription.id,
            centerId: scope.$1,
            regionId: scope.$2,
            targetPlanId: id,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'پلن تغییر کرد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = describeClientSubError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.plans.isEmpty) {
      return const Text('پلن فعال دیگری برای تغییر وجود ندارد.');
    }
    final preview = _preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error.isNotEmpty)
          Text(
            _error,
            style: AdminText.ts(AdminText.field, FontWeight.w600, context.error),
          ),
        const KitFieldLabel('پلن مقصد', required: true),
        const ClientSubHint('بعد از انتخاب، مبلغ تفاوت یا اعتبار نمایش داده می‌شود.'),
        AdminDropdown<int>(
          value: _target ?? 0,
          items: [
            (0, 'انتخاب پلن'),
            for (final plan in widget.plans) (plan.id, plan.title),
          ],
          onChanged: (value) {
            if (value == null || value == 0) return;
            _loadPreview(value);
          },
        ),
        if (preview != null) ...[
          const SizedBox(height: 12),
          KitNotice(
            title: preview.isUpgrade ? 'ارتقا' : 'تغییر با اعتبار',
            message:
                'قابل پرداخت ${CommerceFormat.money(preview.amountDue)} · اعتبار ${CommerceFormat.money(preview.credit)} · مانده ${CommerceFormat.money(preview.unusedValue)}',
          ),
        ],
        const Spacer(),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AdminPrimaryButton(
            busy: ValueNotifier<bool>(_busy),
            label: 'اعمال',
            onPressed: _busy ? null : _apply,
          ),
        ),
      ],
    );
  }
}

class _DaysForm extends ConsumerStatefulWidget {
  const _DaysForm({
    required this.label,
    required this.hint,
    required this.run,
  });

  final String label;
  final String hint;
  final Future<void> Function(int days) run;

  @override
  ConsumerState<_DaysForm> createState() => _DaysFormState();
}

class _DaysFormState extends ConsumerState<_DaysForm> {
  final _days = TextEditingController(text: faNumberText(7));
  String _error = '';
  bool _busy = false;

  @override
  void dispose() {
    _days.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final days = parseFaNumber(_days.text);
    if (days == null || days < 1) {
      setState(() => _error = 'تعداد روز را وارد کنید.');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await widget.run(days);
      if (!mounted) return;
      ToastService().showSuccess(context, 'انجام شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = describeClientSubError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FaNumberField(
          controller: _days,
          label: widget.label,
          icon: Icons.calendar_today_outlined,
          required: true,
        ),
        ClientSubHint(widget.hint),
        if (_error.isNotEmpty)
          Text(
            _error,
            style: AdminText.ts(AdminText.field, FontWeight.w600, context.error),
          ),
        const Spacer(),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AdminPrimaryButton(
            busy: ValueNotifier<bool>(_busy),
            label: 'تأیید',
            onPressed: _busy ? null : _submit,
          ),
        ),
      ],
    );
  }
}

class _ConfirmForm extends ConsumerStatefulWidget {
  const _ConfirmForm({
    required this.message,
    required this.confirm,
    required this.run,
  });

  final String message;
  final String confirm;
  final Future<void> Function() run;

  @override
  ConsumerState<_ConfirmForm> createState() => _ConfirmFormState();
}

class _ConfirmFormState extends ConsumerState<_ConfirmForm> {
  String _error = '';
  bool _busy = false;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await widget.run();
      if (!mounted) return;
      ToastService().showSuccess(context, 'انجام شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = describeClientSubError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.message),
        if (_error.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            _error,
            style: AdminText.ts(AdminText.field, FontWeight.w600, context.error),
          ),
        ],
        const Spacer(),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AdminPrimaryButton(
            busy: ValueNotifier<bool>(_busy),
            label: widget.confirm,
            onPressed: _busy ? null : _submit,
          ),
        ),
      ],
    );
  }
}

class _CancelForm extends ConsumerStatefulWidget {
  const _CancelForm({required this.subscription});

  final ClientSubscriptionData subscription;

  @override
  ConsumerState<_CancelForm> createState() => _CancelFormState();
}

class _CancelFormState extends ConsumerState<_CancelForm> {
  final _reason = TextEditingController();
  RefundPreviewData? _preview;
  String _error = '';
  bool _busy = false;
  bool _applyRefund = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      final preview = await ref
          .read(clientSubscriptionsRepositoryProvider)
          .cancelPreview(
            widget.subscription.id,
            centerId: scope.$1,
            regionId: scope.$2,
          );
      if (!mounted) return;
      setState(() => _preview = preview);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = describeClientSubError(e));
    }
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      await ref.read(clientSubscriptionsRepositoryProvider).cancel(
            widget.subscription.id,
            centerId: scope.$1,
            regionId: scope.$2,
            reason: _reason.text.trim(),
            applyRefund: _applyRefund,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'اشتراک لغو شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = describeClientSubError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (preview == null && _error.isEmpty)
          const LinearProgressIndicator(minHeight: 2),
        if (preview != null)
          KitNotice(
            title: 'پیش‌نمایش استرداد',
            message:
                'مبلغ قابل بازگشت ${CommerceFormat.money(preview.refundAmount)} از ${CommerceFormat.money(preview.paidAmount)}',
          ),
        const ClientSubHint('مبلغ از مهلت لغو و ماندهٔ استفاده‌نشده حساب می‌شود.'),
        KitTextField(
          controller: _reason,
          label: 'دلیل',
          icon: Icons.notes_outlined,
        ),
        Row(
          children: [
            const Expanded(child: Text('اعمال استرداد')),
            KitToggle(
              value: _applyRefund,
              onChanged: (value) => setState(() => _applyRefund = value),
            ),
          ],
        ),
        if (_error.isNotEmpty)
          Text(
            _error,
            style: AdminText.ts(AdminText.field, FontWeight.w600, context.error),
          ),
        const Spacer(),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AdminPrimaryButton(
            busy: ValueNotifier<bool>(_busy),
            label: 'تأیید لغو',
            onPressed: _busy ? null : _submit,
          ),
        ),
      ],
    );
  }
}

Future<bool?> showPlanContractsDialog(
  BuildContext context, {
  required ClientPlanData plan,
}) {
  return showAdminDialog<bool>(
    context,
    title: 'سازمان‌ها',
    subtitle: plan.title,
    icon: Icons.apartment_outlined,
    width: 860,
    height: 680,
    body: _ContractsBody(plan: plan),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
    ],
  );
}

class _ContractsBody extends ConsumerStatefulWidget {
  const _ContractsBody({required this.plan});

  final ClientPlanData plan;

  @override
  ConsumerState<_ContractsBody> createState() => _ContractsBodyState();
}

class _ContractsBodyState extends ConsumerState<_ContractsBody> {
  bool _loading = true;
  String _error = '';
  List<CorporateContractData> _rows = const [];
  List<OrganizationData> _orgs = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!ref.read(canManageClientCorporateProvider)) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = ClientSubscriptionsStrings.noCorporateSubtitle;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      final repo = ref.read(clientSubscriptionsRepositoryProvider);
      final rows = await repo.listContracts(
        centerId: scope.$1,
        regionId: scope.$2,
      );
      var orgs = <OrganizationData>[];
      try {
        orgs = await ref.read(organizationsRepositoryProvider).listOrganizations(
              centerId: scope.$1,
              regionId: scope.$2,
            );
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _rows = rows.where((row) {
          return row.coveredPlanIds.isEmpty ||
              row.coveredPlanIds.contains(widget.plan.id);
        }).toList();
        _orgs = orgs;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = describeClientSubError(e);
      });
    }
  }

  String _orgName(int id) {
    for (final org in _orgs) {
      if (org.id == id) return org.name;
    }
    return 'سازمان $id';
  }

  Future<void> _edit({CorporateContractData? existing}) async {
    final ok = await showAdminDialog<bool>(
      context,
      title: existing == null ? 'قرارداد جدید' : 'ویرایش قرارداد',
      subtitle: widget.plan.title,
      icon: Icons.apartment_rounded,
      width: 680,
      height: 680,
      body: _ContractForm(
        plan: widget.plan,
        organizations: _orgs,
        existing: existing,
      ),
    );
    if (ok == true) await _load();
  }

  Future<void> _deactivate(CorporateContractData row) async {
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      await ref.read(clientSubscriptionsRepositoryProvider).patchContract(
            row.id,
            centerId: scope.$1,
            regionId: scope.$2,
            body: {'is_active': false},
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'قرارداد غیرفعال شد');
      await _load();
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(context, describeClientSubError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error.isNotEmpty && _rows.isEmpty) {
      return Center(child: Text(_error));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${CommerceFormat.qty(_rows.length)} قرارداد',
                style: AdminText.ts(14, FontWeight.w800, context.onSurface),
              ),
            ),
            AdminButton(
              label: 'قرارداد جدید',
              icon: Icons.add_rounded,
              onPressed: () => _edit(),
            ),
          ],
        ),
        const ClientSubHint('سقف صندلی و بودجهٔ همین قرارداد.'),
        const SizedBox(height: 8),
        Expanded(
          child: _rows.isEmpty
              ? const Center(child: Text('قراردادی برای این پلن نیست.'))
              : ListView.separated(
                  itemCount: _rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final row = _rows[index];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
                        border: Border.all(
                          color: context.outlineVariant.withValues(alpha: 0.75),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  row.title.isEmpty ? row.code : '${row.title} · ${row.code}',
                                  style: AdminText.ts(
                                    14,
                                    FontWeight.w800,
                                    context.onSurface,
                                  ),
                                ),
                              ),
                              Text(row.isActive ? 'فعال' : 'غیرفعال'),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _orgName(row.organizationId),
                            style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
                          ),
                          const SizedBox(height: 8),
                          _UsageBar(
                            label: 'صندلی',
                            used: row.seatsUsed,
                            cap: row.seatCap,
                          ),
                          const SizedBox(height: 6),
                          _UsageBar(
                            label: 'بودجه',
                            used: row.budgetUsed,
                            cap: row.budgetCap,
                            money: true,
                          ),
                          Wrap(
                            children: [
                              TextButton(
                                onPressed: () => _edit(existing: row),
                                child: const Text('ویرایش'),
                              ),
                              if (row.isActive)
                                TextButton(
                                  onPressed: () => _deactivate(row),
                                  child: const Text('غیرفعال'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _UsageBar extends StatelessWidget {
  const _UsageBar({
    required this.label,
    required this.used,
    required this.cap,
    this.money = false,
  });

  final String label;
  final int used;
  final int? cap;
  final bool money;

  @override
  Widget build(BuildContext context) {
    final ratio = (cap == null || cap! <= 0) ? null : (used / cap!).clamp(0, 1).toDouble();
    final text = cap == null
        ? (money ? CommerceFormat.money(used) : CommerceFormat.qty(used))
        : money
            ? '${CommerceFormat.money(used, withUnit: false)} از ${CommerceFormat.money(cap)}'
            : '${CommerceFormat.qty(used)} از ${CommerceFormat.qty(cap)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$label · $text',
          style: AdminText.ts(12, FontWeight.w600, context.onSurface),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            minHeight: 6,
            value: ratio,
            backgroundColor: context.outlineVariant,
            color: context.primary,
          ),
        ),
      ],
    );
  }
}

class _ContractForm extends ConsumerStatefulWidget {
  const _ContractForm({
    required this.plan,
    required this.organizations,
    this.existing,
  });

  final ClientPlanData plan;
  final List<OrganizationData> organizations;
  final CorporateContractData? existing;

  @override
  ConsumerState<_ContractForm> createState() => _ContractFormState();
}

class _ContractFormState extends ConsumerState<_ContractForm> {
  late List<TaxonomyOption> _org;
  late final TextEditingController _code;
  late final TextEditingController _title;
  late final TextEditingController _budget;
  late final TextEditingController _seats;
  late final TextEditingController _start;
  late final TextEditingController _end;
  final _manualOrg = TextEditingController();
  late bool _billing;
  late bool _active;
  String _error = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _code = TextEditingController(text: existing?.code ?? '');
    _title = TextEditingController(text: existing?.title ?? '');
    _budget = TextEditingController(
      text: existing?.budgetCap == null ? '' : faNumberText(existing!.budgetCap),
    );
    _seats = TextEditingController(
      text: existing?.seatCap == null ? '' : faNumberText(existing!.seatCap),
    );
    _start = TextEditingController(text: _date(existing?.startsAt));
    _end = TextEditingController(text: _date(existing?.endsAt));
    _billing = existing?.billingToOrg ?? true;
    _active = existing?.isActive ?? true;
    _org = [
      for (final org in widget.organizations)
        if (org.id == existing?.organizationId)
          TaxonomyOption(value: org.id, label: org.name),
    ];
  }

  String _date(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    return raw.length >= 10 ? raw.substring(0, 10) : raw;
  }

  @override
  void dispose() {
    for (final controller in [_code, _title, _budget, _seats, _start, _end, _manualOrg]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final orgId = _org.isEmpty
        ? parseFaNumber(_manualOrg.text)
        : (_org.first.value is int ? _org.first.value as int : null);
    final start = faDigitsToLatin(_start.text).trim();
    final end = faDigitsToLatin(_end.text).trim();
    if (widget.existing == null && (orgId == null || _code.text.trim().isEmpty)) {
      setState(() => _error = 'سازمان و کد قرارداد الزامی است.');
      return;
    }
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(start) ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(end)) {
      setState(() => _error = 'تاریخ را به شکل 2026-01-31 وارد کنید.');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      final repo = ref.read(clientSubscriptionsRepositoryProvider);
      final covered = <int>{
        widget.plan.id,
        ...?widget.existing?.coveredPlanIds,
      }.toList();
      final body = <String, dynamic>{
        'code': _code.text.trim(),
        'title': _title.text.trim(),
        'covered_plan_ids': covered,
        'budget_cap': parseFaNumber(_budget.text),
        'seat_cap': parseFaNumber(_seats.text),
        'billing_to_org': _billing,
        'starts_at': start,
        'ends_at': end,
        'is_active': _active,
      };
      if (widget.existing == null) {
        body['organization_id'] = orgId;
        await repo.createContract(
          centerId: scope.$1,
          regionId: scope.$2,
          body: body,
        );
      } else {
        await repo.patchContract(
          widget.existing!.id,
          centerId: scope.$1,
          regionId: scope.$2,
          body: body,
        );
      }
      if (!mounted) return;
      ToastService().showSuccess(context, 'قرارداد ذخیره شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = describeClientSubError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error.isNotEmpty)
                  Text(
                    _error,
                    style: AdminText.ts(AdminText.field, FontWeight.w600, context.error),
                  ),
                if (widget.organizations.isNotEmpty)
                  AdminOptionPicker(
                    label: 'سازمان',
                    hint: 'انتخاب سازمان',
                    multiple: false,
                    required: widget.existing == null,
                    enabled: widget.existing == null,
                    icon: Icons.apartment_outlined,
                    staticOptions: [
                      for (final org in widget.organizations)
                        TaxonomyOption(value: org.id, label: org.name),
                    ],
                    selected: _org,
                    onChanged: (value) => setState(() => _org = value),
                  )
                else if (widget.existing == null)
                  FaNumberField(
                    controller: _manualOrg,
                    label: 'شناسه سازمان',
                    required: true,
                  ),
                const ClientSubHint('سازمان باید از قبل در مرکز ثبت شده باشد.'),
                KitTextField(
                  controller: _code,
                  label: 'کد قرارداد',
                  icon: Icons.tag_rounded,
                  required: true,
                  ltr: true,
                ),
                const ClientSubHint('همین کد موقع فروش اشتراک سازمانی وارد می‌شود.'),
                KitTextField(
                  controller: _title,
                  label: 'عنوان',
                  icon: Icons.title_rounded,
                ),
                FaNumberField(
                  controller: _seats,
                  label: 'سقف صندلی',
                  icon: Icons.event_seat_outlined,
                ),
                const ClientSubHint('خالی یعنی بدون سقف صندلی.'),
                FaNumberField(
                  controller: _budget,
                  label: 'سقف بودجه',
                  icon: Icons.payments_outlined,
                  suffixText: 'تومان',
                ),
                KitTextField(
                  controller: _start,
                  label: 'شروع',
                  icon: Icons.event_outlined,
                  ltr: true,
                  hint: '2026-01-01',
                  required: true,
                ),
                KitTextField(
                  controller: _end,
                  label: 'پایان',
                  icon: Icons.event_busy_outlined,
                  ltr: true,
                  hint: '2026-12-31',
                  required: true,
                ),
                Row(
                  children: [
                    const Expanded(child: Text('صورتحساب به سازمان')),
                    KitToggle(
                      value: _billing,
                      onChanged: (value) => setState(() => _billing = value),
                    ),
                  ],
                ),
                Row(
                  children: [
                    const Expanded(child: Text('فعال')),
                    KitToggle(
                      value: _active,
                      onChanged: (value) => setState(() => _active = value),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AdminPrimaryButton(
            busy: ValueNotifier<bool>(_busy),
            label: 'ذخیره',
            onPressed: _busy ? null : _submit,
          ),
        ),
      ],
    );
  }
}
