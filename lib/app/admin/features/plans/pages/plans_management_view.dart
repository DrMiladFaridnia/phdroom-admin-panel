// lib/app/pages/customer/plans_management_view.dart
//
// «مدیریت پلن‌های اشتراک» — آتلیه پلن
// دسکتاپ: ایندکس + استیج فشرده | موبایل: پوستر فول با فاصله از فوتر ادمین
// رنگ‌ها فقط از پالت (atelier* / primary / ledger / status)

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/admin_footer_nav/admin_footer_nav.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart'
    hide CommerceErrorHandler;
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/plans/pages/create_plan_wizard_view.dart';
import 'package:smart_admin_app/app/admin/features/plans/pages/plans_admin_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/plans/pages/plan_subscribers_dialog.dart';

enum _PlanType { plan, addon }

enum _PlanStatus { active, inactive }

List<Color> _atelierAccents(BuildContext context) => [
      context.primary500,
      context.ledgerIndigo,
      context.ledgerMint,
      context.ledgerSky,
      context.ledgerCoral,
      context.warning,
    ];

class _PlanData {
  const _PlanData({
    required this.icon,
    required this.title,
    required this.badge,
    required this.badgePrivate,
    required this.status,
    required this.description,
    required this.audience,
    required this.price,
    required this.oldPrice,
    required this.period,
    required this.features,
    required this.accent,
    required this.type,
    this.locked = false,
    this.id = 0,
    this.isFree = false,
  });

  final IconData icon;
  final String title;
  final String badge;
  final bool badgePrivate;
  final _PlanStatus status;
  final String description;
  final String audience;
  final String price;
  final String oldPrice;
  final String period;
  final List<String> features;
  final Color accent;
  final _PlanType type;
  final bool locked;
  final int id;
  final bool isFree;

  factory _PlanData.fromApi(PlanModel p, {required Color accent}) {
    return _PlanData(
      id: p.id,
      icon: p.isAddon
          ? Icons.extension_outlined
          : Icons.workspace_premium_outlined,
      title: p.title,
      badge: p.isPublic ? 'عمومی' : 'خصوصی',
      badgePrivate: !p.isPublic,
      status: p.isActive ? _PlanStatus.active : _PlanStatus.inactive,
      description: p.description.isEmpty
          ? _audienceFa(p.audienceType)
          : p.description,
      audience: _audienceFa(p.audienceType),
      price: p.price == 0 ? 'رایگان' : CommerceFormat.money(p.price),
      oldPrice: p.originalPrice == 0 || p.originalPrice == p.price
          ? '-'
          : CommerceFormat.money(p.originalPrice),
      period: _periodFa(p),
      features: _featuresFa(p),
      accent: accent,
      type: p.isAddon ? _PlanType.addon : _PlanType.plan,
      locked: p.isSold,
      isFree: p.price == 0,
    );
  }

  static String _audienceFa(String a) => switch (a) {
        'CUSTOMER' => 'متقاضیان',
        'USER' => 'کاربران',
        'CENTER' => 'مراکز',
        'REGION' => 'مناطق',
        _ => a,
      };

  static String _periodFa(PlanModel p) => switch (p.durationUnit) {
        'DAY' => 'روزانه',
        'WEEK' => 'هفتگی',
        'MONTH' => 'ماهانه',
        'YEAR' => 'سالانه',
        _ => 'ماهانه',
      };

  static String _featureTitle(String key) {
    final leaf = key.split('.').last;
    const byKey = <String, String>{
      'matchmaking.smart_search': 'جستجوی هوشمند',
      'matchmaking.match_request': 'درخواست معرفی',
      'matchmaking.ai_compare': 'مقایسه هوشمند',
    };
    const byLeaf = <String, String>{
      'smart_search': 'جستجوی هوشمند',
      'match_request': 'درخواست معرفی',
      'ai_compare': 'مقایسه هوشمند',
    };
    return byKey[key] ?? byLeaf[leaf] ?? 'ویژگی';
  }

  static String? _featureUnit(String key) {
    final leaf = key.split('.').last;
    const byKey = <String, String>{
      'matchmaking.smart_search': 'جستجو',
      'matchmaking.match_request': 'درخواست',
      'matchmaking.ai_compare': 'مقایسه',
    };
    const byLeaf = <String, String>{
      'smart_search': 'جستجو',
      'match_request': 'درخواست',
      'ai_compare': 'مقایسه',
    };
    return byKey[key] ?? byLeaf[leaf];
  }

  static List<String> _featuresFa(PlanModel p) {
    final list = <String>[];
    for (final i in p.items) {
      switch (i.itemType) {
        case 'FEATURE':
          final title = i.featureTitle.trim().isNotEmpty
              ? i.featureTitle.trim()
              : _featureTitle(i.featureKey);
          final unit = _featureUnit(i.featureKey);
          list.add(
            i.isUnlimited
                ? '$title نامحدود'
                : '${CommerceFormat.qty((i.valueNumber ?? 0).toInt())} ${unit ?? title}',
          );
          break;
        case 'MODULE':
          final moduleName = i.moduleTitle.trim().isNotEmpty
              ? i.moduleTitle.trim()
              : (i.moduleCode.trim().isNotEmpty
                  ? i.moduleCode.trim()
                  : 'ماژول');
          list.add('دسترسی کامل به $moduleName');
          break;
        case 'COURSE':
          list.add(
            i.valueText?.trim().isNotEmpty == true
                ? 'دوره: ${i.valueText!.trim()}'
                : 'دوره‌های آموزشی',
          );
          break;
        case 'TEST':
          list.add(
            i.valueText?.trim().isNotEmpty == true
                ? 'آزمون: ${i.valueText!.trim()}'
                : 'آزمون‌های شخصیتی',
          );
          break;
      }
    }
    if (list.isEmpty && p.description.trim().isNotEmpty) {
      list.add(p.description.trim());
    }
    return list;
  }
}

