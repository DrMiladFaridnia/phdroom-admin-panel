// lib/app/pages/customer/wheel/finance_settings_view.dart
//
// 🎯 SCREEN 01 — «تنظیمات مالی» (دسکتاپ RTL — اسپک 1536×1024)
//
// 📌 این صفحه داخل ShellRoute ثبت می‌شود؛ هدر و سایدبار اصلی سیستم
//    توسط ShellRouteWrapper ساخته می‌شوند (هم‌تراز role_list / wallets).
//
// ساختار:
//   ۱) هدر صفحه (عنوان + Breadcrumb + توضیح + دکمه بازگشت)
//   ۲) گرید دو ستونه: راست ۳۶٪ / چپ ۶۴٪
//   ۳) کارت‌های سفارش‌ها، درگاه‌ها، کیف پول، اشتراک‌ها، بازگشت وجه
//   ۴) کارت هشدار حساسیت + کارت راهنما
//   ۵) دیالوگ شناور «تأیید ذخیره تغییرات» (بدون Overlay تیره) پایین-مرکز

// 🐦 Flutter imports:
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/app/widgets/widgets.dart';

// ============================================================
// 📐 پالت اسپک
// ============================================================

abstract class _S {
  static const navy = Color(0xFF10265A);
  static const secondary = Color(0xFF627393);
  static const muted = Color(0xFF8C98AD);
  static const primary = Color(0xFF1167F5);
  static const primaryDeep = Color(0xFF0F5AD6);
  static const success = Color(0xFF079B70);
  static const successSoft = Color(0xFFDFF7ED);
  static const danger = Color(0xFFEF3D52);
  static const orange = Color(0xFFFF8A00);
  static const orangeDeep = Color(0xFFF07800);
  static const orangeSoft = Color(0xFFFFF2DD);
  static const purple = Color(0xFF7440E8);
  static const purpleSoft = Color(0xFFF2E9FF);
  static const teal = Color(0xFF0DA4B0);
  static const cartPink = Color(0xFFE72957);
  static const cartPinkSoft = Color(0xFFFFE8EE);
  static const border = Color(0xFFDDE6F1);
  static const tableHeader = Color(0xFFEDF4FD);
  static const noticeBlueBg = Color(0xFFEEF5FF);
  static const noticeBlueBd = Color(0xFFD7E6FF);
  static const noticeBlueTx = Color(0xFF2860C5);
  static const cardShadow = BoxShadow(
    color: Color(0x0B192D4B),
    blurRadius: 18,
    offset: Offset(0, 5),
  );
}

String fa(Object v) => v
    .toString()
    .replaceAll('0', '۰')
    .replaceAll('1', '۱')
    .replaceAll('2', '۲')
    .replaceAll('3', '۳')
    .replaceAll('4', '۴')
    .replaceAll('5', '۵')
    .replaceAll('6', '۶')
    .replaceAll('7', '۷')
    .replaceAll('8', '۸')
    .replaceAll('9', '۹');

TextStyle _t(
  double size,
  Color color, {
  FontWeight w = FontWeight.w500,
  double? h,
}) => TextStyle(
  fontFamily: 'Vazirmatn',
  fontSize: size,
  fontWeight: w,
  color: color,
  height: h,
);

// ============================================================
// 🧩 مدل درگاه پرداخت
// ============================================================

class _Gateway {
  const _Gateway({
    required this.name,
    required this.letter,
    required this.letterColor,
    required this.logoBg,
    required this.masked,
    required this.production,
    required this.lastCheck,
    required this.checkOk,
    required this.initialOn,
  });

  final String name;
  final String letter;
  final Color letterColor;
  final Color logoBg;
  final String masked;
  final bool production;
  final String lastCheck;
  final bool checkOk;
  final bool initialOn;
}

