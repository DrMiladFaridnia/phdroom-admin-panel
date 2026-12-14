// کاتالوگ جوایز — CRUD روی API موجود rewards/admin.
// فرم شرطی: فقط فیلدهای مرتبط با نوع جایزه نمایش داده می‌شود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/games_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

class RewardsAdminView extends StatefulWidget {
  const RewardsAdminView({super.key});

  @override
  State<RewardsAdminView> createState() => _RewardsAdminViewState();
}

class _RewardsAdminViewState extends State<RewardsAdminView> {
  final _api = GamesAdminService();
  List<RewardDefinitionModel> _rows = const [];
  bool _loading = true;
  String _error = '';
  bool _forbidden = false;
  int _page = 1;
  int _pages = 1;
  int _count = 0;
  String _type = '';

  static const _types = <(String, String)>[
    ('', 'همه انواع'),
    ('DISCOUNT', 'کوپن تخفیف'),
    ('WALLET_CREDIT', 'شارژ کیف پول'),
    ('COURSE', 'دوره رایگان'),
    ('SUBSCRIPTION', 'اشتراک'),
    ('ADDON', 'افزودنی'),
    ('POINTS', 'امتیاز'),
    ('FREE_SPIN', 'شانس مجدد'),
    ('PHYSICAL', 'جایزه فیزیکی'),
    ('NOTHING', 'بدون جایزه'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
      _forbidden = false;
    });
    try {
      final page = await _api.listRewards(
        page: _page,
        rewardType: _type.isEmpty ? null : _type,
      );
      if (!mounted) return;
      setState(() {
        _rows = page.results;
        _pages = page.totalPages;
        _count = page.count;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final forbidden = e is CommerceApiException && e.statusCode == 403;
      setState(() {
        _loading = false;
        _forbidden = forbidden;
        _error = forbidden
            ? 'دسترسی این بخش برای نقش شما فعال نیست.'
            : (e is CommerceApiException ? e.message : 'خطا در دریافت جوایز');
      });
    }
  }

  Future<void> _create() async {
    final ok = await showRewardFormDialog(context);
    if (ok == true && mounted) _load();
  }

  Future<void> _edit(RewardDefinitionModel m) async {
    final ok = await showRewardFormDialog(context, existing: m);
    if (ok == true && mounted) _load();
  }

  Future<void> _toggle(RewardDefinitionModel m) async {
    final activate = !m.isActive;
    final r = await showAdminConfirm(
      context,
      title: activate ? 'فعال‌سازی جایزه' : 'غیرفعال‌سازی جایزه',
      message: 'جایزه «${m.title}» ${activate ? 'فعال' : 'غیرفعال'} شود؟',
      confirmLabel: activate ? 'فعال کن' : 'غیرفعال',
      danger: !activate,
    );
    if (!r.confirmed) return;
    try {
      await _api.updateReward(m.id, {'is_active': activate});
      if (mounted) _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is CommerceApiException ? e.message : 'خطا در ذخیره',
          ),
        ),
      );
    }
  }

  String _typeLabel(String code) {
    for (final t in _types) {
      if (t.$1 == code) return t.$2;
    }
    return code;
  }

  String _stockLabel(RewardDefinitionModel m) {
    if (m.stockLimit == null) return '∞ / ${NumberHelper.toPersian(m.stockUsed)}';
    final left = (m.stockLimit! - m.stockUsed).clamp(0, 1 << 30);
    return '${NumberHelper.toPersian(left)} باقی از ${NumberHelper.toPersian(m.stockLimit)}';
  }

  @override
  Widget build(BuildContext context) {
    final active = _rows.where((r) => r.isActive).length;
    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'جایزه‌ای در کاتالوگ نیست',
      emptySubtitle: 'اولین جایزه را تعریف کنید تا در بازی‌ها قابل اتصال باشد',
      kpis: [
        AdminKpiData(
          label: 'کل جوایز',
          value: NumberHelper.toPersian(_count),
          icon: Icons.card_giftcard_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال در صفحه',
          value: NumberHelper.toPersian(active),
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminDropdown<String>(
            value: _type,
            width: 200,
            items: _types,
            onChanged: (v) {
              setState(() {
                _type = v ?? '';
                _page = 1;
              });
              _load();
            },
          ),
          if (!_forbidden) AdminButton(label: 'جایزه جدید', onPressed: _create),
        ],
      ),
      child: AdminTableBox(
        page: _page,
        pages: _pages,
        onPage: (p) {
          setState(() => _page = p);
          _load();
        },
        columns: const [
          AdminColumn('عنوان', flex: 3),
          AdminColumn('کد', flex: 2),
          AdminColumn('نوع', flex: 2),
          AdminColumn('مقدار', flex: 2),
          AdminColumn('موجودی', flex: 3),
          AdminColumn('وضعیت', flex: 1),
          AdminColumn('عملیات', flex: 2),
        ],
        rows: [
          for (final m in _rows)
            AdminRowData(
              onTap: () => _edit(m),
              mobile: [
                AdminMobileField('عنوان', m.title),
                AdminMobileField('نوع', _typeLabel(m.rewardType)),
                AdminMobileField('موجودی', _stockLabel(m)),
              ],
              cells: [
                Text(m.title, style: adminCellStyle(bold: true)),
                Text(m.code, style: adminCellStyle()),
                Text(_typeLabel(m.rewardType), style: adminCellStyle()),
                Text(
                  m.rewardValue == null
                      ? '—'
                      : NumberHelper.toPersian(m.rewardValue),
                  style: adminCellStyle(),
                ),
                Text(_stockLabel(m), style: adminCellStyle()),
                Text(m.isActive ? 'فعال' : 'خاموش'),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AdminRowActionIcon(
                      icon: Icons.edit_outlined,
                      tooltip: 'ویرایش',
                      onTap: () => _edit(m),
                    ),
                    AdminRowActionIcon(
                      icon: m.isActive
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      tooltip: m.isActive ? 'غیرفعال' : 'فعال',
                      isDelete: m.isActive,
                      onTap: () => _toggle(m),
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

// ---------------------------------------------------------------------------
// فرم جایزه — فیلدهای شرطی بر اساس نوع
// ---------------------------------------------------------------------------

Future<bool?> showRewardFormDialog(
  BuildContext context, {
  RewardDefinitionModel? existing,
}) {
  final formKey = GlobalKey<_RewardFormState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: existing == null ? 'جایزه جدید' : 'ویرایش جایزه',
    icon: Icons.card_giftcard_outlined,
    width: 640,
    height: 680,
    body: _RewardForm(key: formKey, busy: busy, existing: existing),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ذخیره',
        onPressed: () => formKey.currentState?.save(),
      ),
    ],
  ).whenComplete(busy.dispose);
}

class _RewardForm extends StatefulWidget {
  const _RewardForm({
    super.key,
    required this.busy,
    this.existing,
  });

  final ValueNotifier<bool> busy;
  final RewardDefinitionModel? existing;

  @override
  State<_RewardForm> createState() => _RewardFormState();
}

class _RewardFormState extends State<_RewardForm> {
  final _api = GamesAdminService();
  late final TextEditingController _code;
  late final TextEditingController _title;
  late final TextEditingController _desc;
  late final TextEditingController _value;
  late final TextEditingController _refId;
  late final TextEditingController _stock;
  late final TextEditingController _perCustomer;
  String _type = 'WALLET_CREDIT';
  bool _active = true;
  String _err = '';
  bool _dirty = false;

  static const _typeOpts = <(String, String)>[
    ('DISCOUNT', 'کوپن تخفیف'),
    ('WALLET_CREDIT', 'شارژ کیف پول'),
    ('COURSE', 'دوره رایگان'),
    ('SUBSCRIPTION', 'اشتراک'),
    ('ADDON', 'افزودنی'),
    ('POINTS', 'امتیاز'),
    ('FREE_SPIN', 'شانس مجدد'),
    ('PHYSICAL', 'جایزه فیزیکی'),
    ('NOTHING', 'بدون جایزه'),
  ];

  bool get _needsAmount =>
      _type == 'DISCOUNT' ||
      _type == 'WALLET_CREDIT' ||
      _type == 'POINTS' ||
      _type == 'FREE_SPIN';

  bool get _needsRef =>
      _type == 'COURSE' || _type == 'SUBSCRIPTION' || _type == 'ADDON';

  String get _amountLabel => switch (_type) {
        'DISCOUNT' => 'درصد یا مبلغ تخفیف',
        'WALLET_CREDIT' => 'مبلغ (تومان)',
        'POINTS' => 'تعداد امتیاز',
        'FREE_SPIN' => 'تعداد شانس',
        _ => 'مقدار',
      };

  String get _typeHint => switch (_type) {
        'DISCOUNT' =>
          'تا ۱۰۰ = درصد؛ بیشتر از ۱۰۰ = مبلغ ثابت تومان. سقف و شرایط دقیق در payload قابل گسترش است.',
        'WALLET_CREDIT' => 'مبلغ واقعاً به کیف پول مشتری واریز می‌شود.',
        'COURSE' => 'شناسه دوره واقعی سیستم را وارد کنید.',
        'SUBSCRIPTION' || 'ADDON' => 'شناسه پلن اشتراک/افزودنی را وارد کنید.',
        'FREE_SPIN' => 'شانس بازی واقعی به مشتری اعطا می‌شود.',
        'PHYSICAL' => 'تحویل دستی؛ وضعیت «در انتظار تحویل» ثبت می‌شود.',
        'NOTHING' => 'بدون اهدای جایزه — مناسب قطاع خالی.',
        _ => '',
      };

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _code = TextEditingController(text: e?.code ?? '');
    _title = TextEditingController(text: e?.title ?? '');
    _desc = TextEditingController(text: e?.description ?? '');
    _value = TextEditingController(
      text: e?.rewardValue?.toString() ?? '',
    );
    _refId = TextEditingController(
      text: e?.rewardReferenceId?.toString() ?? '',
    );
    _stock = TextEditingController(
      text: e?.stockLimit?.toString() ?? '',
    );
    _perCustomer = TextEditingController(
      text: e?.perCustomerLimit?.toString() ?? '',
    );
    _type = e?.rewardType.isNotEmpty == true ? e!.rewardType : 'WALLET_CREDIT';
    _active = e?.isActive ?? true;
    for (final c in [_code, _title, _desc, _value, _refId, _stock, _perCustomer]) {
      c.addListener(() => _dirty = true);
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _title.dispose();
    _desc.dispose();
    _value.dispose();
    _refId.dispose();
    _stock.dispose();
    _perCustomer.dispose();
    super.dispose();
  }

  String? _validate() {
    if (_code.text.trim().isEmpty || _title.text.trim().isEmpty) {
      return 'کد و عنوان الزامی است';
    }
    if (_needsAmount && int.tryParse(_value.text.trim()) == null) {
      return '«$_amountLabel» را وارد کنید';
    }
    if (_needsRef && int.tryParse(_refId.text.trim()) == null) {
      return 'شناسه مرجع (دوره/پلن) را وارد کنید';
    }
    return null;
  }

  Future<void> save() async {
    if (widget.busy.value) return;
    final err = _validate();
    if (err != null) {
      setState(() => _err = err);
      return;
    }
    widget.busy.value = true;
    setState(() => _err = '');
    final payload = <String, dynamic>{
      'code': _code.text.trim(),
      'title': _title.text.trim(),
      'description': _desc.text.trim(),
      'reward_type': _type,
      'reward_value': _needsAmount ? int.tryParse(_value.text.trim()) : null,
      'reward_reference_id':
          _needsRef ? int.tryParse(_refId.text.trim()) : null,
      'stock_limit': int.tryParse(_stock.text.trim()),
      'per_customer_limit': int.tryParse(_perCustomer.text.trim()),
      'is_active': _active,
    };
    try {
      final e = widget.existing;
      if (e == null) {
        await _api.createReward(payload);
      } else {
        await _api.updateReward(e.id, payload);
      }
      if (!mounted) return;
      _dirty = false;
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e is CommerceApiException ? e.message : 'خطا در ذخیره جایزه';
      });
    } finally {
      widget.busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(4),
      children: [
        if (_err.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AdminTokens.redPale,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _err,
              style: AdminText.ts(
                AdminText.field,
                FontWeight.w600,
                AdminTokens.red,
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        KitTextField(
          controller: _code,
          label: 'کد',
          icon: Icons.vpn_key_outlined,
          required: true,
          ltr: true,
          hint: 'مثلاً REWARD_WALLET_10K',
        ),
        const SizedBox(height: 10),
        KitTextField(
          controller: _title,
          label: 'عنوان',
          icon: Icons.text_fields_rounded,
          required: true,
        ),
        const SizedBox(height: 10),
        KitTextField(
          controller: _desc,
          label: 'توضیحات',
          icon: Icons.notes_rounded,
          maxLines: 2,
        ),
        const SizedBox(height: 10),
        const KitFieldLabel('نوع جایزه'),
        const SizedBox(height: 6),
        AdminDropdown<String>(
          value: _type,
          items: _typeOpts,
          onChanged: (v) {
            if (v == null) return;
            setState(() {
              _type = v;
              _dirty = true;
              if (!_needsAmount) _value.clear();
              if (!_needsRef) _refId.clear();
            });
          },
        ),
        if (_typeHint.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            _typeHint,
            style: AdminText.ts(
              AdminText.caption,
              FontWeight.w500,
              AdminTokens.muted,
            ),
          ),
        ],
        if (_needsAmount) ...[
          const SizedBox(height: 10),
          KitTextField(
            controller: _value,
            label: _amountLabel,
            icon: Icons.numbers_rounded,
            keyboardType: TextInputType.number,
            required: true,
          ),
        ],
        if (_needsRef) ...[
          const SizedBox(height: 10),
          KitTextField(
            controller: _refId,
            label: 'شناسه مرجع (دوره/پلن)',
            icon: Icons.link_rounded,
            keyboardType: TextInputType.number,
            required: true,
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: KitTextField(
                controller: _stock,
                label: 'سقف موجودی کل',
                icon: Icons.inventory_2_outlined,
                keyboardType: TextInputType.number,
                hint: 'خالی = نامحدود',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KitTextField(
                controller: _perCustomer,
                label: 'سقف هر مشتری',
                icon: Icons.person_outline_rounded,
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            'فعال',
            style: AdminText.ts(
              AdminText.field,
              FontWeight.w600,
              AdminTokens.ink,
            ),
          ),
          value: _active,
          onChanged: (v) => setState(() {
            _active = v;
            _dirty = true;
          }),
        ),
        if (widget.existing != null) ...[
          Text(
            'مصرف‌شده: ${NumberHelper.toPersian(widget.existing!.stockUsed)}'
            '${widget.existing!.stockLimit == null ? '' : ' از ${NumberHelper.toPersian(widget.existing!.stockLimit)}'}',
            style: AdminText.ts(
              AdminText.caption,
              FontWeight.w600,
              AdminTokens.muted,
            ),
          ),
        ],
        if (_dirty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'تغییرات ذخیره‌نشده — با «ذخیره» ثبت کنید.',
              style: AdminText.ts(
                AdminText.caption,
                FontWeight.w600,
                AdminTokens.orange,
              ),
            ),
          ),
      ],
    );
  }
}
