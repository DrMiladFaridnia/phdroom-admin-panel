// lib/app/pages/finance/subscription_details_view.dart
//
// 🎯 SCREEN 02 — «جزئیات اشتراک» (دسکتاپ RTL — بازسازی اسپک 1536×1024)
//
// 📌 این صفحه مستقل از صفحه کیفول‌ها است اما از همان Design System
//    استفاده می‌کند. داخل ShellRoute ثبت می‌شود تا هدر و سایدبار اصلی
//    سیستم نمایش داده شود (خودِ صفحه هیچ Header/Sidebar نمی‌سازد).
//
// داده: GET /api/v1/subscriptions/admin/subscriptions/<id>/ (SubscriptionDetailModel)
// ورودی: subscriptionId — از route «/subscriptions/detail?id=...»
//
// ساختار از بالا به پایین:
//   ۱) عنوان + Breadcrumb داخلی + لینک بازگشت
//   ۲) کارت هویت اشتراک (Hero) — چهار سگمنت
//   ۳) پنج کارت خلاصه
//   ۴) نوار تب
//   ۵) گرید سه‌ستونه (مصرف / اطلاعات / عملیات سریع)
//   ۶) افزونه‌های فعال + تاریخچه + سفارش و پرداخت

// 🐦 Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// 📦 Package imports:
import 'package:go_router/go_router.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/app/admin/features/subscription_admin/pages/subscriptions_admin_dialogs.dart';

// ============================================================
// 📌 پالت صفحه (مشترک با صفحه کیف پول‌ها — یک Design System)
// ============================================================

abstract class _S {
  static const title = Color(0xFF10265D);
  static const textSecondary = Color(0xFF61718F);
  static const textMuted = Color(0xFF8A96AA);
  static const breadcrumb = Color(0xFF70809D);
  static const border = Color(0xFFDDE6F1);
  static const primary = Color(0xFF1266F5);
  static const blueLight = Color(0xFFEDF4FF);
  static const success = Color(0xFF079B72);
  static const successLight = Color(0xFFDDF6ED);
  static const danger = Color(0xFFEF3E50);
  static const orange = Color(0xFFFF8A00);
  static const purple = Color(0xFF7A42E8);
  static const tableHeader = Color(0xFFEFF5FD);

  static const cardShadow = BoxShadow(
    color: Color(0x0B192D4B), // rgba(25,45,75,0.045)
    blurRadius: 18,
    offset: Offset(0, 5),
  );
}

// ============================================================
// 📌 ثابت‌های صفحه
// ============================================================

const List<String> _tabs = [
  'زمان کلی',
  'مصرف قابلیت‌ها',
  'افزونه‌ها (Add-on)',
  'تاریخچه',
  'سفارش و پرداخت',
  'یادداشت‌ها',
];

const List<IconData> _tabIcons = [
  Icons.home_outlined,
  Icons.tune_rounded,
  Icons.extension_outlined,
  Icons.history_rounded,
  Icons.receipt_long_outlined,
  Icons.sticky_note_2_outlined,
];

Color _statusColor(String status) => switch (status) {
  'ACTIVE' || 'TRIAL' || 'PAID' || 'SUCCESSFUL' || 'COMPLETED' => _S.success,
  'GRACE' || 'PENDING_PAYMENT' || 'PROCESSING' => _S.orange,
  'UPGRADED' => _S.purple,
  'SUSPENDED' || 'CANCELLED' || 'EXPIRED' || 'FAILED' => _S.danger,
  _ => _S.textMuted,
};

String _ownerTypeFa(String t) => switch (t) {
  'customer' => 'متقاضی',
  'user' => 'کاربر حقیقی',
  'center' => 'مرکز',
  'region' => 'موسسه',
  _ => '—',
};

String _audienceFa(String a) => switch (a) {
  'CUSTOMER' => 'متقاضیان',
  'USER' => 'کاربران حقیقی',
  'CENTER' => 'مراکز',
  'REGION' => 'موسسه‌ها',
  _ => '',
};

IconData _usageIcon(UsageModel u) {
  final k = u.featureKey.toLowerCase();
  if (k.contains('search')) return Icons.search_rounded;
  if (k.contains('intro') || k.contains('match')) return Icons.groups_outlined;
  if (k.contains('transfer') || k.contains('credit')) {
    return Icons.swap_horiz_rounded;
  }
  if (k.contains('message') || k.contains('chat')) return Icons.chat_bubble_outline_rounded;
  if (k.contains('view')) return Icons.remove_red_eye_outlined;
  return Icons.bolt_rounded;
}

// ============================================================
// 📌 صفحه
// ============================================================