const List<_Gateway> _gateways = [
  _Gateway(
    name: 'زرین‌پال',
    letter: 'Z',
    letterColor: Color(0xFFE9B949),
    logoBg: Color(0xFF17181D),
    masked: '************1234',
    production: true,
    lastCheck: '۱۴۰۴/۰۶/۱۲ ۱۲:۳۰',
    checkOk: true,
    initialOn: true,
  ),
  _Gateway(
    name: 'ملت',
    letter: 'M',
    letterColor: Color(0xFFFFD54F),
    logoBg: Color(0xFFB31E2D),
    masked: '************5678',
    production: true,
    lastCheck: '۱۴۰۴/۰۶/۱۲ ۱۱:۱۵',
    checkOk: true,
    initialOn: true,
  ),
  _Gateway(
    name: 'پارسیان',
    letter: 'P',
    letterColor: Color(0xFFFFFFFF),
    logoBg: Color(0xFFD31024),
    masked: '************9012',
    production: false,
    lastCheck: '۱۴۰۴/۰۶/۱۱ ۲۰:۴۵',
    checkOk: false,
    initialOn: false,
  ),
  _Gateway(
    name: 'آسان پرداخت',
    letter: 'A',
    letterColor: Color(0xFFFFFFFF),
    logoBg: Color(0xFFE23A45),
    masked: '************3456',
    production: true,
    lastCheck: '۱۴۰۴/۰۶/۱۲ ۰۹:۲۰',
    checkOk: true,
    initialOn: true,
  ),
];

// ============================================================
// 📄 صفحه
// ============================================================

class FinanceSettingsView extends StatefulWidget {
  const FinanceSettingsView({super.key});

  @override
  State<FinanceSettingsView> createState() => _FinanceSettingsViewState();
}

class _FinanceSettingsViewState extends State<FinanceSettingsView> {
  // تنظیمات سفارش‌ها
  int _orderValidity = 30;
  String _currency = 'تومان (IRR)';

  // درگاه‌ها
  late final List<bool> _gatewayOn = [for (final g in _gateways) g.initialOn];

  // کیف پول
  final TextEditingController _minCharge = TextEditingController(
    text: '۱۰۰,۰۰۰',
  );
  final TextEditingController _maxCharge = TextEditingController(
    text: '۵۰,۰۰۰,۰۰۰',
  );
  bool _walletInProfile = true;
  bool _needAdminConfirm = false;

  // اشتراک‌ها
  int _gracePeriod = 7;
  bool _autoRenew = true;
  int _renewBehavior = 0; // 0 تعلیق | 1 لغو | 2 هشدار

  // بازگشت وجه
  int _refundWindow = 7;
  final List<bool> _refundable = [true, true, true, false, false];