class PlansManagementView extends StatefulWidget {
  const PlansManagementView({super.key});

  @override
  State<PlansManagementView> createState() => _PlansManagementViewState();
}

class _PlansManagementViewState extends State<PlansManagementView> {
  final SubscriptionAdminService _service = SubscriptionAdminService();

  String _searchQuery = '';
  bool _loading = true;
  String _error = '';
  List<_PlanData> _allPlans = const [];
  List<PlanModel> _rawPlans = const [];
  final List<_PlanData> _filteredPlans = [];

  final TextEditingController _searchCtrl = TextEditingController();
  final PageController _mobilePager = PageController(viewportFraction: 0.96);
  Timer? _debounce;
  String _fAudience = '';
  String _fType = '';
  String _fStatus = '';
  String _fVisibility = '';
  int _selectedId = 0;
  int _mobilePage = 0;
  bool _commandOpen = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _mobilePager.dispose();
    super.dispose();
  }

  void _onSearchChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _searchQuery = v;
      _applyFilter();
    });
  }

  (int? centerId, int? regionId) get _scope {
    final c = Provider.of<CenterProvider?>(context, listen: false);
    return (c?.centerId, c?.regionId);
  }

  /// فاصله پایین برای فوتر شناور ادمین (شل extendBody دارد).
  double _footerClearance(BuildContext context) {
    if (!appChromeModeOf(context)) return 0;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if ((auth.userType == 'customer')) return 0;
    return AdminFooterNav.bodyClearance + MediaQuery.paddingOf(context).bottom;
  }

  /// فقط پلن‌های همین سطح: موسسه→موسسه، مرکز→مرکز؛ سراسری فقط در مدیریت کل.
  List<PlanModel> _plansInCurrentScope(List<PlanModel> plans) {
    final (centerId, regionId) = _scope;
    if (centerId != null && centerId > 0) {
      return plans.where((p) => p.centerId == centerId).toList();
    }
    if (centerId == -1 && regionId != null && regionId > 0) {
      return plans
          .where((p) => p.regionId == regionId && p.centerId == null)
          .toList();
    }
    // مدیریت کل (center=-1, region=0) یا دامنه نامشخص: همان پاسخ API
    return plans;
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = '';
      });
    }
    final (centerId, regionId) = _scope;
    try {
      final fetched = await _service.listPlans(
        centerId: centerId,
        regionId: regionId,
      );
      if (!mounted) return;
      final plans = _plansInCurrentScope(fetched);
      final accents = _atelierAccents(context);
      setState(() {
        _rawPlans = plans;
        _allPlans = [
          for (var i = 0; i < plans.length; i++)
            _PlanData.fromApi(plans[i], accent: accents[i % accents.length]),
        ];
        _loading = false;
      });
      _applyFilter();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is CommerceApiException ? e.message : 'خطا در دریافت پلن‌ها';
      });
    }
  }

  void _applyFilter() {
    setState(() {
      final q = _searchQuery.trim().toLowerCase();
      _filteredPlans
        ..clear()
        ..addAll(
          _allPlans.where((p) {
            if (q.isNotEmpty && !p.title.toLowerCase().contains(q)) {
              return false;
            }
            if (_fType == 'PLAN' && p.type != _PlanType.plan) return false;
            if (_fType == 'ADDON' && p.type != _PlanType.addon) return false;
            if (_fStatus == 'ACTIVE' && p.status != _PlanStatus.active) {
              return false;
            }
            if (_fStatus == 'INACTIVE' && p.status != _PlanStatus.inactive) {
              return false;
            }
            if (_fVisibility == 'PUBLIC' && p.badgePrivate) return false;
            if (_fVisibility == 'PRIVATE' && !p.badgePrivate) return false;
            if (_fAudience.isNotEmpty &&
                p.audience != _audienceFa(_fAudience)) {
              return false;
            }
            return true;
          }),
        );

      if (_filteredPlans.isEmpty) {
        _selectedId = 0;
      } else if (!_filteredPlans.any((p) => p.id == _selectedId)) {
        _selectedId = _filteredPlans.first.id;
        _mobilePage = 0;
        if (_mobilePager.hasClients) {
          _mobilePager.jumpToPage(0);
        }
      }
    });
  }

  static String _audienceFa(String a) => switch (a) {
        'CUSTOMER' => 'متقاضیان',
        'USER' => 'کاربران',
        'CENTER' => 'مراکز',
        'REGION' => 'مناطق',
        _ => a,
      };

  _PlanData? get _selected {
    for (final p in _filteredPlans) {
      if (p.id == _selectedId) return p;
    }
    return _filteredPlans.isEmpty ? null : _filteredPlans.first;
  }

  void _showToast(String message) {
    ToastService().showSuccessGlobal(message);
  }

  Future<void> _onCreateTap() async {
    final created = await DialogKit.show<bool>(
      context,
      (_) => const CreatePlanWizardDialog(),
    );
    if (created == true) {
      _showToast('پلن جدید ساخته شد');
      await _load();
    }
  }

  void _onView(_PlanData plan) {
    final raw = _rawPlans.where((p) => p.id == plan.id).firstOrNull;
    showPlanDetailsDialog(
      context,
      planId: plan.id,
      title: plan.title,
      code: raw?.code ?? '',
    );
  }

  void _onSubscribers(_PlanData plan) {
    showPlanSubscribersDialog(context, planId: plan.id, planTitle: plan.title);
  }

  Future<void> _onClone(_PlanData plan) async {
    final raw = _rawPlans.where((p) => p.id == plan.id).firstOrNull;
    if (raw == null) return;
    final ok = await showPlanCloneDialog(context, raw);
    if (ok == true) {
      _showToast('نسخهٔ جدید پلن ساخته شد');
      await _load();
    }
  }

  Future<void> _onDeactivate(
    _PlanData plan, {
    bool hideFromSale = false,
  }) async {
    final r = await showAdminConfirm(
      context,
      title: hideFromSale ? 'پنهان کردن از فروش' : 'غیرفعال کردن پلن',
      message: hideFromSale
          ? 'پلن «${plan.title}» از فروشگاه عمومی پنهان می‌شود. اشتراک‌های فعال دست‌نخورده می‌مانند.'
          : 'پلن «${plan.title}» غیرفعال می‌شود. خرید جدید مسدود و اشتراک‌های قبلی حفظ می‌شوند.',
      confirmLabel: hideFromSale ? 'پنهان کن' : 'غیرفعال کن',
      danger: !hideFromSale,
      icon: hideFromSale
          ? Icons.visibility_off_outlined
          : Icons.power_settings_new_rounded,
    );
    if (!r.confirmed) return;
    final (centerId, regionId) = _scope;
    try {
      await _service.updatePlan(
        plan.id,
        {
          if (hideFromSale) 'is_public': false,
          if (!hideFromSale) 'is_active': false,
        },
        centerId: centerId,
        regionId: regionId,
      );
      if (!mounted) return;
      ToastService().showSuccessGlobal('وضعیت پلن به‌روزرسانی شد');
      await _load();
    } catch (e) {
      if (!mounted) return;
      final code = e is CommerceApiException ? e.code : '';
      if (code == 'PLAN_IMMUTABLE_AFTER_SALE') {
        _onClone(plan);
      } else {
        ToastService().showErrorGlobal(
          e is CommerceApiException
              ? CommerceErrorHandler.messageFor(e)
              : 'خطا در به‌روزرسانی وضعیت پلن',
        );
      }
    }
  }

  Future<void> _onDelete(_PlanData plan) async {
    if (plan.locked) return;
    final result = await showAdminConfirm(
      context,
      title: 'حذف پلن',
      message:
          'پلن «${plan.title}» برای همیشه حذف می‌شود. فقط پلنی که هیچ اشتراک یا سفارشی ندارد قابل حذف است.',
      confirmLabel: 'حذف پلن',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!result.confirmed) return;

    final (centerId, regionId) = _scope;
    try {
      await _service.deletePlan(
        plan.id,
        centerId: centerId,
        regionId: regionId,
      );
      if (!mounted) return;
      ToastService().showSuccessGlobal('پلن حذف شد');
      await _load();
    } catch (e) {
      if (!mounted) return;
      final message = e is CommerceApiException
          ? CommerceErrorHandler.messageFor(e)
          : 'حذف پلن انجام نشد';
      ToastService().showErrorGlobal(message);
      await _load();
    }
  }

  void _onMore(_PlanData plan) {
    showAdminDialog<void>(
      context,
      title: 'عملیات بیشتر',
      subtitle: plan.title,
      icon: Icons.more_horiz_rounded,
      width: 420,
      height: plan.locked ? 330 : 390,
      body: Builder(
        builder: (inner) => Material(
          type: MaterialType.transparency,
          child: ListView(
            children: [
              ListTile(
                leading: const Icon(Icons.visibility_outlined, size: 20),
                title: const Text('مشاهده جزئیات'),
                onTap: () {
                  Navigator.of(inner).pop();
                  _onView(plan);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_all_outlined, size: 20),
                title: const Text('کپی / نسخهٔ جدید'),
                onTap: () {
                  Navigator.of(inner).pop();
                  _onClone(plan);
                },
              ),
              ListTile(
                leading: const Icon(Icons.storefront_outlined, size: 20),
                title: const Text('پنهان کردن از فروش'),
                onTap: () {
                  Navigator.of(inner).pop();
                  _onDeactivate(plan, hideFromSale: true);
                },
              ),
              ListTile(
                leading: const Icon(Icons.power_settings_new_rounded, size: 20),
                title: const Text('غیرفعال کردن پلن'),
                onTap: () {
                  Navigator.of(inner).pop();
                  _onDeactivate(plan);
                },
              ),
              if (!plan.locked)
                ListTile(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: inner.error,
                  ),
                  title: Text(
                    'حذف پلن استفاده‌نشده',
                    style: TextStyle(color: inner.error),
                  ),
                  onTap: () {
                    Navigator.of(inner).pop();
                    _onDelete(plan);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _hasFilters =>
      _fAudience.isNotEmpty ||
      _fType.isNotEmpty ||
      _fStatus.isNotEmpty ||
      _fVisibility.isNotEmpty ||
      _searchQuery.trim().isNotEmpty;

  void _clearFilters() {
    _fAudience = '';
    _fType = '';
    _fStatus = '';
    _fVisibility = '';
    _searchQuery = '';
    _searchCtrl.clear();
    _applyFilter();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 760;
    final topPad = width < 576 ? 12.0 : 0.0;
    final footer = _footerClearance(context);
    final fabBottom = 14.0 + footer;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Padding(
          padding: EdgeInsets.fromLTRB(
            isMobile ? 8 : 12,
            topPad,
            isMobile ? 8 : 12,
            isMobile ? 0 : 12,
          ),
          child: ShadowContainer(
            showHeader: false,
            contentPadding: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(isMobile ? 10 : 14),
              child: ColoredBox(
                color: context.atelierCanvas,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: _StageAtmosphere(grid: context.atelierGrid),
                    ),
                    CommerceFeedbackBody(
                      loading: _loading,
                      error: _error,
                      isEmpty: !_loading &&
                          _error.isEmpty &&
                          _filteredPlans.isEmpty &&
                          !_hasFilters,
                      emptyText: 'هیچ پلنی ثبت نشده است',
                      onRetry: _load,
                      child: isMobile
                          ? _buildMobile(footer)
                          : _buildDesktop(),
                    ),
                    Positioned(
                      left: 14,
                      bottom: fabBottom,
                      child: _OrbitCreate(onTap: _onCreateTap),
                    ),
                    if (_commandOpen)
                      Positioned.fill(
                        child: _CommandOverlay(
                          controller: _searchCtrl,
                          onSearchChanged: _onSearchChanged,
                          audience: _fAudience,
                          type: _fType,
                          status: _fStatus,
                          visibility: _fVisibility,
                          hasFilters: _hasFilters,
                          onAudience: (v) {
                            _fAudience = v;
                            _applyFilter();
                          },
                          onType: (v) {
                            _fType = v;
                            _applyFilter();
                          },
                          onStatus: (v) {
                            _fStatus = v;
                            _applyFilter();
                          },
                          onVisibility: (v) {
                            _fVisibility = v;
                            _applyFilter();
                          },
                          onClear: _clearFilters,
                          onClose: () => setState(() => _commandOpen = false),
                        ),
                      ),
                    Positioned(
                      right: 14,
                      bottom: fabBottom,
                      child: _CommandTrigger(
                        active: _hasFilters || _commandOpen,
                        onTap: () => setState(() => _commandOpen = true),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktop() {
    final selected = _selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LedgerBar(plans: _allPlans),
        Expanded(
          child: _filteredPlans.isEmpty
              ? _EmptyFilterHint(onClear: _clearFilters)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // راست: فهرست
                    SizedBox(
                      width: 260,
                      child: _PlanIndex(
                        plans: _filteredPlans,
                        selectedId: selected?.id ?? 0,
                        onSelect: (p) {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedId = p.id);
                        },
                      ),
                    ),
                    // وسط/راستِ استیج: اطلاعات ادمین
                    Expanded(
                      flex: 11,
                      child: selected == null
                          ? const SizedBox.shrink()
                          : _PlanInfoPanel(
                              plan: selected,
                              index: _filteredPlans
                                      .indexWhere((p) => p.id == selected.id) +
                                  1,
                              total: _filteredPlans.length,
                              onView: _onView,
                              onClone: _onClone,
                              onDeactivate: _onDeactivate,
                              onMore: _onMore,
                              onSubscribers: _onSubscribers,
                            ),
                    ),
                    // چپ: پیش‌نمایش کارت موبایل برای کاربر
                    SizedBox(
                      width: 380,
                      child: selected == null
                          ? const SizedBox.shrink()
                          : _UserPreviewPane(
                              plan: selected,
                              index: _filteredPlans
                                      .indexWhere((p) => p.id == selected.id) +
                                  1,
                              total: _filteredPlans.length,
                              onView: _onView,
                              onClone: _onClone,
                              onDeactivate: _onDeactivate,
                              onMore: _onMore,
                              onSubscribers: _onSubscribers,
                            ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildMobile(double footer) {
    // فاصله پایین فقط برای فوتر + FAB؛ کارت بقیهٔ ارتفاع را می‌گیرد.
    final bottomPad = footer + 56;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LedgerBar(plans: _allPlans, compact: true),
        Expanded(
          child: _filteredPlans.isEmpty
              ? _EmptyFilterHint(onClear: _clearFilters)
              : Padding(
                  padding: EdgeInsets.only(bottom: bottomPad),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: PageView.builder(
                          controller: _mobilePager,
                          itemCount: _filteredPlans.length,
                          onPageChanged: (i) {
                            setState(() {
                              _mobilePage = i;
                              _selectedId = _filteredPlans[i].id;
                            });
                          },
                          itemBuilder: (context, i) {
                            final plan = _filteredPlans[i];
                            final active = i == _mobilePage;
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                              child: AnimatedScale(
                                scale: active ? 1 : 0.985,
                                duration: const Duration(milliseconds: 200),
                                child: _PlanPoster(
                                  plan: plan,
                                  index: i + 1,
                                  total: _filteredPlans.length,
                                  onView: _onView,
                                  onClone: _onClone,
                                  onDeactivate: _onDeactivate,
                                  onMore: _onMore,
                                  onSubscribers: _onSubscribers,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 6),
                      _PagerDots(
                        count: _filteredPlans.length,
                        index: _mobilePage,
                        accent: _filteredPlans.isEmpty
                            ? context.primary500
                            : _filteredPlans[_mobilePage.clamp(
                                0,
                                _filteredPlans.length - 1,
                              )].accent,
                      ),
                      const SizedBox(height: 4),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

// ============================================================
// اتمسفر
// ============================================================

class _StageAtmosphere extends StatelessWidget {
  const _StageAtmosphere({required this.grid});

  final Color grid;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _AtmospherePainter(
        canvas: context.atelierCanvas,
        soft: context.studioSoft,
        primary: context.primary500,
        secondary: context.ledgerIndigo,
        grid: grid,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _AtmospherePainter extends CustomPainter {
  _AtmospherePainter({
    required this.canvas,
    required this.soft,
    required this.primary,
    required this.secondary,
    required this.grid,
  });

  final Color canvas;
  final Color soft;
  final Color primary;
  final Color secondary;
  final Color grid;

  @override
  void paint(Canvas canvasCtx, Size size) {
    final base = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [canvas, soft, canvas],
      ).createShader(Offset.zero & size);
    canvasCtx.drawRect(Offset.zero & size, base);

    final glow = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 80);
    glow.color = primary.withValues(alpha: 0.07);
    canvasCtx.drawCircle(
      Offset(size.width * 0.12, size.height * 0.18),
      160,
      glow,
    );
    glow.color = secondary.withValues(alpha: 0.06);
    canvasCtx.drawCircle(
      Offset(size.width * 0.88, size.height * 0.78),
      180,
      glow,
    );

    final line = Paint()
      ..color = grid
      ..strokeWidth = 1;
    const step = 44.0;
    for (double x = 0; x < size.width; x += step) {
      canvasCtx.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (double y = 0; y < size.height; y += step) {
      canvasCtx.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(covariant _AtmospherePainter oldDelegate) =>
      oldDelegate.canvas != canvas || oldDelegate.grid != grid;
}

// ============================================================
// لجر
// ============================================================

class _LedgerBar extends StatelessWidget {
  const _LedgerBar({required this.plans, this.compact = false});

  final List<_PlanData> plans;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final total = plans.length;
    final active = plans.where((p) => p.status == _PlanStatus.active).length;
    final sold = plans.where((p) => p.locked).length;
    final addons = plans.where((p) => p.type == _PlanType.addon).length;

    final entries = [
      (CommerceFormat.qty(total), 'کل', context.primary500),
      (CommerceFormat.qty(active), 'فعال', context.success),
      (CommerceFormat.qty(sold), 'فروخته', context.ledgerCoral),
      (CommerceFormat.qty(addons), 'افزونه', context.ledgerIndigo),
    ];

    return Container(
      padding: EdgeInsets.fromLTRB(
        compact ? 14 : 20,
        compact ? 12 : 14,
        compact ? 14 : 20,
        compact ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: context.atelierSurface.withValues(alpha: 0.72),
        border: Border(
          bottom: BorderSide(color: context.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Text(
            'آتلیه پلن',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: compact ? 13 : 14,
              fontWeight: FontWeight.w800,
              color: context.atelierInk,
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            width: 1,
            height: 20,
            color: context.outlineVariant,
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (int i = 0; i < entries.length; i++) ...[
                    if (i > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          '·',
                          style: TextStyle(
                            color: context.onSurfaceVariant,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    _LedgerStat(
                      value: entries[i].$1,
                      label: entries[i].$2,
                      color: entries[i].$3,
                      compact: compact,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LedgerStat extends StatelessWidget {
  const _LedgerStat({
    required this.value,
    required this.label,
    required this.color,
    required this.compact,
  });

  final String value;
  final String label;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: compact ? 18 : 22,
            fontWeight: FontWeight.w900,
            color: color,
            height: 1,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: context.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// ایندکس
// ============================================================

class _PlanIndex extends StatelessWidget {
  const _PlanIndex({
    required this.plans,
    required this.selectedId,
    required this.onSelect,
  });

  final List<_PlanData> plans;
  final int selectedId;
  final ValueChanged<_PlanData> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.atelierRail,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 80),
        itemCount: plans.length,
        itemBuilder: (context, i) {
          final plan = plans[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _IndexTile(
              index: i + 1,
              plan: plan,
              selected: plan.id == selectedId,
              onTap: () => onSelect(plan),
            ),
          );
        },
      ),
    );
  }
}

class _IndexTile extends StatefulWidget {
  const _IndexTile({
    required this.index,
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final _PlanData plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_IndexTile> createState() => _IndexTileState();
}

class _IndexTileState extends State<_IndexTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
          decoration: BoxDecoration(
            color: widget.selected
                ? context.atelierRailActive
                : _hover
                    ? context.primary50
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.selected
                  ? plan.accent.withValues(alpha: 0.45)
                  : context.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 26,
                child: Text(
                  '${widget.index}'.padLeft(2, '0'),
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: widget.selected
                        ? plan.accent
                        : context.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: context.atelierInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${plan.price} · ${plan.audience}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: plan.status == _PlanStatus.active
                      ? context.success
                      : context.error,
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
// دسکتاپ: پنل اطلاعات (راست) + پیش‌نمایش کارت موبایل (چپ)
// ============================================================

class _PlanInfoPanel extends StatelessWidget {
  const _PlanInfoPanel({
    required this.plan,
    required this.index,
    required this.total,
    required this.onView,
    required this.onClone,
    required this.onDeactivate,
    required this.onMore,
    required this.onSubscribers,
  });

  final _PlanData plan;
  final int index;
  final int total;
  final void Function(_PlanData) onView;
  final void Function(_PlanData) onClone;
  final void Function(_PlanData) onDeactivate;
  final void Function(_PlanData) onMore;
  final void Function(_PlanData) onSubscribers;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      child: KeyedSubtree(
        key: ValueKey('info-${plan.id}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 72),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            decoration: BoxDecoration(
              color: context.atelierSurface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: context.outlineVariant),
              boxShadow: [
                BoxShadow(
                  color: context.cardShadowColor.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'پلن ${'$index'.padLeft(2, '0')} / ${'$total'.padLeft(2, '0')}',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: plan.accent,
                      ),
                    ),
                    const Spacer(),
                    if (plan.locked)
                      _Stamp(
                        label: 'فروخته‌شده',
                        color: context.ledgerCoral,
                      ),
                    if (plan.status == _PlanStatus.inactive) ...[
                      if (plan.locked) const SizedBox(width: 8),
                      _Stamp(label: 'غیرفعال', color: context.error),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  plan.title,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: context.atelierInk,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  plan.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13.5,
                    height: 1.5,
                    color: context.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                _GiantPrice(plan: plan),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MetaPill(
                      label: plan.status == _PlanStatus.active
                          ? 'فعال'
                          : 'غیرفعال',
                      color: plan.status == _PlanStatus.active
                          ? context.success
                          : context.error,
                    ),
                    _MetaPill(label: plan.badge, color: context.primary500),
                    _MetaPill(
                      label: plan.audience,
                      color: context.onSurfaceVariant,
                    ),
                    _MetaPill(
                      label:
                          plan.type == _PlanType.addon ? 'افزونه' : 'اشتراک',
                      color: context.ledgerIndigo,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: SingleChildScrollView(
                    child: _FeatureManifest(
                      features: plan.features,
                      accent: plan.accent,
                      fallback: plan.audience,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _ActionDock(
                  plan: plan,
                  onView: onView,
                  onClone: onClone,
                  onDeactivate: onDeactivate,
                  onMore: onMore,
                  onSubscribers: onSubscribers,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UserPreviewPane extends StatelessWidget {
  const _UserPreviewPane({
    required this.plan,
    required this.index,
    required this.total,
    required this.onView,
    required this.onClone,
    required this.onDeactivate,
    required this.onMore,
    required this.onSubscribers,
  });

  final _PlanData plan;
  final int index;
  final int total;
  final void Function(_PlanData) onView;
  final void Function(_PlanData) onClone;
  final void Function(_PlanData) onDeactivate;
  final void Function(_PlanData) onMore;
  final void Function(_PlanData) onSubscribers;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 12, 16, 72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Row(
              children: [
                Icon(
                  Icons.phone_iphone_rounded,
                  size: 16,
                  color: context.primary500,
                ),
                const SizedBox(width: 6),
                Text(
                  'پیش‌نمایش کاربر',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: context.atelierInk,
                  ),
                ),
                const Spacer(),
                Text(
                  'کارت موبایل',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: _PlanPoster(
                  plan: plan,
                  index: index,
                  total: total,
                  onView: onView,
                  onClone: onClone,
                  onDeactivate: onDeactivate,
                  onMore: onMore,
                  onSubscribers: onSubscribers,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GiantPrice extends StatelessWidget {
  const _GiantPrice({required this.plan});

  final _PlanData plan;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (plan.oldPrice != '-')
          Text(
            plan.oldPrice,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              decoration: TextDecoration.lineThrough,
              color: context.onSurfaceVariant,
            ),
          ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                plan.price,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: plan.isFree ? 44 : 40,
                  fontWeight: FontWeight.w900,
                  color: plan.accent,
                  height: 0.95,
                ),
              ),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  plan.isFree ? plan.period : 'تومان / ${plan.period}',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeatureManifest extends StatelessWidget {
  const _FeatureManifest({
    required this.features,
    required this.accent,
    required this.fallback,
  });

  final List<String> features;
  final Color accent;
  final String fallback;

  @override
  Widget build(BuildContext context) {
    final items = features.isEmpty ? [fallback] : features;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'بیانیهٔ قابلیت‌ها',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
            color: accent,
          ),
        ),
        const SizedBox(height: 10),
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  '${i + 1}'.padLeft(2, '0'),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                    color: accent.withValues(alpha: 0.75),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  items[i],
                  softWrap: true,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0,
                    color: context.atelierInk,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = accent.withValues(alpha: 0.35);
    final r = math.min(size.width, size.height) * 0.42;
    canvas.drawCircle(center, r, paint);
    paint.color = accent.withValues(alpha: 0.18);
    canvas.drawCircle(center, r * 1.25, paint);
    final dot = Paint()..color = accent;
    for (var i = 0; i < 10; i++) {
      final a = (i / 10) * math.pi * 2;
      canvas.drawCircle(
        Offset(center.dx + math.cos(a) * r * 1.25, center.dy + math.sin(a) * r * 1.25),
        1.5,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) =>
      oldDelegate.accent != accent;
}

// ============================================================
// پوستر موبایل — فول ارتفاع
// ============================================================

class _PlanPoster extends StatelessWidget {
  const _PlanPoster({
    required this.plan,
    required this.index,
    required this.total,
    required this.onView,
    required this.onClone,
    required this.onDeactivate,
    required this.onMore,
    required this.onSubscribers,
  });

  final _PlanData plan;
  final int index;
  final int total;
  final void Function(_PlanData) onView;
  final void Function(_PlanData) onClone;
  final void Function(_PlanData) onDeactivate;
  final void Function(_PlanData) onMore;
  final void Function(_PlanData) onSubscribers;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Color.lerp(context.atelierSurface, plan.accent, 0.10)!,
              context.atelierSurface,
              Color.lerp(context.atelierSurface, plan.accent, 0.05)!,
            ],
          ),
          border: Border.all(color: plan.accent.withValues(alpha: 0.38)),
          boxShadow: [
            BoxShadow(
              color: plan.accent.withValues(alpha: 0.16),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: -36,
                left: -28,
                child: CustomPaint(
                  size: const Size(170, 170),
                  painter: _OrbitPainter(accent: plan.accent),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${'$index'.padLeft(2, '0')} / ${'$total'.padLeft(2, '0')}',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0,
                            color: plan.accent,
                          ),
                        ),
                        const Spacer(),
                        if (plan.locked)
                          _Stamp(
                            label: 'فروخته‌شده',
                            color: context.ledgerCoral,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: plan.accent.withValues(alpha: 0.14),
                        border: Border.all(
                          color: plan.accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(plan.icon, size: 24, color: plan.accent),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      plan.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                        color: context.atelierInk,
                        height: 1.2,
                      ),
                    ),
                    if (plan.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        plan.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          letterSpacing: 0,
                          color: context.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      plan.price,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                        color: plan.accent,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      plan.isFree ? plan.period : 'تومان / ${plan.period}',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        letterSpacing: 0,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MetaPill(
                          label: plan.status == _PlanStatus.active
                              ? 'فعال'
                              : 'غیرفعال',
                          color: plan.status == _PlanStatus.active
                              ? context.success
                              : context.error,
                        ),
                        _MetaPill(label: plan.badge, color: context.primary500),
                        _MetaPill(
                          label: plan.audience,
                          color: context.onSurfaceVariant,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.topStart,
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: _FeatureManifest(
                            features: plan.features,
                            accent: plan.accent,
                            fallback: plan.audience,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ActionDock(
                      plan: plan,
                      compact: true,
                      onView: onView,
                      onClone: onClone,
                      onDeactivate: onDeactivate,
                      onMore: onMore,
                      onSubscribers: onSubscribers,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PagerDots extends StatelessWidget {
  const _PagerDots({
    required this.count,
    required this.index,
    required this.accent,
  });

  final int count;
  final int index;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (int i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == index ? 20 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: i == index
                  ? accent
                  : context.outlineVariant,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
      ],
    );
  }
}

// ============================================================
// اسکله اکشن
// ============================================================

class _ActionDock extends StatelessWidget {
  const _ActionDock({
    required this.plan,
    required this.onView,
    required this.onClone,
    required this.onDeactivate,
    required this.onMore,
    required this.onSubscribers,
    this.compact = false,
  });

  final _PlanData plan;
  final void Function(_PlanData) onView;
  final void Function(_PlanData) onClone;
  final void Function(_PlanData) onDeactivate;
  final void Function(_PlanData) onMore;
  final void Function(_PlanData) onSubscribers;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isSold = plan.locked;
    final ghosts = <Widget>[
      if (plan.type == _PlanType.plan)
        _DockGhost(
          label: 'خریداران',
          icon: Icons.people_alt_outlined,
          onTap: () => onSubscribers(plan),
        ),
      _DockGhost(
        label: isSold ? 'نسخه جدید' : 'کپی پلن',
        icon: Icons.copy_all_outlined,
        onTap: () => onClone(plan),
      ),
      if (isSold)
        _DockGhost(
          label: 'غیرفعال',
          icon: Icons.power_settings_new_rounded,
          danger: true,
          onTap: () => onDeactivate(plan),
        ),
    ];
    return Container(
      padding: EdgeInsets.all(compact ? 10 : 12),
      decoration: BoxDecoration(
        color: context.studioSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DockPrimary(
            label: 'مشاهده جزئیات',
            accent: plan.accent,
            onTap: () => onView(plan),
          ),
          const SizedBox(height: 8),
          if (compact)
            Row(
              children: [
                for (int i = 0; i < ghosts.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: ghosts[i]),
                ],
              ],
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ghosts,
            ),
        ],
      ),
    );
  }
}

class _DockPrimary extends StatefulWidget {
  const _DockPrimary({
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  State<_DockPrimary> createState() => _DockPrimaryState();
}

class _DockPrimaryState extends State<_DockPrimary> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _hover
                ? Color.lerp(widget.accent, Colors.black, 0.06)
                : widget.accent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: ThemeData.estimateBrightnessForColor(widget.accent) ==
                      Brightness.dark
                  ? Colors.white
                  : context.atelierInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _DockGhost extends StatelessWidget {
  const _DockGhost({
    required this.label,
    required this.icon,
    required this.onTap,
    this.danger = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? context.error : context.onSurfaceVariant;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            color: context.atelierSurface,
            border: Border.all(color: color.withValues(alpha: 0.28)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                    color: color,
                  ),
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
// کنترل‌های شناور
// ============================================================

class _OrbitCreate extends StatefulWidget {
  const _OrbitCreate({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_OrbitCreate> createState() => _OrbitCreateState();
}

class _OrbitCreateState extends State<_OrbitCreate> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            color: context.primary500,
            boxShadow: [
              BoxShadow(
                color: context.primary500.withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, color: context.onPrimary, size: 22),
              ClipRect(
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.centerRight,
                  widthFactor: _hover ? 1 : 0,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      'ایجاد پلن',
                      softWrap: false,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: context.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommandTrigger extends StatelessWidget {
  const _CommandTrigger({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? context.primary500 : context.atelierSurface,
          border: Border.all(
            color: active ? context.primary500 : context.outlineVariant,
          ),
          boxShadow: [
            BoxShadow(
              color: context.cardShadowColor.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Icon(
          Icons.tune_rounded,
          color: active ? context.onPrimary : context.atelierInk,
        ),
      ),
    );
  }
}

class _CommandOverlay extends StatelessWidget {
  const _CommandOverlay({
    required this.controller,
    required this.onSearchChanged,
    required this.audience,
    required this.type,
    required this.status,
    required this.visibility,
    required this.hasFilters,
    required this.onAudience,
    required this.onType,
    required this.onStatus,
    required this.onVisibility,
    required this.onClear,
    required this.onClose,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSearchChanged;
  final String audience;
  final String type;
  final String status;
  final String visibility;
  final bool hasFilters;
  final ValueChanged<String> onAudience;
  final ValueChanged<String> onType;
  final ValueChanged<String> onStatus;
  final ValueChanged<String> onVisibility;
  final VoidCallback onClear;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.atelierInk.withValues(alpha: 0.35),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.atelierSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: context.outlineVariant),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          'فرمان فیلتر',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: context.atelierInk,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: onClose,
                          icon: Icon(
                            Icons.close_rounded,
                            color: context.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    TextField(
                      controller: controller,
                      autofocus: true,
                      onChanged: onSearchChanged,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        color: context.onSurface,
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: 'جستجو در نام پلن یا کد...',
                        hintStyle: TextStyle(
                          fontFamily: 'Vazirmatn',
                          color: context.onSurfaceVariant,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: context.onSurfaceVariant,
                        ),
                        filled: true,
                        fillColor: context.inputBackground,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SegGroup(
                      label: 'مخاطب',
                      value: audience,
                      options: const [
                        ('همه', ''),
                        ('متقاضیان', 'CUSTOMER'),
                        ('مراکز', 'CENTER'),
                        ('مناطق', 'REGION'),
                      ],
                      onChanged: onAudience,
                    ),
                    const SizedBox(height: 8),
                    _SegGroup(
                      label: 'نوع',
                      value: type,
                      options: const [
                        ('همه', ''),
                        ('اشتراک', 'PLAN'),
                        ('افزودنی', 'ADDON'),
                      ],
                      onChanged: onType,
                    ),
                    const SizedBox(height: 8),
                    _SegGroup(
                      label: 'وضعیت',
                      value: status,
                      options: const [
                        ('همه', ''),
                        ('فعال', 'ACTIVE'),
                        ('غیرفعال', 'INACTIVE'),
                      ],
                      onChanged: onStatus,
                    ),
                    const SizedBox(height: 8),
                    _SegGroup(
                      label: 'دسترسی',
                      value: visibility,
                      options: const [
                        ('همه', ''),
                        ('عمومی', 'PUBLIC'),
                        ('خصوصی', 'PRIVATE'),
                      ],
                      onChanged: onVisibility,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        if (hasFilters)
                          TextButton(
                            onPressed: onClear,
                            child: Text(
                              'پاک کردن فیلترها',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                color: context.error,
                              ),
                            ),
                          ),
                        const Spacer(),
                        FilledButton(
                          onPressed: onClose,
                          style: FilledButton.styleFrom(
                            backgroundColor: context.primary500,
                            foregroundColor: context.onPrimary,
                          ),
                          child: const Text(
                            'اعمال',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SegGroup extends StatelessWidget {
  const _SegGroup({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<(String, String)> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: context.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (text, val) in options)
              GestureDetector(
                onTap: () => onChanged(val),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: value == val
                        ? context.primary500.withValues(alpha: 0.12)
                        : context.inputBackground,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: value == val
                          ? context.primary500
                          : context.outlineVariant,
                    ),
                  ),
                  child: Text(
                    text,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: value == val
                          ? context.primary500
                          : context.onSurface,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        color: color.withValues(alpha: 0.1),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.08,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 1.5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _EmptyFilterHint extends StatelessWidget {
  const _EmptyFilterHint({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.filter_alt_off_rounded,
            size: 40,
            color: context.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            'نتیجه‌ای با این فیلتر نیست',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: context.atelierInk,
            ),
          ),
          TextButton(
            onPressed: onClear,
            child: Text(
              'پاک کردن فیلترها',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                color: context.primary500,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
