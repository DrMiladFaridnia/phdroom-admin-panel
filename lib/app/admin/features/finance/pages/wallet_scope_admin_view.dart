// lib/app/pages/finance/wallet_scope_admin_view.dart
//
// «کیف‌پول من و سازمان» — یک صفحه با سه دامنه: کیف‌پول خودِ ادمین،
// کیف‌پول مرکز و کیف‌پول منطقه.
//
// §135: هر سه دامنه همان صفحهٔ «کیف پول من» را رندر می‌کنند — نه جدول،
// نه کارت‌های خلاصه، نه چیدمان تازه. فقط نوار بالای صفحه عوض می‌شود.
// §52/§53: هیچ تصمیم دسترسی‌ای اینجا گرفته نمی‌شود — فهرست دامنه‌ها
// (`targets`) را بک‌اند می‌فرستد و UI یکی را انتخاب می‌کند.
// §51: دامنهٔ سازمانی مسیر دادهٔ دومی نمی‌سازد؛ همان `WalletProvider` و
// `SubscriptionProvider` با سرویسِ آن دامنه تغذیه می‌شوند (و دیالوگ شارژ
//ِ همان صفحه، مقصدش را از همان provider می‌گیرد).
// §78–§83/#25: «تعدیل» در این صفحه نیست — موجودی سازمان با پرداخت واقعی
// شارژ می‌شود؛ تعدیل دستی فقط در صفحهٔ «کیف‌پول‌ها» و فقط با اجازهٔ سرور.

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/commerce/customer_commerce_providers.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wallet_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_states/mobile_states.dart';
import 'package:smart_admin_app/shared/my_wallet_responsive_view/pages/my_wallet_responsive_view.dart';

// ============================================================
// 📌 دامنه‌ها — برچسبِ نوع، نه نام پیش‌فرض بک‌اند
// ============================================================

const Map<String, String> _kindCaption = {
  'me': 'کیف‌پول من',
  'center': 'کیف‌پول مرکز',
  'region': 'کیف‌پول موسسه',
};

const List<String> _kindOrder = ['me', 'center', 'region'];

IconData _kindIcon(String kind) => switch (kind) {
      'center' => IconsaxPlusLinear.building,
      'region' => IconsaxPlusLinear.global,
      _ => IconsaxPlusLinear.wallet,
    };

/// دامنهٔ سازمانیِ انتخاب‌شده — همان چیزی که providerهای زیرساز می‌خورند.
class _Domain {
  const _Domain(this.kind, this.id, this.label);

  final String kind;
  final int id;
  final String label;
}

// ============================================================
// 📌 صفحه
// ============================================================

class WalletScopeAdminView extends StatefulWidget {
  const WalletScopeAdminView({super.key});

  @override
  State<WalletScopeAdminView> createState() => _WalletScopeAdminViewState();
}

class _WalletScopeAdminViewState extends State<WalletScopeAdminView> {
  final WalletAdminService _service = WalletAdminService();

  WalletScopeModel? _scope;
  String _mode = 'me';
  int? _targetId;
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<WalletScopeTarget> _targetsOf(String kind) => [
        for (final t in _scope?.targets ?? const <WalletScopeTarget>[])
          if (t.kind == kind) t,
      ];