  bool _confirmDialogOpen = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSettings());
  }

  @override
  void dispose() {
    _minCharge.dispose();
    _maxCharge.dispose();
    super.dispose();
  }

  Map<String, dynamic> _financePayload() => {
        'order_validity_days': _orderValidity,
        'currency': _currency,
        'gateways_on': _gatewayOn,
        'wallet_min': _minCharge.text,
        'wallet_max': _maxCharge.text,
        'wallet_in_profile': _walletInProfile,
        'need_admin_confirm': _needAdminConfirm,
        'grace_period_days': _gracePeriod,
        'auto_renew': _autoRenew,
        'renew_behavior': _renewBehavior,
        'refund_window_days': _refundWindow,
        'refundable': _refundable,
      };

  void _applyFinance(Map<String, dynamic> data) {
    setState(() {
      final days = data['order_validity_days'];
      if (days is int) _orderValidity = days;
      if (days is num) _orderValidity = days.toInt();
      final currency = data['currency'];
      if (currency is String && currency.isNotEmpty) _currency = currency;
      final gates = data['gateways_on'];
      if (gates is List && gates.length == _gatewayOn.length) {
        for (var i = 0; i < gates.length; i++) {
          if (gates[i] is bool) _gatewayOn[i] = gates[i] as bool;
        }
      }
      final minCharge = data['wallet_min'];
      if (minCharge is String && minCharge.isNotEmpty) {
        _minCharge.text = minCharge;
      }
      final maxCharge = data['wallet_max'];
      if (maxCharge is String && maxCharge.isNotEmpty) {
        _maxCharge.text = maxCharge;
      }
      if (data['wallet_in_profile'] is bool) {
        _walletInProfile = data['wallet_in_profile'] as bool;
      }
      if (data['need_admin_confirm'] is bool) {
        _needAdminConfirm = data['need_admin_confirm'] as bool;
      }
      final grace = data['grace_period_days'];
      if (grace is num) _gracePeriod = grace.toInt();
      if (data['auto_renew'] is bool) _autoRenew = data['auto_renew'] as bool;
      final renew = data['renew_behavior'];
      if (renew is num) _renewBehavior = renew.toInt();
      final refund = data['refund_window_days'];
      if (refund is num) _refundWindow = refund.toInt();
      final flags = data['refundable'];
      if (flags is List && flags.length == _refundable.length) {
        for (var i = 0; i < flags.length; i++) {
          if (flags[i] is bool) _refundable[i] = flags[i] as bool;
        }
      }
    });
  }

  Future<void> _loadSettings() async {
    if (!mounted) return;
    final center = Provider.of<CenterProvider>(context, listen: false);
    try {
      final response = await ApiClient().dio.get(
        'api/v1/commerce/settings/',
        queryParameters: {
          'center_id': center.centerId,
          'region_id': center.regionId,
        },
      );
      final body = response.data;
      if (body is Map<String, dynamic> && mounted) {
        _applyFinance(body);
      } else if (body is Map && mounted) {
        _applyFinance(Map<String, dynamic>.from(body));
      }
    } on DioException {
      // صفحه با مقدار پیش‌فرض می‌ماند؛ ذخیره همچنان ممکن است.
    }
  }

  void _openConfirmDialog() => setState(() => _confirmDialogOpen = true);

  Future<void> _saveAndClose() async {
    if (_saving) return;
    setState(() {
      _confirmDialogOpen = false;
      _saving = true;
    });
    final center = Provider.of<CenterProvider>(context, listen: false);
    try {
      await ApiClient().dio.put(
        'api/v1/commerce/settings/',
        queryParameters: {
          'center_id': center.centerId,
          'region_id': center.regionId,
        },
        data: _financePayload(),
      );
      if (!mounted) return;
      ToastService().showSuccessGlobal('تنظیمات مالی ذخیره شد');
    } on DioException {
      if (mounted) {
        ToastService().showErrorGlobal('ذخیرهٔ تنظیمات مالی انجام نشد');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: ShadowContainer(
            showHeader: false,
            contentPadding: EdgeInsets.zero,
            child: Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 60),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Header(
                        onBack: () => context.canPop()
                            ? context.pop()
                            : context.go('/customer-dashboard'),
                        onSave: _openConfirmDialog,
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, c) {
                          final compact = c.maxWidth < 1080;
                          final rightCol = Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _OrdersCard(
                                validity: _orderValidity,
                                currency: _currency,
                                onValidityChanged: (v) =>
                                    setState(() => _orderValidity = v),
                                onCurrencyChanged: (v) {
                                  if (v != null) {
                                    setState(() => _currency = v);
                                  }
                                },
                              ),
                              const SizedBox(height: 16),
                              _RefundPolicyCard(
                                windowDays: _refundWindow,
                                refundable: _refundable,
                                onWindowChanged: (v) =>
                                    setState(() => _refundWindow = v),
                                onToggleItem: (i, v) =>
                                    setState(() => _refundable[i] = v),
                              ),
                              const SizedBox(height: 16),
                              const _GuideCard(),
                            ],
                          );
                          final leftCol = Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _GatewaysCard(
                                on: _gatewayOn,
                                onChanged: (i, v) =>
                                    setState(() => _gatewayOn[i] = v),
                              ),
                              const SizedBox(height: 16),
                              _WalletSettingsCard(
                                minCtrl: _minCharge,
                                maxCtrl: _maxCharge,
                                showInProfile: _walletInProfile,
                                adminConfirm: _needAdminConfirm,
                                onShowInProfile: (v) =>
                                    setState(() => _walletInProfile = v),
                                onAdminConfirm: (v) =>
                                    setState(() => _needAdminConfirm = v),
                              ),
                              const SizedBox(height: 16),
                              _SubscriptionsCard(
                                graceDays: _gracePeriod,
                                autoRenew: _autoRenew,
                                behavior: _renewBehavior,
                                onGraceChanged: (v) =>
                                    setState(() => _gracePeriod = v),
                                onAutoRenew: (v) =>
                                    setState(() => _autoRenew = v),
                                onBehavior: (v) =>
                                    setState(() => _renewBehavior = v),
                              ),
                              const SizedBox(height: 16),
                              const _SensitiveWarningCard(),
                            ],
                          );

                          if (compact) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                rightCol,
                                const SizedBox(height: 16),
                                leftCol,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 36, child: rightCol),
                              const SizedBox(width: 16),
                              Expanded(flex: 64, child: leftCol),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                if (_confirmDialogOpen)
                  PositionedDirectional(
                    bottom: 25,
                    start: 0,
                    end: 0,
                    child: Center(
                      child: _SaveConfirmDialog(
                        onConfirm: _saveAndClose,
                        onCancel: () =>
                            setState(() => _confirmDialogOpen = false),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ۱) هدر صفحه
// ============================================================

class _Header extends StatelessWidget {
  const _Header({required this.onBack, required this.onSave});

  final VoidCallback onBack;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF2FE),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.tune_rounded, size: 30, color: _S.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('تنظیمات', style: _t(12, const Color(0xFF7180A1))),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.keyboard_arrow_left_rounded,
                    size: 15,
                    color: Color(0xFF7180A1),
                  ),
                  const SizedBox(width: 6),
                  Text('تنظیمات مالی', style: _t(12, _S.secondary)),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'تنظیمات مالی',
                style: _t(30, _S.navy, w: FontWeight.w800, h: 1.15),
              ),
              const SizedBox(height: 4),
              Text(
                'مدیریت درگاه‌های پرداخت، سفارش‌ها، کیف پول، اشتراک‌ها و سیاست‌های بازگشت وجه',
                style: _t(13, const Color(0xFF68799A)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _OutlineButton(
          icon: Icons.arrow_forward_rounded,
          label: 'بازگشت',
          onTap: onBack,
        ),
        const SizedBox(width: 10),
        _SolidButton(
          icon: Icons.save_outlined,
          label: 'ذخیره تغییرات',
          onTap: onSave,
        ),
      ],
    );
  }
}