class SubscriptionDetailsView extends StatefulWidget {
  const SubscriptionDetailsView({super.key, required this.subscriptionId});

  final int subscriptionId;

  @override
  State<SubscriptionDetailsView> createState() =>
      _SubscriptionDetailsViewState();
}

class _SubscriptionDetailsViewState extends State<SubscriptionDetailsView> {
  final SubscriptionAdminService _service = SubscriptionAdminService();

  int _activeTab = 0;
  bool _showAllHistory = false;

  SubscriptionDetailModel? _data;
  bool _loading = true;
  String _error = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) {
      setState(() {
        _loading = true;
        _error = '';
      });
    }
    try {
      final data = await _service.subscriptionDetail(widget.subscriptionId);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
        _error = '';
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      if (quiet) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      if (quiet) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت جزئیات اشتراک';
      });
    }
  }

  void _toast(String msg) => ToastService().showInfoGlobal(msg);

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleAutoRenew(bool value) => _run(() async {
    await _service.setAutoRenew(widget.subscriptionId, value);
    if (!mounted) return;
    ToastService().showSuccessGlobal(
      value ? 'تمدید خودکار فعال شد' : 'تمدید خودکار غیرفعال شد',
    );
    await _load(quiet: true);
  });

  Future<void> _statusAction(String action, String okMessage) => _run(() async {
    await _service.subscriptionAction(widget.subscriptionId, action);
    if (!mounted) return;
    ToastService().showSuccessGlobal(okMessage);
    await _load(quiet: true);
  });

  Future<void> _adjustUsage() async {
    final ok = await showAdjustUsageDialog(
      context,
      subscriptionId: widget.subscriptionId,
    );
    if (ok == true) await _load(quiet: true);
  }

  Future<void> _addAddon(SubscriptionModel sub) async {
    final ok = await showAddAddonDialog(
      context,
      subscription: sub,
      ownerId: sub.ownerId,
      ownerType: sub.ownerType,
    );
    if (ok == true) await _load(quiet: true);
  }

  void _goBack(BuildContext context) => context.canPop()
      ? context.pop()
      : context.go('/subscriptions/list');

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
            child: _buildBody(context),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: _S.primary),
      );
    }
    if (_data == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 42, color: _S.danger),
            const SizedBox(height: 12),
            Text(
              _error.isEmpty ? 'اشتراک یافت نشد' : _error,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _S.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('تلاش مجدد'),
              style: FilledButton.styleFrom(
                backgroundColor: _S.primary,
                textStyle: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final d = _data!;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ===== ۱) عنوان + Breadcrumb =====
          _buildPageTitle(context),
          const SizedBox(height: 16),

          // ===== ۲) کارت هویت اشتراک =====
          IgnorePointer(
            ignoring: _busy,
            child: _HeroCard(sub: d.subscription),
          ),
          const SizedBox(height: 14),

          // ===== ۳) کارت‌های خلاصه =====
          _SummaryRow(
            sub: d.subscription,
            busy: _busy,
            onToggleAutoRenew: _toggleAutoRenew,
          ),
          const SizedBox(height: 12),

          // ===== ۴) نوار تب =====
          _TabBar(
            tabs: _tabs,
            icons: _tabIcons,
            active: _activeTab,
            onTap: (i) => setState(() => _activeTab = i),
          ),
          const SizedBox(height: 13),

          // ===== ۵) گرید اصلی سه‌ستونه =====
          _buildMainGrid(context, d),
          const SizedBox(height: 14),

          // ===== ۶) ردیف پایین =====
          _buildBottomRow(context, d),
        ],
      ),
    );
  }

  Widget _buildPageTitle(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'جزئیات اشتراک',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: _S.title,
                  height: 1.3,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => _goBack(context),
                    child: const Text(
                      'اشتراک‌ها',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        color: _S.primary,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '›',
                      style: TextStyle(fontSize: 13, color: _S.breadcrumb),
                    ),
                  ),
                  const Text(
                    'جزئیات اشتراک',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                      letterSpacing: 0,
                      color: _S.breadcrumb,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: () => _goBack(context),
          icon: const Icon(Icons.arrow_forward_rounded, size: 16),
          label: const Text('بازگشت به لیست', style: TextStyle(fontSize: 12.5)),
          style: TextButton.styleFrom(foregroundColor: _S.primary),
        ),
      ],
    );
  }

  Widget _buildMainGrid(BuildContext context, SubscriptionDetailModel d) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 900;
        final cards = [
          _UsageCard(
            usages: d.usages,
            onViewDetails: () => _toast('مشاهده جزئیات مصرف'),
          ),
          _InfoCard(sub: d.subscription),
          _QuickActionsCard(
            sub: d.subscription,
            busy: _busy,
            onAdjust: _adjustUsage,
            onAddon: () => _addAddon(d.subscription),
            onSuspend: () => _statusAction('suspend', 'اشتراک معلق شد'),
            onResume: () => _statusAction('resume', 'اشتراک فعال شد'),
            onCancel: () => _statusAction('cancel', 'اشتراک لغو شد'),
          ),
        ];
        const flexes = [25, 14, 11];

        if (stacked) {
          return Column(
            children: [
              for (final c in cards)
                Padding(padding: const EdgeInsets.only(bottom: 12), child: c),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < cards.length; i++) ...[
              Expanded(flex: flexes[i], child: cards[i]),
              if (i != cards.length - 1) const SizedBox(width: 12),
            ],
          ],
        );
      },
    );
  }

  Widget _buildBottomRow(BuildContext context, SubscriptionDetailModel d) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 900;
        // چیدمان RTL: کارت سفارش (راست) ← تاریخچه (وسط) ← افزونه‌ها (چپ، عریض)
        final order = [
          _OrderCard(
            detail: d,
            onInvoice: () => _toast('مشاهده فاکتور'),
            onCopy: () => _toast('شماره سفارش کپی شد'),
          ),
          _HistoryCard(
            timeline: d.timeline,
            showAll: _showAllHistory,
            onToggle: () => setState(() => _showAllHistory = !_showAllHistory),
          ),
          _AddonsCard(
            addons: d.addons,
            onAdd: () => _addAddon(d.subscription),
          ),
        ];
        const flexes = [26, 24, 50];

        if (stacked) {
          return Column(
            children: [
              for (final c in order)
                Padding(padding: const EdgeInsets.only(bottom: 12), child: c),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < order.length; i++) ...[
              Expanded(flex: flexes[i], child: order[i]),
              if (i != order.length - 1) const SizedBox(width: 12),
            ],
          ],
        );
      },
    );
  }
}

