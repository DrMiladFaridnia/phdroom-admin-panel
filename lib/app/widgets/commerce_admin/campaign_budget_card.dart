// lib/app/widgets/commerce_admin/campaign_budget_card.dart
// صاحب بودجه و بلوک ریالی کمپین/گردونه. اعداد فقط از سرور خوانده می‌شوند؛
// این‌جا فقط جمع و تفریق می‌شود تا کسری پیش از ذخیره معلوم شود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wallet_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

/// دامنهٔ تأمین مالی — `kind` همان `center`/`region` بک‌اند است.
class FundingOwnerPick {
  const FundingOwnerPick(this.kind, this.id, this.label);

  final String kind;
  final int id;
  final String label;

  String get key => '$kind:$id';

  static FundingOwnerPick? parse(String? key) {
    if (key == null) return null;
    final parts = key.split(':');
    if (parts.length != 2) return null;
    final id = int.tryParse(parts[1]);
    if (id == null || (parts[0] != 'center' && parts[0] != 'region')) {
      return null;
    }
    return FundingOwnerPick(parts[0], id, '');
  }
}

/// انتخابگر صاحب بودجه — دامنه‌ها از `targets` سرویس کیف‌پول می‌آیند، پس
/// دقیقاً همان فهرستی است که شارژ شدن را می‌پذیرد.
class FundingOwnerField extends StatefulWidget {
  const FundingOwnerField({
    super.key,
    this.initial,
    this.label = 'کیف‌پول تأمین مالی',
    this.onChanged,
  });

  final FundingOwnerPick? initial;
  final String label;

  /// دامنهٔ انتخابی به‌همراه موجودی قابل استفاده‌اش (null تا زمانی که
  /// معلوم نشده باشد) — کارت بودجه همین عدد را پیش از ذخیره نشان می‌دهد.
  final void Function(FundingOwnerPick? pick, int? available)? onChanged;

  @override
  State<FundingOwnerField> createState() => FundingOwnerFieldState();
}

class FundingOwnerFieldState extends State<FundingOwnerField> {
  final _service = WalletAdminService();

  List<WalletScopeTarget> _targets = const [];
  WalletModel? _wallet;
  bool _loading = false;
  String? _selected;

  FundingOwnerPick? get picked {
    if (_selected == null) return null;
    for (final t in _targets) {
      if ('${t.kind}:${t.id}' == _selected) {
        return FundingOwnerPick(t.kind, t.id ?? 0, t.label);
      }
    }
    return FundingOwnerPick.parse(_selected);
  }

  /// موجودی قابل استفادهٔ دامنهٔ انتخاب‌شده — null یعنی هنوز معلوم نیست.
  int? get available => _wallet?.availableBalance;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    _selected = i?.key;
    _loading = i != null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load();
      if (i != null) _probe(i);
    });
  }

  Future<void> _load() async {
    try {
      final scope = await _service.scope(mode: 'me');
      if (!mounted) return;
      setState(() {
        _targets = scope.targets
            .where((t) => t.kind != 'me' && t.id != null)
            .toList(growable: false);
      });
    } catch (_) {
      // دامنه‌ها اختیاری‌اند؛ نبودشان فقط یعنی فهرست خالی
    }
  }

  Future<void> _probe(FundingOwnerPick pick) async {
    setState(() => _loading = true);
    try {
      final scope = pick.kind == 'center'
          ? await _service.scope(mode: 'center', centerId: pick.id)
          : await _service.scope(mode: 'region', regionId: pick.id);
      if (!mounted) return;
      setState(() {
        _wallet = scope.wallet;
        _loading = false;
      });
    } catch (_) {
      // کیف‌پول این دامنه هنوز ساخته نشده — بعد از اولین بلوک ساخته می‌شود
      if (!mounted) return;
      setState(() {
        _wallet = null;
        _loading = false;
      });
    }
    widget.onChanged?.call(pick, _wallet?.availableBalance);
  }

  void _select(String? key) {
    setState(() {
      _selected = key;
      _wallet = null;
    });
    final p = picked;
    widget.onChanged?.call(p, null);
    if (p != null) _probe(p);
  }

  /// گزینه‌های درراپ — دامنه‌های مجاز بعلاوهٔ دامنهٔ ذخیره‌شدهٔ فعلی اگر
  /// هنوز کیف‌پولی ندارد و در `targets` نیست.
  List<(String, String)> get _items {
    final keys = <String>{};
    final items = <(String, String)>[];
    for (final t in _targets) {
      final k = '${t.kind}:${t.id}';
      if (keys.add(k)) {
        items.add((
          k,
          '${t.kind == 'region' ? 'موسسه' : 'مرکز'} · ${t.label}',
        ));
      }
    }
    final i = widget.initial;
    if (i != null && keys.add(i.key)) {
      items.insert(
        0,
        (i.key, '${i.kind == 'region' ? 'موسسه' : 'مرکز'} · ${i.label}'),
      );
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel(widget.label),
        const SizedBox(height: 6),
        Container(
          height: DialogKit.inputHeightSm,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
            border: Border.all(color: DialogKit.inputBorder),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: items.isEmpty
              ? const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'هیچ مرکز یا موسسه‌ای با کیف‌پول در دسترس نیست',
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 12.5,
                      color: DialogKit.muted,
                    ),
                  ),
                )
              : DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: items.any((e) => e.$1 == _selected)
                        ? _selected
                        : null,
                    hint: const Text(
                      'بدون کیف‌پول سازمانی (بدون بودجهٔ ریالی)',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 13,
                        color: DialogKit.muted,
                      ),
                    ),
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: DialogKit.labelDark,
                    ),
                    items: [
                      for (final (key, label) in items)
                        DropdownMenuItem(value: key, child: Text(label)),
                    ],
                    onChanged: _select,
                  ),
                ),
        ),
        if (_selected != null) _balanceLine(),
      ],
    );
  }

  Widget _balanceLine() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.only(top: 6),
        child: Text(
          'خواندن موجودی…',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12,
            color: DialogKit.muted,
          ),
        ),
      );
    }
    final w = _wallet;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        w == null
            ? 'این دامنه هنوز کیف‌پول ندارد؛ با اولین بلوک ساخته می‌شود.'
            : 'موجودی قابل استفاده: ${CommerceFormat.money(w.availableBalance)}'
                  ' · قفل‌شده روی دامنه: ${CommerceFormat.money(w.blockedAmount)}',
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 12,
          color: w == null ? DialogKit.muted : DialogKit.labelMuted,
        ),
      ),
    );
  }
}