class _OutlineButton extends StatefulWidget {
  const _OutlineButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<_OutlineButton> createState() => _OutlineButtonState();
}

class _OutlineButtonState extends State<_OutlineButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: _hover ? const Color(0xFFECF3FD) : const Color(0xFFF5F8FE),
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(7),
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: const Color(0xFFD5E2F2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.icon, size: 17, color: _S.navy),
                const SizedBox(width: 8),
                Text(widget.label, style: _t(13, _S.navy, w: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SolidButton extends StatefulWidget {
  const _SolidButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.height = 42,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double height;

  @override
  State<_SolidButton> createState() => _SolidButtonState();
}

class _SolidButtonState extends State<_SolidButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Material(
        color: _hover ? _S.primaryDeep : _S.primary,
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(7),
          child: SizedBox(
            height: widget.height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(widget.icon, size: 17, color: Colors.white),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      widget.label,
                      overflow: TextOverflow.ellipsis,
                      style: _t(13, Colors.white, w: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 🧱 پایه کارت
// ============================================================

class _Card extends StatelessWidget {
  const _Card({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _S.border),
        boxShadow: const [_S.cardShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 21, color: iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: _t(17, _S.navy, w: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: _t(12, _S.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: child,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 🧩 کنترل‌های مشترک
// ============================================================

class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _t(13, const Color(0xFF45536E), w: FontWeight.w600)),
        const SizedBox(height: 7),
        child,
      ],
    );
  }
}

class _FieldShell extends StatelessWidget {
  const _FieldShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: context.inputBackground,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: _S.border),
      ),
      child: child,
    );
  }
}

class _SelectField<T> extends StatelessWidget {
  const _SelectField({
    required this.value,
    required this.items,
    required this.onChanged,
    required this.itemLabel,
  });

  final T value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final String Function(T) itemLabel;

  @override
  Widget build(BuildContext context) {
    return _FieldShell(
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          borderRadius: BorderRadius.circular(9),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 19,
            color: _S.secondary,
          ),
          style: _t(13, _S.navy, w: FontWeight.w600),
          items: [
            for (final i in items)
              DropdownMenuItem(
                value: i,
                child: Text(
                  itemLabel(i),
                  style: _t(13, _S.navy, w: FontWeight.w600),
                ),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

/// ورودی مرکب: مقدار + واحد + اسینکر کوچک
class _CompoundNumberField extends StatelessWidget {
  const _CompoundNumberField({
    required this.value,
    required this.unit,
    required this.onChanged,
    this.max = 999,
  });

  final int value;
  final String unit;
  final ValueChanged<int> onChanged;
  final int max;

  @override
  Widget build(BuildContext context) {
    return _FieldShell(
      child: Row(
        children: [
          Expanded(
            child: Text(fa(value), style: _t(14, _S.navy, w: FontWeight.w700)),
          ),
          Text(unit, style: _t(12, _S.muted)),
          const SizedBox(width: 8),
          _MiniStepper(
            onMinus: () => onChanged((value - 1).clamp(1, max)),
            onPlus: () => onChanged((value + 1).clamp(1, max)),
          ),
        ],
      ),
    );
  }
}

class _MiniStepper extends StatelessWidget {
  const _MiniStepper({required this.onMinus, required this.onPlus});

  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _stepBtn(Icons.remove_rounded, onMinus),
        const SizedBox(width: 4),
        _stepBtn(Icons.add_rounded, onPlus),
      ],
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(5),
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: const Color(0xFFEDF3FC),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: _S.border),
        ),
        child: Icon(icon, size: 14, color: _S.navy),
      ),
    );
  }
}