// ============================================================
// ۲) کارت هویت اشتراک (Hero)
// ============================================================

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.sub});

  final SubscriptionModel sub;

  String get _number => 'SUB-${sub.id}';

  String get _activatedNote {
    final ref = sub.activatedAt ?? sub.createdAt;
    if (ref == null) return '—';
    final days = DateTime.now().difference(ref.toLocal()).inDays;
    if (days <= 0) return 'امروز';
    return 'از ${days.toPersian} روز پیش';
  }

  @override
  Widget build(BuildContext context) {
    final statusFa = CommerceStatusBadge.faLabel(sub.status);
    final statusColor = _statusColor(sub.status);
    final ownerCode = sub.ownerId == null
        ? '—'
        : '${sub.ownerType.toUpperCase().substring(0, 1)}-${sub.ownerId}';
    final audience = _audienceFa(sub.planAudience);
    final planSubtitle = sub.planDescription.isNotEmpty
        ? sub.planDescription
        : (audience.isEmpty ? '' : 'ویژه $audience');

    return Container(
      constraints: const BoxConstraints(minHeight: 116),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE1E8F1)),
        boxShadow: const [_S.cardShadow],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── سگمنت ۱: شماره اشتراک ──
            _HeroSegment(
              background: context.palette.isDark
                  ? _S.primary.withValues(alpha: 0.08)
                  : const Color(0xFFF5F8FE),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'شماره اشتراک',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      color: _S.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Text(
                        _number,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _S.primary,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(width: 6),
                      _CopyButton(
                        copyText: _number,
                        onTap: () {},
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'تاریخ ایجاد: ${CommerceFormat.date(sub.createdAt)}',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      color: _S.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const _HeroDivider(),

            // ── سگمنت ۲: وضعیت ──
            _HeroSegment(
              background: context.palette.isDark
                  ? statusColor.withValues(alpha: 0.08)
                  : statusColor == _S.success
                  ? const Color(0xFFEBFAF4)
                  : statusColor.withValues(alpha: 0.06),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        statusFa,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _activatedNote,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      color: _S.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const _HeroDivider(),

            // ── سگمنت ۳: پلن ──
            _HeroSegment(
              flex: 2,
              child: Row(
                children: [
                  const Icon(
                    Icons.workspace_premium_rounded,
                    size: 26,
                    color: Color(0xFFF5A800),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                sub.planTitle.isEmpty ? '—' : sub.planTitle,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: _S.title,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (sub.planCode.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _S.blueLight,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  sub.planCode,
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: _S.primary,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          planSubtitle,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11.5,
                            color: _S.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_left_rounded,
                    size: 20,
                    color: _S.textMuted,
                  ),
                ],
              ),
            ),
            const _HeroDivider(),

            // ── سگمنت ۴: کاربر ──
            _HeroSegment(
              flex: 3,
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(
                            0xFFE94B7C,
                          ).withValues(alpha: 0.14),
                          border: Border.all(
                            color: const Color(
                              0xFFE94B7C,
                            ).withValues(alpha: 0.4),
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          sub.ownerType == 'center'
                              ? Icons.apartment_rounded
                              : Icons.person_rounded,
                          size: 38,
                          color: const Color(0xFFE94B7C),
                        ),
                      ),
                      PositionedDirectional(
                        bottom: 3,
                        end: 3,
                        child: Container(
                          width: 15,
                          height: 15,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: statusColor,
                            border: Border.all(
                              color: context.cardBackground,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sub.ownerName.isEmpty ? '—' : sub.ownerName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: _S.title,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          ownerCode,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11.5,
                            color: _S.textMuted,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: 13,
                              color: _S.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              (sub.ownerPhone.isEmpty ? '—' : sub.ownerPhone)
                                  .toPersianNumber,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _S.textSecondary,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroSegment extends StatelessWidget {
  const _HeroSegment({required this.child, this.flex = 1, this.background});

  final Widget child;
  final int flex;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Container(
        color: background ?? Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: child,
      ),
    );
  }
}

class _HeroDivider extends StatelessWidget {
  const _HeroDivider();

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, color: const Color(0xFFEDF1F7));
  }
}

class _CopyButton extends StatelessWidget {
  const _CopyButton({required this.onTap, this.copyText});

  final VoidCallback onTap;
  final String? copyText;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          onTap();
          if (copyText != null) {
            await Clipboard.setData(ClipboardData(text: copyText!));
          }
          ToastService().showSuccessGlobal('کپی شد');
        },
        borderRadius: BorderRadius.circular(6),
        child: const Padding(
          padding: EdgeInsets.all(3),
          child: Icon(Icons.copy_all_outlined, size: 15, color: _S.textMuted),
        ),
      ),
    );
  }
}