/// کارت بلوک بودجه — صاحب پول، مورد نیاز، قفل‌شده، موجودی و کسری.
class CampaignBudgetCard extends StatelessWidget {
  const CampaignBudgetCard({
    super.key,
    required this.budget,
    this.planned,
    this.ownerLabelOverride,
    this.availableOverride,
    this.title = 'بلوک بودجه',
  });

  final BudgetBlockModel budget;

  /// مبلغی که فرم تازه اعلام کرده (بودجهٔ تایپ‌شده یا ریسک قطعه‌ها)؛
  /// null یعنی همان `budget.owed` سرور.
  final int? planned;

  /// نام دامنه‌ای که کاربر هنوز ذخیره نکرده است.
  final String? ownerLabelOverride;

  /// موجودی قابل استفادهٔ دامنهٔ انتخاب‌شده در فرم (پیش از ذخیره).
  final int? availableOverride;

  final String title;

  int get _required => planned ?? budget.owed;

  /// چیزی که همین حالا باید بلوک شود تا پوشش کامل باشد.
  int get _toBlock {
    final need = _required > budget.held ? _required : budget.held;
    return need - budget.held;
  }

  int? get _available => availableOverride ?? budget.ownerAvailable;

  /// کسری نسبت به موجودی قابل استفاده — null یعنی موجودی معلوم نیست.
  int? get _shortfall {
    final a = _available;
    if (a == null) return null;
    return _toBlock > a ? _toBlock - a : 0;
  }

  bool get _needsOwner => _required > 0;

  /// دامنهٔ ذخیره‌شده یا دامنه‌ای که کاربر تازه در فرم انتخاب کرده است.
  bool get hasOwner => budget.hasOwner || (ownerLabelOverride ?? '').isNotEmpty;

  String get _ownerText {
    final override = ownerLabelOverride;
    if (override != null && override.isNotEmpty) return override;
    if (!budget.hasOwner) return 'انتخاب نشده';
    final label = budget.ownerLabel;
    return label.isEmpty ? budget.ownerName : '$label · ${budget.ownerName}';
  }

  @override
  Widget build(BuildContext context) {
    final short = _shortfall;
    final blocked = _toBlock <= 0;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: DialogKit.noticeBg,
        borderRadius: BorderRadius.circular(DialogKit.cardRadius),
        border: Border.all(color: DialogKit.noticeBorder),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                size: 16,
                color: DialogKit.noticeText,
              ),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: DialogKit.noticeText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _row(
            'صاحب پول',
            _ownerText,
            danger: _needsOwner && !hasOwner,
          ),
          _row('مورد نیاز', CommerceFormat.money(_required)),
          _row('قفل‌شده', CommerceFormat.money(budget.held)),
          if (budget.ownerBalance != null)
            _row('موجودی', CommerceFormat.money(budget.ownerBalance)),
          if (_available != null)
            _row('قابل استفاده', CommerceFormat.money(_available)),
          const SizedBox(height: 4),
          Text(
            _summary(blocked, short),
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12,
              height: 1.6,
              color: short != null && short > 0
                  ? DialogKit.required
                  : DialogKit.labelMuted,
            ),
          ),
        ],
      ),
    );
  }

  String _summary(bool blocked, int? short) {
    if (_needsOwner && !hasOwner) {
      return 'برای بودجهٔ ریالی، مرکز یا موسسهٔ تأمین مالی را انتخاب کنید.';
    }
    if (blocked) {
      return _required <= 0
          ? 'بودجهٔ ریالی ندارد، پس چیزی بلوک نمی‌شود.'
          : 'پوشش کامل است؛ بلوک تازه‌ای لازم نیست.';
    }
    final hold =
        'پس از ذخیره، ${CommerceFormat.money(_toBlock)} روی کیف‌پول «$_ownerText» بلوک می‌شود و تا مصرف یا پایان کمپین قفل می‌ماند.';
    if (short != null && short > 0) {
      return '$hold کسری: ${CommerceFormat.money(short)}.';
    }
    return hold;
  }

  Widget _row(String label, String value, {bool danger = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: danger ? DialogKit.required : DialogKit.labelDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