class _ToggleSwitch extends StatelessWidget {
  const _ToggleSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 42,
        height: 24,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value ? _S.success : const Color(0xFFB9C2D0),
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: value ? Alignment.centerLeft : Alignment.centerRight,
        child: Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.text,
    required this.bg,
    required this.border,
    required this.fg,
    required this.iconColor,
  });

  final IconData icon;
  final String text;
  final Color bg;
  final Color border;
  final Color fg;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(width: 9),
          Expanded(child: Text(text, style: _t(12, fg, h: 1.7))),
        ],
      ),
    );
  }
}

Widget _toggleRow({
  required String label,
  required bool value,
  required ValueChanged<bool> onChanged,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: _t(13, const Color(0xFF45536E), w: FontWeight.w500),
          ),
        ),
        _ToggleSwitch(value: value, onChanged: onChanged),
      ],
    ),
  );
}

// ============================================================
// ۳) کارت تنظیمات سفارش‌ها
// ============================================================

class _OrdersCard extends StatelessWidget {
  const _OrdersCard({
    required this.validity,
    required this.currency,
    required this.onValidityChanged,
    required this.onCurrencyChanged,
  });

  final int validity;
  final String currency;
  final ValueChanged<int> onValidityChanged;
  final ValueChanged<String?> onCurrencyChanged;

  @override
  Widget build(BuildContext context) {
    return _Card(
      icon: Icons.shopping_cart_checkout_outlined,
      iconBg: _S.cartPinkSoft,
      iconColor: _S.cartPink,
      title: 'تنظیمات سفارش‌ها',
      subtitle: 'تنظیمات مربوط به فرایند سفارش و پرداخت',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LabeledField(
            label: 'مدت اعتبار سفارش در حالت پرداخت نشده',
            child: _CompoundNumberField(
              value: validity,
              unit: 'دقیقه',
              max: 180,
              onChanged: onValidityChanged,
            ),
          ),
          const SizedBox(height: 14),
          _LabeledField(
            label: 'ارز پیش‌فرض سیستم',
            child: _SelectField<String>(
              value: currency,
              items: const [
                'تومان (IRR)',
                'ریال (IRR)',
                'دلار (USD)',
                'یورو (EUR)',
              ],
              itemLabel: (v) => v,
              onChanged: onCurrencyChanged,
            ),
          ),
          const SizedBox(height: 14),
          const _Notice(
            icon: Icons.info_outline_rounded,
            text: 'پس از اتمام زمان اعتبار، سفارش به صورت خودکار لغو خواهد شد.',
            bg: _S.noticeBlueBg,
            border: _S.noticeBlueBd,
            fg: _S.noticeBlueTx,
            iconColor: _S.primary,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ۴) کارت درگاه‌های پرداخت
// ============================================================

class _GatewaysCard extends StatelessWidget {
  const _GatewaysCard({required this.on, required this.onChanged});

  final List<bool> on;
  final void Function(int index, bool value) onChanged;

  @override
  Widget build(BuildContext context) {
    return _Card(
      icon: Icons.point_of_sale_outlined,
      iconBg: const Color(0xFFE3F7F8),
      iconColor: _S.teal,
      title: 'درگاه‌های پرداخت',
      subtitle: 'مدیریت درگاه‌های پرداخت و تنظیمات اتصال آن‌ها',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: _S.tableHeader,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  SizedBox(width: 150, child: _Th('درگاه')),
                  SizedBox(width: 66, child: _Th('وضعیت')),
                  Expanded(child: _Th('اطلاعات درگاه')),
                  SizedBox(width: 84, child: _Th('محیط')),
                  SizedBox(width: 150, child: _Th('آخرین بررسی')),
                  SizedBox(width: 170, child: _Th('عملیات')),
                ],
              ),
            ),
          ),
          for (int i = 0; i < _gateways.length; i++) ...[
            if (i != 0) const Divider(height: 1, color: Color(0xFFEFF3F9)),
            _GatewayRow(
              data: _gateways[i],
              on: on[i],
              onChanged: (v) => onChanged(i, v),
            ),
          ],
        ],
      ),
    );
  }
}