// ============================================================
// ۳) ردیف کارت‌های خلاصه (۵ کارتی)
// ============================================================

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.sub,
    required this.busy,
    required this.onToggleAutoRenew,
  });

  final SubscriptionModel sub;
  final bool busy;
  final ValueChanged<bool> onToggleAutoRenew;

  @override
  Widget build(BuildContext context) {
    final remaining = sub.remainingDays;
    final cards = <Widget>[
      _MiniCard(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'تمدید خودکار',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                color: _S.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Transform.scale(
                  scale: 0.68,
                  child: Switch(
                    value: sub.autoRenew,
                    onChanged: busy ? null : onToggleAutoRenew,
                    activeTrackColor: _S.success,
                  ),
                ),
                const SizedBox(width: 2),
                Text(
                  sub.autoRenew ? 'فعال است' : 'غیرفعال',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: sub.autoRenew ? _S.success : _S.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      _MiniCard(
        icon: Icons.credit_card_rounded,
        iconColor: _S.success,
        label: 'مبلغ پرداخت‌شده',
        value: '${sub.pricePaid.toPersianWithComma} تومان',
        valueColor: _S.title,
      ),
      _MiniCard(
        icon: Icons.timer_outlined,
        iconColor: const Color(0xFFF02E50),
        label: 'روز باقی‌مانده',
        value: remaining == null ? 'نامحدود' : '${remaining.toPersian} روز',
        valueColor: (remaining ?? 99) <= 7 ? _S.danger : _S.success,
      ),
      _MiniCard(
        icon: Icons.calendar_month_outlined,
        iconColor: _S.primary,
        label: 'تاریخ پایان',
        value: CommerceFormat.date(sub.endsAt),
        valueColor: _S.title,
      ),
      _MiniCard(
        icon: Icons.calendar_month_outlined,
        iconColor: _S.primary,
        label: 'تاریخ شروع',
        value: CommerceFormat.date(sub.startsAt),
        valueColor: _S.title,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 900) {
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [for (final c in cards) SizedBox(width: 250, child: c)],
          );
        }
        return Row(
          children: [
            for (int i = 0; i < cards.length; i++) ...[
              Expanded(child: cards[i]),
              if (i != cards.length - 1) const SizedBox(width: 12),
            ],
          ],
        );
      },
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard({
    this.child,
    this.icon,
    this.iconColor,
    this.label,
    this.value,
    this.valueColor,
  });

  final Widget? child;
  final IconData? icon;
  final Color? iconColor;
  final String? label;
  final String? value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 78,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: _S.border),
        boxShadow: const [_S.cardShadow],
      ),
      child:
          child ??
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: (iconColor ?? _S.primary).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 19, color: iconColor ?? _S.primary),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label ?? '',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        color: _S.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: valueColor ?? _S.title,
                      ),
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
// ۴) نوار تب
// ============================================================