  /// دامنه‌هایی که سرور مجاز دانسته، به ترتیب ثابت من ← مرکز ← منطقه.
  List<String> get _kinds {
    final present = {for (final t in _scope?.targets ?? const []) t.kind};
    return [
      for (final k in _kindOrder)
        if (present.contains(k)) k,
    ];
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final s = await _service.scope(
        mode: _mode,
        centerId: _mode == 'center' ? _targetId : null,
        regionId: _mode == 'region' ? _targetId : null,
      );
      if (!mounted) return;
      setState(() {
        _scope = s;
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

  void _openKind(String kind) {
    if (kind == _mode) return;
    final first = _targetsOf(kind).firstOrNull;
    setState(() {
      _mode = kind;
      _targetId = first?.id;
    });
    _load();
  }

  void _openTarget(int? id) {
    if (id == null || id == _targetId) return;
    setState(() => _targetId = id);
    _load();
  }

  /// دامنهٔ سازمانیِ فعلی؛ null یعنی تب «من» — که همان providerهای
  /// سراسری را می‌خواند و هیچ چیزی در این صفحه جایگزینش نمی‌شود.
  _Domain? get _org {
    if (_mode == 'me') return null;
    final targets = _targetsOf(_mode);
    final chosen =
        targets.where((t) => t.id == _targetId).firstOrNull ??
            (targets.isEmpty ? null : targets.first);
    final id = chosen?.id;
    if (chosen == null || id == null) return null;
    return _Domain(chosen.kind, id, chosen.label);
  }

  /// همان صفحهٔ «کیف پول من»، با دادهٔ دامنهٔ انتخابی (§135).
  ///
  /// کلید روی دامنه لازم است: `create:` فقط وقتی اجرا می‌شود که زیردرخت
  /// نو شود، وگرنه سوییچ مرکز/منطقه همان کیف‌پول قبلی را نگه می‌دارد.
  Widget _wallet() {
    final org = _org;
    if (org == null) return const MyWalletResponsiveView();
    return MultiProvider(
      key: ValueKey('${org.kind}:${org.id}'),
      providers: [
        ChangeNotifierProvider<WalletProvider>(
          create: (_) => WalletProvider(
            service: OrgWalletService(mode: org.kind, ownerId: org.id),
            targetLabel: org.label,
          ),
        ),
        ChangeNotifierProvider<SubscriptionProvider>(
          create: (_) => SubscriptionProvider(
            service: OrgSubscriptionService(mode: org.kind, ownerId: org.id),
          ),
        ),
      ],
      child: const MyWalletResponsiveView(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bar = _ScopeBar(
      kinds: _kinds,
      mode: _mode,
      targets: _targetsOf(_mode),
      targetId: _org?.id,
      onSelectKind: _openKind,
      onSelectTarget: _openTarget,
      onRefresh: _load,
    );
    final Widget body;
    if (_error.isNotEmpty) {
      body = Center(
        child: MobileErrorState(message: _error, onRetry: _load),
      );
    } else if (_loading && _scope == null) {
      body = const Center(
        child: MobileLoadingState(message: 'در حال دریافت دامنه‌ها…'),
      );
    } else {
      body = _wallet();
    }
    return Column(
      children: [bar, Expanded(child: body)],
    );
  }
}

// ============================================================
// 🧩 نوار دامنه — سوییچ، انتخاب مقصد و نوسازی روی همان صفحهٔ ولت
// ============================================================

class _ScopeBar extends StatelessWidget {
  const _ScopeBar({
    required this.kinds,
    required this.mode,
    required this.targets,
    required this.targetId,
    required this.onSelectKind,
    required this.onSelectTarget,
    required this.onRefresh,
  });

  final List<String> kinds;
  final String mode;
  final List<WalletScopeTarget> targets;
  final int? targetId;
  final ValueChanged<String> onSelectKind;
  final ValueChanged<int?> onSelectTarget;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AdminTokens.card,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AdminTokens.border)),
        ),
        child: LayoutBuilder(
          builder: (context, c) => AdminFilterBar(
            narrow: c.maxWidth < AdminTokens.filterWrapBreakpoint,
            children: [
              _ScopeSwitch(
                kinds: kinds,
                mode: mode,
                onSelect: onSelectKind,
              ),
              if (targets.length > 1)
                SizedBox(
                  width: 210,
                  child: AdminDropdown<int>(
                    value: targetId,
                    items: [
                      for (final t in targets)
                        if (t.id != null) (t.id!, t.label),
                    ],
                    onChanged: onSelectTarget,
                  ),
                ),
              AdminButton(
                label: 'نوسازی',
                icon: Icons.refresh_rounded,
                kind: AdminButtonKind.ghost,
                onPressed: onRefresh,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🧩 سوییچ دامنه — یک دکمه، یا تب وقتی سرور دامنهٔ بیشتری داد
// ============================================================

class _ScopeSwitch extends StatelessWidget {
  const _ScopeSwitch({
    required this.kinds,
    required this.mode,
    required this.onSelect,
  });

  final List<String> kinds;
  final String mode;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final active = kinds.contains(mode) ? mode : 'me';
    if (kinds.length < 2) {
      return AdminButton(
        label: _kindCaption[active] ?? _kindCaption['me']!,
        icon: _kindIcon(active),
        kind: AdminButtonKind.primary,
        onPressed: null,
      );
    }
    return SegmentedButton<String>(
      showSelectedIcon: false,
      segments: [
        for (final k in kinds)
          ButtonSegment(
            value: k,
            label: Text(_kindCaption[k] ?? k),
            icon: Icon(_kindIcon(k), size: 16),
          ),
      ],
      selected: {active},
      onSelectionChanged: (s) => onSelect(s.first),
    );
  }
}