class _Th extends StatelessWidget {
  const _Th(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: _t(12, const Color(0xFF51617F), w: FontWeight.w700),
    );
  }
}

class _GatewayRow extends StatelessWidget {
  const _GatewayRow({
    required this.data,
    required this.on,
    required this.onChanged,
  });

  final _Gateway data;
  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: data.logoBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    data.letter,
                    style: _t(16, data.letterColor, w: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 9),
                Flexible(
                  child: Text(
                    data.name,
                    overflow: TextOverflow.ellipsis,
                    style: _t(13, _S.navy, w: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 66,
            child: _ToggleSwitch(value: on, onChanged: onChanged),
          ),
          Expanded(child: Text(data.masked, style: _t(12.5, _S.secondary))),
          SizedBox(
            width: 84,
            child: _Badge(
              label: data.production ? 'اصلی' : 'آزمایشی',
              bg: data.production ? _S.successSoft : _S.purpleSoft,
              fg: data.production ? _S.success : _S.purple,
            ),
          ),
          SizedBox(
            width: 150,
            child: Row(
              children: [
                Icon(
                  data.checkOk
                      ? Icons.check_circle_outline_rounded
                      : Icons.cancel_outlined,
                  size: 16,
                  color: data.checkOk ? _S.success : _S.danger,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    data.lastCheck,
                    overflow: TextOverflow.ellipsis,
                    style: _t(11.5, _S.secondary),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 170,
            child: Row(
              children: [
                _TinyButton(
                  label: 'تست اتصال',
                  onTap: () => ToastService().showInfoGlobal(
                    'اتصال به درگاه «${data.name}» تست شد',
                  ),
                ),
                const SizedBox(width: 6),
                _IconBtn(
                  icon: Icons.more_horiz_rounded,
                  onTap: () =>
                      ToastService().showInfoGlobal('گزینه‌های ${data.name}'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: _t(11.5, fg, w: FontWeight.w700)),
    );
  }
}

class _TinyButton extends StatelessWidget {
  const _TinyButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFEEF3FC),
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Text(
            label,
            style: _t(11.5, const Color(0xFF253D7A), w: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _S.border),
        ),
        child: Icon(icon, size: 17, color: _S.secondary),
      ),
    );
  }
}

// ============================================================
// ۵) کارت تنظیمات کیف پول
// ============================================================

class _WalletSettingsCard extends StatelessWidget {
  const _WalletSettingsCard({
    required this.minCtrl,
    required this.maxCtrl,
    required this.showInProfile,
    required this.adminConfirm,
    required this.onShowInProfile,
    required this.onAdminConfirm,
  });

  final TextEditingController minCtrl;
  final TextEditingController maxCtrl;
  final bool showInProfile;
  final bool adminConfirm;
  final ValueChanged<bool> onShowInProfile;
  final ValueChanged<bool> onAdminConfirm;

  @override
  Widget build(BuildContext context) {
    return _Card(
      icon: Icons.account_balance_wallet_outlined,
      iconBg: const Color(0xFFEAF2FE),
      iconColor: _S.primary,
      title: 'تنظیمات کیف پول',
      subtitle: 'محدودیت‌ها و قوانین شارژ کیف پول کاربران',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _LabeledField(
                  label: 'حداقل مبلغ شارژ',
                  child: _moneyField(minCtrl),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _LabeledField(
                  label: 'حداکثر مبلغ شارژ',
                  child: _moneyField(maxCtrl),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _toggleRow(
            label: 'نمایش کیف پول در پروفایل کاربران',
            value: showInProfile,
            onChanged: onShowInProfile,
          ),
          _toggleRow(
            label: 'نیاز به تأیید ادمین برای مبالغ بالا',
            value: adminConfirm,
            onChanged: onAdminConfirm,
          ),
          const SizedBox(height: 8),
          const _Notice(
            icon: Icons.info_outline_rounded,
            text: 'مبالغ بالاتر از حداکثر، نیازمند تأیید دستی ادمین می‌باشد.',
            bg: _S.noticeBlueBg,
            border: _S.noticeBlueBd,
            fg: _S.noticeBlueTx,
            iconColor: _S.primary,
          ),
        ],
      ),
    );
  }

  Widget _moneyField(TextEditingController ctrl) {
    return _FieldShell(
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: ctrl,
              style: _t(13.5, _S.navy, w: FontWeight.w600),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
              ),
            ),
          ),
          Text('تومان', style: _t(12, _S.muted)),
        ],
      ),
    );
  }
}