class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.tabs,
    required this.icons,
    required this.active,
    required this.onTap,
  });

  final List<String> tabs;
  final List<IconData> icons;
  final int active;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFDEE6F0)),
        boxShadow: const [_S.cardShadow],
      ),
      padding: const EdgeInsets.all(5),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (int i = 0; i < tabs.length; i++) ...[
              _TabPill(
                label: tabs[i],
                icon: icons[i],
                selected: i == active,
                onTap: () => onTap(i),
              ),
              if (i != tabs.length - 1) const SizedBox(width: 5),
            ],
          ],
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? context.primary500 : Colors.transparent,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: selected ? null : Border.all(color: context.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? context.onPrimary : const Color(0xFF516486),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? context.onPrimary : const Color(0xFF516486),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ۵-الف) کارت مصرف قابلیت‌ها
// ============================================================

class _UsageCard extends StatelessWidget {
  const _UsageCard({required this.usages, required this.onViewDetails});

  final List<UsageModel> usages;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'مصرف قابلیت‌های اشتراک',
      trailing: TextButton(
        onPressed: onViewDetails,
        style: TextButton.styleFrom(
          foregroundColor: _S.primary,
          textStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: const Text('مشاهده جزئیات'),
      ),
      child: usages.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text(
                'مصرفی ثبت نشده است',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  color: _S.textMuted,
                ),
              ),
            )
          : Column(
              children: [
                for (int i = 0; i < usages.length; i++) ...[
                  _UsageRow(item: usages[i]),
                  if (i != usages.length - 1) const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }
}

class _UsageRow extends StatelessWidget {
  const _UsageRow({required this.item});

  final UsageModel item;

  @override
  Widget build(BuildContext context) {
    final limit = item.totalGranted;
    final usedPct = item.isUnlimited || limit <= 0
        ? 0
        : (item.used / limit * 100).round().clamp(0, 100);
    final reservedPct = item.isUnlimited || limit <= 0
        ? 0
        : (item.reserved / limit * 100).round().clamp(0, 100 - usedPct);
    final remaining =
        item.remaining ?? (item.isUnlimited ? null : limit - item.used - item.reserved);

    return Container(
      height: 78,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _S.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _S.blueLight,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(_usageIcon(item), size: 20, color: _S.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      item.featureTitle.isEmpty ? item.featureKey : item.featureTitle,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _S.title,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      item.isUnlimited
                          ? '∞ نامحدود (${CommerceFormat.qty(item.used)} استفاده)'
                          : '${CommerceFormat.qty(item.used, unlimited: item.isUnlimited)} / ${CommerceFormat.qty(limit)} استفاده شده',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        color: _S.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: SizedBox(
                    height: 7,
                    child: item.isUnlimited
                        ? Container(color: _S.success)
                        : Row(
                            children: [
                              Expanded(
                                flex: usedPct,
                                child: Container(color: _S.success),
                              ),
                              if (reservedPct > 0)
                                Expanded(
                                  flex: reservedPct,
                                  child: Container(
                                    color: _S.success.withValues(alpha: 0.25),
                                  ),
                                ),
                              Expanded(
                                flex: (100 - usedPct - reservedPct).clamp(0, 100),
                                child: Container(
                                  color: context.palette.isDark
                                      ? context.outlineVariant
                                      : const Color(0xFFEFF3F9),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      item.isUnlimited
                          ? 'بدون سقف مصرف'
                          : '${CommerceFormat.qty(remaining)} باقی‌مانده',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 10.5,
                        color: _S.textMuted,
                      ),
                    ),
                    const SizedBox(width: 14),
                    if (item.reserved > 0)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _S.success.withValues(alpha: 0.25),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${CommerceFormat.qty(item.reserved)} رزرو شده',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 10.5,
                              color: _S.textMuted,
                            ),
                          ),
                        ],
                      ),
                  ],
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
// ۵-ب) کارت اطلاعات اشتراک
// ============================================================

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.sub});

  final SubscriptionModel sub;

  @override
  Widget build(BuildContext context) {
    final statusFa = CommerceStatusBadge.faLabel(sub.status);
    final ownerCode = sub.ownerId == null
        ? '—'
        : '${sub.ownerType.toUpperCase().substring(0, 1)}-${sub.ownerId}';

    final rows = <(String, Widget)>[
      ('نوع مالک', _InfoValue(_ownerTypeFa(sub.ownerType))),
      ('کد مالک', _InfoValue(ownerCode)),
      ('پلن', _InfoValue(sub.planTitle.isEmpty ? '—' : sub.planTitle)),
      (
        'وضعیت',
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: context.palette.isDark
                ? _statusColor(sub.status).withValues(alpha: 0.15)
                : _statusColor(sub.status).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            statusFa,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _statusColor(sub.status),
            ),
          ),
        ),
      ),
      ('مرکز', _InfoValue(sub.centerName.isEmpty ? '—' : sub.centerName)),
      ('موسسه', _InfoValue(sub.regionName.isEmpty ? '—' : sub.regionName)),
      ('تاریخ ایجاد', _InfoValue(CommerceFormat.dateTime(sub.createdAt))),
      ('آخرین بروزرسانی', _InfoValue(CommerceFormat.dateTime(sub.updatedAt))),
    ];

    return _SectionCard(
      title: 'اطلاعات اشتراک',
      titleIcon: Icons.settings_outlined,
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rows[i].$1,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        color: _S.textSecondary,
                      ),
                    ),
                  ),
                  rows[i].$2,
                ],
              ),
            ),
            if (i != rows.length - 1)
              Divider(
                height: 1,
                thickness: 0.6,
                color: context.outlineVariant.withValues(alpha: 0.5),
              ),
          ],
        ],
      ),
    );
  }
}

class _InfoValue extends StatelessWidget {
  const _InfoValue(this.value);

  final String value;

  @override
  Widget build(BuildContext context) {
    return Text(
      value,
      style: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: context.onSurface,
      ),
    );
  }
}

// ============================================================
// ۵-پ) کارت عملیات سریع
// ============================================================

class _QuickActionsCard extends StatelessWidget {
  const _QuickActionsCard({
    required this.sub,
    required this.busy,
    required this.onAdjust,
    required this.onAddon,
    required this.onSuspend,
    required this.onResume,
    required this.onCancel,
  });

  final SubscriptionModel sub;
  final bool busy;
  final VoidCallback onAdjust;
  final VoidCallback onAddon;
  final VoidCallback onSuspend;
  final VoidCallback onResume;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final canWrite =
        const {'ACTIVE', 'TRIAL', 'GRACE'}.contains(sub.status);
    final canSuspend = const {'ACTIVE', 'TRIAL'}.contains(sub.status);

    final actions = <({String label, IconData icon, Color bg, Color fg, VoidCallback onTap, bool enabled})>[
      (
        label: 'افزایش سهمیه',
        icon: Icons.add_rounded,
        bg: context.palette.isDark
            ? _S.primary.withValues(alpha: 0.12)
            : const Color(0xFFEEF4FF),
        fg: _S.primary,
        onTap: onAdjust,
        enabled: canWrite,
      ),
      (
        label: 'افزودن Add-on',
        icon: Icons.extension_outlined,
        bg: context.palette.isDark
            ? _S.purple.withValues(alpha: 0.12)
            : const Color(0xFFF5ECFF),
        fg: _S.purple,
        onTap: onAddon,
        enabled: canWrite,
      ),
      (
        label: 'تعلیق اشتراک',
        icon: Icons.pause_rounded,
        bg: context.palette.isDark
            ? _S.orange.withValues(alpha: 0.12)
            : const Color(0xFFFFF3E4),
        fg: _S.orange,
        onTap: onSuspend,
        enabled: canSuspend,
      ),
      (
        label: 'فعال‌سازی مجدد',
        icon: Icons.play_arrow_rounded,
        bg: context.palette.isDark
            ? _S.success.withValues(alpha: 0.12)
            : const Color(0xFFEAF9F3),
        fg: _S.success,
        onTap: onResume,
        enabled: sub.status == 'SUSPENDED',
      ),
      (
        label: 'لغو اشتراک',
        icon: Icons.close_rounded,
        bg: context.palette.isDark
            ? _S.danger.withValues(alpha: 0.12)
            : const Color(0xFFFFF0F2),
        fg: _S.danger,
        onTap: onCancel,
        enabled: canWrite || sub.status == 'SUSPENDED',
      ),
    ];