// ============================================================
// ۶) کارت تنظیمات اشتراک‌ها
// ============================================================

class _SubscriptionsCard extends StatelessWidget {
  const _SubscriptionsCard({
    required this.graceDays,
    required this.autoRenew,
    required this.behavior,
    required this.onGraceChanged,
    required this.onAutoRenew,
    required this.onBehavior,
  });

  final int graceDays;
  final bool autoRenew;
  final int behavior;
  final ValueChanged<int> onGraceChanged;
  final ValueChanged<bool> onAutoRenew;
  final ValueChanged<int> onBehavior;

  @override
  Widget build(BuildContext context) {
    return _Card(
      icon: Icons.workspace_premium_outlined,
      iconBg: _S.orangeSoft,
      iconColor: _S.orange,
      title: 'تنظیمات اشتراک‌ها',
      subtitle: 'تنظیمات مربوط به اشتراک‌ها و تمدید خودکار',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _LabeledField(
                  label: 'دوره تنفس پیش‌فرض',
                  child: _CompoundNumberField(
                    value: graceDays,
                    unit: 'روز',
                    max: 60,
                    onChanged: onGraceChanged,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _ToggleSwitch(value: autoRenew, onChanged: onAutoRenew),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 200),
                  child: Text(
                    'تمدید خودکار اشتراک‌ها به صورت پیش‌فرض',
                    style: _t(12.5, const Color(0xFF45536E)),
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'رفتار در صورت عدم پرداخت تمدید',
            style: _t(13, const Color(0xFF45536E), w: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          _radio(0, 'تعلیق دسترسی (توصیه‌شده)'),
          _radio(1, 'لغو کامل اشتراک'),
          _radio(2, 'اعلام هشدار و مهلت اضافی'),
        ],
      ),
    );
  }

  Widget _radio(int index, String label) {
    final selected = behavior == index;
    return InkWell(
      onTap: () => onBehavior(index),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? _S.primary : const Color(0xFFB9C2D0),
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: _S.primary,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: _t(
                13,
                selected ? _S.navy : const Color(0xFF45536E),
                w: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ۷) کارت سیاست‌های بازگشت وجه
// ============================================================

class _RefundPolicyCard extends StatelessWidget {
  const _RefundPolicyCard({
    required this.windowDays,
    required this.refundable,
    required this.onWindowChanged,
    required this.onToggleItem,
  });

  final int windowDays;
  final List<bool> refundable;
  final ValueChanged<int> onWindowChanged;
  final void Function(int index, bool value) onToggleItem;

  static const List<String> _items = [
    'دوره‌های آموزشی (در صورت عدم مشاهده بیش از ۲۰٪ محتوا)',
    'آزمون‌های شخصیت (تا قبل از شروع آزمون)',
    'اشتراک‌ها (مطابق سیاست لغو)',
    'اعتبار کیف پول (با کسر کارمزد)',
    'سایر محصولات و خدمات',
  ];

  @override
  Widget build(BuildContext context) {
    return _Card(
      icon: Icons.replay_circle_filled_outlined,
      iconBg: _S.successSoft,
      iconColor: _S.success,
      title: 'سیاست‌های بازگشت وجه',
      subtitle: 'تنظیمات و قوانین بازگشت وجه',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LabeledField(
            label: 'حداکثر مدت درخواست بازگشت وجه',
            child: _CompoundNumberField(
              value: windowDays,
              unit: 'روز',
              max: 90,
              onChanged: onWindowChanged,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'موارد قابل بازگشت وجه',
            style: _t(13, const Color(0xFF45536E), w: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          for (int i = 0; i < _items.length; i++)
            InkWell(
              onTap: () => onToggleItem(i, !refundable[i]),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      width: 19,
                      height: 19,
                      margin: const EdgeInsets.only(top: 1),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        color: refundable[i] ? _S.primary : Colors.white,
                        border: Border.all(
                          color: refundable[i]
                              ? _S.primary
                              : const Color(0xFFB9C2D0),
                        ),
                      ),
                      child: refundable[i]
                          ? const Icon(
                              Icons.check_rounded,
                              size: 14,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _items[i],
                        style: _t(12.5, const Color(0xFF45536E), h: 1.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 10),
          const _Notice(
            icon: Icons.warning_amber_rounded,
            text: 'بازگشت وجه به صورت دستی توسط ادمین بررسی و انجام می‌شود.',
            bg: _S.orangeSoft,
            border: Color(0xFFFFDFB3),
            fg: Color(0xFF9A5B00),
            iconColor: _S.orange,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ۸) کارت هشدار تنظیمات حساس
// ============================================================

class _SensitiveWarningCard extends StatelessWidget {
  const _SensitiveWarningCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0xFFFFF0F4), Color(0xFFF4EDFF)],
        ),
        border: Border.all(color: const Color(0xFFF0DCF0)),
        boxShadow: const [_S.cardShadow],
      ),
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _S.purpleSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.shield_outlined,
              size: 23,
              color: _S.purple,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تنظیمات مالی حساس هستند!',
                  style: _t(16, _S.navy, w: FontWeight.w800),
                ),
                const SizedBox(height: 5),
                Text(
                  'تغییر این تنظیمات می‌تواند بر تراکنش کاربران و سیستم تأثیر '
                  'مستقیم داشته باشد. پیش از ذخیره از صحت اطلاعات وارد شده '
                  'اطمینان حاصل کنید.',
                  style: _t(12.5, const Color(0xFF6A5A85), h: 1.8),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ۹) کارت راهنما
// ============================================================

class _GuideCard extends StatelessWidget {
  const _GuideCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1FCF7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD2F1E2)),
        boxShadow: const [_S.cardShadow],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _S.successSoft,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  size: 21,
                  color: _S.success,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'راهنمای تنظیمات مالی',
                  style: _t(15.5, _S.navy, w: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'برای اطلاعات بیشتر درباره هر بخش از تنظیمات مالی، می‌توانید به '
            'مستندات سیستم مراجعه کنید.',
            style: _t(12.5, const Color(0xFF4C7162), h: 1.8),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: const Color(0xFF9FD9C2)),
                  color: Colors.white,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'مشاهده راهنما',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0A7A57),
                      ),
                    ),
                    SizedBox(width: 7),
                    Icon(
                      Icons.open_in_new_rounded,
                      size: 15,
                      color: Color(0xFF0A7A57),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ۱۰) دیالوگ شناور «تأیید ذخیره تغییرات»
// ============================================================

class _SaveConfirmDialog extends StatelessWidget {
  const _SaveConfirmDialog({required this.onConfirm, required this.onCancel});

  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 410,
        constraints: const BoxConstraints(minHeight: 170),
        decoration: BoxDecoration(
          color: context.dialogBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _S.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x330F1E3C),
              blurRadius: 45,
              offset: Offset(0, 16),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: IconButton(
                    onPressed: onCancel,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: _S.secondary,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'تأیید ذخیره تغییرات',
                  style: _t(15.5, _S.orangeDeep, w: FontWeight.w800),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 21,
                  color: _S.orange,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'آیا از ذخیره تغییرات تنظیمات مالی اطمینان دارید؟',
              textAlign: TextAlign.center,
              style: _t(13, _S.navy, w: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              'تغییرات می‌تواند بر پردازش پرداخت‌ها، سفارش‌ها و کاربران تأثیر بگذارد.',
              textAlign: TextAlign.center,
              style: _t(11.5, _S.muted, h: 1.7),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 190,
                  child: _SolidButton(
                    label: 'بله، ذخیره شود',
                    icon: Icons.check_rounded,
                    onTap: onConfirm,
                    height: 40,
                  ),
                ),
                const SizedBox(width: 10),
                Material(
                  color: const Color(0xFFEEF3FC),
                  borderRadius: BorderRadius.circular(7),
                  child: InkWell(
                    onTap: onCancel,
                    borderRadius: BorderRadius.circular(7),
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      alignment: Alignment.center,
                      child: const Text(
                        'انصراف',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF253D7A),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