    return _SectionCard(
      title: 'عملیات سریع',
      child: Column(
        children: [
          for (int i = 0; i < actions.length; i++) ...[
            _QuickActionButton(
              label: actions[i].label,
              icon: actions[i].icon,
              bg: actions[i].bg,
              fg: actions[i].fg,
              enabled: !busy && actions[i].enabled,
              onTap: actions[i].onTap,
            ),
            if (i != actions.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.label,
    required this.icon,
    required this.bg,
    required this.fg,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Container(
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: fg.withValues(alpha: 0.35)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: fg),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: fg,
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
// ۶-الف) افزونه‌های فعال
// ============================================================

class _AddonsCard extends StatelessWidget {
  const _AddonsCard({required this.addons, required this.onAdd});

  final List<SubscriptionModel> addons;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'افزونه‌های فعال (Add-on)',
      trailing: TextButton.icon(
        onPressed: onAdd,
        icon: const Icon(Icons.add_rounded, size: 16),
        label: const Text('افزودن Add-on'),
        style: TextButton.styleFrom(
          backgroundColor: _S.blueLight,
          foregroundColor: _S.primary,
          visualDensity: VisualDensity.compact,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
          textStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerTheme: DividerThemeData(
            color: context.outlineVariant.withValues(alpha: 0.5),
            thickness: 0.6,
            space: 0.6,
          ),
        ),
        child: DataTable(
          headingRowHeight: 40,
          dataRowMinHeight: 42,
          dataRowMaxHeight: 46,
          columnSpacing: 22,
          headingTextStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: _S.title,
          ),
          dataTextStyle: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            color: context.onSurface,
          ),
          headingRowColor: WidgetStateProperty.all(
            context.palette.isDark
                ? context.tableHeaderBackground
                : _S.tableHeader,
          ),
          columns: const [
            DataColumn(label: Text('نام افزونه')),
            DataColumn(label: Text('توضیحات')),
            DataColumn(label: Text('تاریخ فعال‌سازی')),
            DataColumn(label: Text('پایان اعتبار')),
            DataColumn(label: Text('وضعیت')),
            DataColumn(label: Text('عملیات')),
          ],
          rows: addons.isEmpty
              ? const [
                  DataRow(
                    cells: [
                      DataCell(Text('—')),
                      DataCell(Text('افزونه‌ای فعال نیست')),
                      DataCell(Text('')),
                      DataCell(Text('')),
                      DataCell(Text('')),
                      DataCell(Text('')),
                    ],
                  ),
                ]
              : [
                  for (final a in addons)
                    DataRow(
                      cells: [
                        DataCell(
                          Text(
                            a.planTitle.isEmpty ? a.planCode : a.planTitle,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        DataCell(
                          Text(
                            a.planDescription.isEmpty ? a.planCode : a.planDescription,
                          ),
                        ),
                        DataCell(Text(CommerceFormat.date(a.activatedAt ?? a.startsAt))),
                        DataCell(Text(CommerceFormat.date(a.endsAt))),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.palette.isDark
                                  ? _statusColor(a.status).withValues(alpha: 0.15)
                                  : _statusColor(a.status).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              CommerceStatusBadge.faLabel(a.status),
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _statusColor(a.status),
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          InkWell(
                            onTap: () =>
                                ToastService().showInfoGlobal('عملیات افزونه'),
                            child: const Icon(
                              Icons.more_horiz_rounded,
                              size: 18,
                              color: _S.textSecondary,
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

// ============================================================
// ۶-ب) تاریخچه اشتراک
// ============================================================

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.timeline,
    required this.showAll,
    required this.onToggle,
  });

  final List<TimelineStep> timeline;
  final bool showAll;
  final VoidCallback onToggle;

  static Color _colorFor(String label) {
    if (label.contains('فعال')) return _S.success;
    if (label.contains('لغو')) return _S.danger;
    if (label.contains('تعلیق')) return _S.orange;
    if (label.contains('ارتقاء')) return _S.purple;
    if (label.contains('انقضا')) return _S.textMuted;
    return _S.primary;
  }

  @override
  Widget build(BuildContext context) {
    final visible = showAll ? timeline : timeline.take(5).toList();
    return _SectionCard(
      title: 'تاریخچه اشتراک',
      trailing: timeline.length > 5
          ? TextButton(
              onPressed: onToggle,
              style: TextButton.styleFrom(
                foregroundColor: _S.primary,
                textStyle: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(showAll ? 'بستن' : 'مشاهده همه'),
            )
          : null,
      child: visible.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text(
                'رویدادی ثبت نشده است',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  color: _S.textMuted,
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < visible.length; i++)
                  _TimelineNode(
                    title: visible[i].label,
                    time: CommerceFormat.dateTime(visible[i].at),
                    color: _colorFor(visible[i].label),
                    isLast: i == visible.length - 1,
                  ),
              ],
            ),
    );
  }
}

class _TimelineNode extends StatelessWidget {
  const _TimelineNode({
    required this.title,
    required this.time,
    required this.color,
    required this.isLast,
  });

  final String title;
  final String time;
  final Color color;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 11,
                height: 11,
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.25),
                      blurRadius: 0,
                      spreadRadius: 3,
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 1.6,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    color: context.outlineVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18, top: 1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: context.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    time,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      color: _S.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ۶-پ) سفارش و پرداخت
// ============================================================

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.detail,
    required this.onInvoice,
    required this.onCopy,
  });

  final SubscriptionDetailModel detail;
  final VoidCallback onInvoice;
  final VoidCallback onCopy;

  static const _paymentTypeFa = {'GATEWAY': 'درگاه بانکی', 'WALLET': 'کیف پول'};

  @override
  Widget build(BuildContext context) {
    final sub = detail.subscription;
    final order = detail.orders.isEmpty ? null : detail.orders.first;
    final orderNumber = order == null
        ? '—'
        : ('${order['order_number'] ?? ''}').isEmpty
        ? 'ORD-${order['id']}'
        : '${order['order_number']}';

    // روش پرداخت: اولین پرداخت GATEWAY وگرنه WALLET
    final payments = (order?['payments'] as List?) ?? const [];
    Map<dynamic, dynamic>? pay;
    for (final p in payments.whereType<Map>()) {
      if (p['payment_type'] == 'GATEWAY') {
        pay = p;
        break;
      }
      pay ??= p;
    }
    final gw = (pay?['gateway'] ?? '').toString();
    final method = pay == null
        ? (sub.pricePaid > 0 ? '—' : 'بدون پرداخت')
        : '${_paymentTypeFa[pay['payment_type']] ?? pay['payment_type']}${gw.isEmpty ? '' : ' ($gw)'}';
    final payStatus = pay == null
        ? (sub.pricePaid > 0 ? '' : '—')
        : (pay['status'] == 'SUCCESSFUL' ? 'پرداخت موفق' : CommerceStatusBadge.faLabel('${pay['status']}'));

    final orderDate = order == null
        ? '—'
        : CommerceFormat.dateTime(
            DateTime.tryParse('${order['created_at'] ?? ''}')?.toLocal(),
          );
    final payable = order == null
        ? sub.pricePaid
        : (double.tryParse('${order['payable_amount'] ?? 0}') ?? sub.pricePaid.toDouble()).round();

    return _SectionCard(
      title: 'سفارش و پرداخت',
      trailing: order == null
          ? null
          : TextButton(
              onPressed: onInvoice,
              style: TextButton.styleFrom(
                foregroundColor: _S.primary,
                textStyle: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('مشاهده فاکتور'),
            ),
      child: Column(
        children: [
          _OrderRow(
            label: 'شماره سفارش',
            value: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  orderNumber,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _S.title,
                  ),
                ),
                if (order != null) ...[
                  const SizedBox(width: 6),
                  _CopyButton(
                    copyText: '${order['order_number'] ?? orderNumber}',
                    onTap: onCopy,
                  ),
                ],
              ],
            ),
          ),
          const _OrderDivider(),
          _OrderRow(label: 'تاریخ سفارش', value: _InfoValue(orderDate)),
          const _OrderDivider(),
          _OrderRow(
            label: 'مبلغ',
            value: Text(
              '${payable.toPersianWithComma} تومان',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: _S.title,
              ),
            ),
          ),
          const _OrderDivider(),
          _OrderRow(label: 'روش پرداخت', value: _InfoValue(method)),
          const _OrderDivider(),
          _OrderRow(
            label: 'وضعیت پرداخت',
            value: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: context.palette.isDark
                    ? _S.success.withValues(alpha: 0.15)
                    : _S.successLight,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                payStatus.isEmpty ? '—' : payStatus,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: payStatus == 'پرداخت موفق'
                      ? context.success
                      : _S.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                color: _S.textSecondary,
              ),
            ),
          ),
          value,
        ],
      ),
    );
  }
}

class _OrderDivider extends StatelessWidget {
  const _OrderDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 0.6,
      color: context.outlineVariant.withValues(alpha: 0.5),
    );
  }
}

// ============================================================
// 📌 کارت بخش مشترک
// ============================================================

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
    this.titleIcon,
    this.trailing,
  });

  final String title;
  final IconData? titleIcon;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE0E7F0)),
        boxShadow: const [_S.cardShadow],
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (titleIcon != null) ...[
                Icon(titleIcon, size: 18, color: _S.textSecondary),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.4,
                    color: _S.title,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 13),
          child,
        ],
      ),
    );
  }
}
