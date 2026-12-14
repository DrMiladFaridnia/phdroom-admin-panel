// lib/app/pages/customer/strictness_result/strictness_result_view.dart
//
// 📌 صفحه «میزان سخت‌گیری» — استایل مدرن دسکتاپ
// - بدون customerId → پیش‌نمایش دمو (تایل داشبورد)
// - با customerId → متصل به API تشخیص سخت‌گیری

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/services/smart_match_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/curved_footer_nav/hatef_footer_scroll_inset.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/pair_analysis_args.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/field_editor_kit.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_kit.dart';

class StrictnessResultView extends StatefulWidget {
  const StrictnessResultView({
    super.key,
    this.customerId,
    this.customerName,
    this.initialData,
  });

  final int? customerId;
  final String? customerName;
  final RedlineDiagnosisResponse? initialData;

  @override
  State<StrictnessResultView> createState() => _StrictnessResultViewState();
}

class _StrictnessResultViewState extends State<StrictnessResultView> {
  final SmartMatchService _service = SmartMatchService();

  bool _loading = false;
  String? _error;
  RedlineDiagnosisResponse? _data;

  final Set<String> _expandedKeys = {};
  final Map<String, List<RedlineRemovedUser>> _usersCache = {};
  final Map<String, int> _usersPage = {};
  final Map<String, bool> _usersHasMore = {};
  final Map<String, bool> _usersLoading = {};
  final Map<String, bool> _usersLoadingMore = {};

  bool get _isApiMode => widget.customerId != null;

  bool get _ownCustomer {
    try {
      return ((Provider.of<AuthProvider>(context, listen: false)).userType == 'customer');
    } catch (_) {
      return false;
    }
  }

  String _usersCacheKey(String direction, String? key) =>
      '$direction:${key ?? '__other__'}';

  Future<void> _loadUsersPage(
    String direction,
    String? key, {
    bool nextPage = false,
  }) async {
    final cacheKey = _usersCacheKey(direction, key);
    final page = nextPage ? (_usersPage[cacheKey] ?? 0) + 1 : 1;
    if (nextPage) {
      _usersLoadingMore[cacheKey] = true;
    } else {
      _usersLoading[cacheKey] = true;
    }
    setState(() {});

    final result = _ownCustomer
        ? await _service.myRedlineDiagnosisUsers(
            direction: direction,
            key: key,
            page: page,
            pageSize: 10,
          )
        : await _service.redlineDiagnosisUsers(
            customerId: widget.customerId ?? 0,
            direction: direction,
            key: key,
            page: page,
            pageSize: 10,
          );
    if (!mounted) return;

    final d = result['success'] == true
        ? (result['data'] as Map<String, dynamic>?)
        : null;
    setState(() {
      _usersLoading[cacheKey] = false;
      _usersLoadingMore[cacheKey] = false;
      if (result['success'] == true && d != null) {
        final fetched =
            (d['users'] as List?)?.cast<RedlineRemovedUser>() ??
            const <RedlineRemovedUser>[];
        _usersPage[cacheKey] = page;
        _usersHasMore[cacheKey] = d['has_more'] as bool? ?? false;
        _usersCache[cacheKey] = nextPage
            ? [...(_usersCache[cacheKey] ?? const []), ...fetched]
            : fetched;
      }
    });
  }

  void _toggleUsers(String direction, String? key) {
    final cacheKey = _usersCacheKey(direction, key);
    setState(() {
      if (_expandedKeys.contains(cacheKey)) {
        _expandedKeys.remove(cacheKey);
      } else {
        _expandedKeys.add(cacheKey);
        if (_isApiMode &&
            !_usersCache.containsKey(cacheKey) &&
            _usersLoading[cacheKey] != true) {
          _loadUsersPage(direction, key);
        }
      }
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _data = widget.initialData;
    } else if (_isApiMode) {
      _load();
    } else {
      _data = _demoData();
    }
  }

  static RedlineDiagnosisResponse _demoData() {
    RedlineBreakdownItem row(
      String key,
      String title,
      String importance,
      int count,
      double percent,
      List<RedlineRemovedUser> users, {
      String? reason,
    }) {
      return RedlineBreakdownItem(
        key: key,
        title: title,
        importance: importance,
        removedCount: count,
        removedPercent: percent,
        topReasons: reason == null
            ? const []
            : [RedlineReasonCount(reason: reason, count: count)],
        users: users,
      );
    }

    const greenUsers = [
      RedlineRemovedUser(
        id: 1,
        name: 'مریم احمدی',
        code: 'P-1403-10121',
        city: 'تهران',
        age: 26,
      ),
      RedlineRemovedUser(
        id: 2,
        name: 'فاطمه مرادی',
        code: 'P-1403-10187',
        city: 'قم',
        age: 28,
      ),
      RedlineRemovedUser(
        id: 3,
        name: 'ندا کیانی',
        code: 'P-1403-11564',
        city: 'کرج',
        age: 27,
      ),
    ];
    const redUsers = [
      RedlineRemovedUser(
        id: 4,
        name: 'علی رضایی',
        code: 'P-1403-11225',
        city: 'تهران',
        age: 32,
      ),
      RedlineRemovedUser(
        id: 5,
        name: 'امیر حسین نظری',
        code: 'P-1403-11428',
        city: 'اصفهان',
        age: 30,
      ),
      RedlineRemovedUser(
        id: 6,
        name: 'محمد مهدی قربانی',
        code: 'P-1403-11357',
        city: 'شیراز',
        age: 28,
      ),
    ];

    return RedlineDiagnosisResponse(
      customerId: 0,
      customerName: 'سارا محمدی',
      strictness: 71,
      strictnessSections: const {
        'health': 65,
        'family': 80,
        'appearance': 55,
        'income': 70,
        'education': 65,
        'job': 60,
        'faith': 75,
      },
      summary: const RedlineDiagnosisSummary(
        totalCandidates: 60,
        ownRedlinesRemoved: 20,
        candidateRedlinesRemoved: 10,
        passed: 12,
        ownRemovedPercent: 33.3,
      ),
      ownBreakdown: [
        row('religion', 'اعتقادات دینی', 'خیلی بالا', 20, 33, greenUsers),
        row('job_stability', 'ثبات شغلی', 'بالا', 15, 24, const []),
        row('education', 'تحصیلات', 'بالا', 12, 19, const []),
        row('income', 'درآمد', 'متوسط', 8, 13, const []),
        row('health', 'سلامت جسمی و روحی', 'متوسط', 5, 8, const []),
        row('taste', 'سلیقه و علایق', 'کم', 4, 6, const []),
      ],
      candidateBreakdown: [
        row(
          'beliefs',
          'دین و اعتقادات',
          'خط قرمز',
          15,
          33,
          redUsers,
          reason: 'با باورهای من همخوانی ندارد',
        ),
        row(
          'job',
          'وضعیت شغلی',
          'خط قرمز',
          12,
          26,
          const [],
          reason: 'شغل پایدار و مناسب نیست',
        ),
        row(
          'finance',
          'وضعیت مالی',
          'خط قرمز',
          10,
          21,
          const [],
          reason: 'درآمد کافی ندارد',
        ),
        row(
          'look',
          'ظاهر و استایل',
          'خط قرمز',
          7,
          15,
          const [],
          reason: 'از نظر ظاهری مطابق سلیقه نیست',
        ),
        row(
          'family',
          'خانواده و فرهنگ',
          'خط قرمز',
          3,
          6,
          const [],
          reason: 'فرهنگ خانوادگی متفاوت است',
        ),
      ],
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = _ownCustomer
        ? await _service.myRedlineDiagnosis()
        : await _service.redlineDiagnosis(customerId: widget.customerId ?? 0);
    if (!mounted) return;
    if (result['success'] == true) {
      setState(() {
        _data = result['data'] as RedlineDiagnosisResponse?;
        _loading = false;
      });
    } else {
      setState(() {
        _error = result['error'] as String? ?? 'خطا در دریافت تشخیص سخت‌گیری';
        _loading = false;
      });
    }
  }

  Future<void> _refreshData() async {
    final result = _ownCustomer
        ? await _service.myRedlineDiagnosis()
        : await _service.redlineDiagnosis(customerId: widget.customerId ?? 0);
    if (!mounted) return;
    if (result['success'] == true) {
      setState(() {
        _data = result['data'] as RedlineDiagnosisResponse?;
        _usersCache.clear();
        _usersPage.clear();
        _usersHasMore.clear();
        for (final key in _expandedKeys.toList()) {
          final parts = key.split(':');
          if (parts.length == 2) {
            _loadUsersPage(parts[0], parts[1] == '__other__' ? null : parts[1]);
          }
        }
      });
    }
  }

  bool _editBusy = false;

  Future<void> _editPriority(RedlineBreakdownItem item) async {
    final customerId = widget.customerId ?? 0;
    if (!_ownCustomer && customerId <= 0) {
      ToastService().showErrorGlobal('متقاضی برای ویرایش مشخص نیست');
      return;
    }
    final group = findPriorityGroupForKey(item.key);
    if (group == null) {
      ToastService().showErrorGlobal('این معیار قابل ویرایش نیست');
      return;
    }
    if (_editBusy) return;
    _editBusy = true;
    final priorityRaw = await fetchAdminPriorityRaw(
      customerId,
      ownCustomer: _ownCustomer,
    );
    _editBusy = false;
    if (!mounted) return;

    final spec = prioritySpecForGroup(
      group,
      extra: priorityRaw,
      isOwnCase: _ownCustomer,
      customerId: customerId,
    );
    await openFieldSpecEditor(context, spec, priorityRaw, () {
      if (mounted) _refreshData();
    });
  }

  Future<void> _editImportance(RedlineBreakdownItem item) async {
    final customerId = widget.customerId ?? 0;
    final key = item.key;
    if (!_ownCustomer && customerId <= 0) {
      ToastService().showErrorGlobal('متقاضی برای ویرایش مشخص نیست');
      return;
    }
    if (key == null) {
      ToastService().showErrorGlobal('این معیار قابل ویرایش نیست');
      return;
    }
    if (_editBusy) return;
    _editBusy = true;
    final priorityRaw = await fetchAdminPriorityRaw(
      customerId,
      ownCustomer: _ownCustomer,
    );
    _editBusy = false;
    if (!mounted) return;

    final group = findPriorityGroupForKey(key);
    final spec = group != null
        ? importanceSpecForGroup(
            group,
            isOwnCase: _ownCustomer,
            customerId: customerId,
          )
        : importanceSpecForKey(
            key,
            item.title,
            customerId: customerId,
            isOwnCase: _ownCustomer,
          );
    await openFieldSpecEditor(context, spec, priorityRaw, () {
      if (mounted) _refreshData();
    });
  }

  void _openPairAnalysis(RedlineRemovedUser user) {
    context.push(
      '/customer-dashboard/pair-analysis',
      extra: PairAnalysisArgs(
        customerAId: widget.customerId ?? 0,
        customerBId: user.id,
      ),
    );
  }

  List<(String, int, Color)> get _categories {
    final sections = _data?.strictnessSections ?? const {};
    double? pick(String key) => sections[key];
    return [
      ('سلامت', (pick('health') ?? 0).round(), context.blueColor),
      ('خانواده', (pick('family') ?? 0).round(), context.redColor),
      ('ظاهر', (pick('appearance') ?? 0).round(), context.cyan),
      ('درآمد', (pick('income') ?? 0).round(), context.orangeColor),
      ('تحصیلات', (pick('education') ?? 0).round(), context.purpleColor),
      ('شغل', (pick('job') ?? 0).round(), context.info),
      ('دین', (pick('faith') ?? 0).round(), context.greenColor),
    ];
  }

  List<RedlineBreakdownItem> get _greenItems => _data?.ownBreakdown ?? const [];
  List<RedlineBreakdownItem> get _redItems =>
      _data?.candidateBreakdown ?? const [];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 768;

    final footerPad = hatefAdminFooterScrollPad(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.palette.scaffoldBackground,
        body: SrAmbient(
          compact: compact,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              16,
              width >= 576 ? 0 : 14,
              16,
              24 + footerPad,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isApiMode) ...[
                  SrPageHeader(
                    title: 'میزان سخت‌گیری',
                    subtitle: widget.customerName ?? '',
                    onClose: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/customer-dashboard');
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                ],
                if (_loading)
                  const SrLoadingCard()
                else if (_error != null)
                  SrErrorCard(message: _error!, onRetry: _load)
                else ...[
                  SrHeroBoard(
                    strictness: _data!.strictness.round(),
                    ownRemoved: _data!.summary.ownRedlinesRemoved,
                    candidateRemoved: _data!.summary.candidateRedlinesRemoved,
                    passed: _data!.summary.passed,
                    totalCandidates: _data!.summary.totalCandidates,
                    compact: compact,
                  ),
                  const SizedBox(height: 16),
                  SrCriteriaBoard(categories: _categories, compact: compact),
                  const SizedBox(height: 16),
                  _buildMainSection(width),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMainSection(double width) {
    final green = SrBreakdownPanel(
      title: 'حذف گزینه‌ها با اولویت‌های متقاضی',
      subtitle: 'تأثیر اولویت‌های خود متقاضی روی غربال',
      accent: context.greenColor,
      accentSoft: context.greenStatusContainer,
      icon: Icons.bolt_rounded,
      child: _greenBody(),
    );
    final red = SrBreakdownPanel(
      title: 'حذف متقاضی با خط‌قرمزهای گزینه‌ها',
      subtitle: 'خط‌قرمزهایی که طرف مقابل اعمال کرده',
      accent: context.redColor,
      accentSoft: context.redStatusContainer,
      icon: Icons.shield_moon_outlined,
      child: _redBody(),
    );

    if (width >= 1200) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: green),
          const SizedBox(width: 14),
          Expanded(child: red),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [green, const SizedBox(height: 14), red],
    );
  }

  Widget _greenBody() {
    final items = _greenItems;
    if (items.isEmpty) {
      return const SrEmptyState(
text: 'موردی برای نمایش وجود ندارد');
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            _criterionRace(
              direction: 'own',
              index: i,
              item: items[i],
              accent: context.greenColor,
              soft: context.greenStatusContainer,
              showEdit: true,
              showReason: false,
            ),
        ],
      ),
    );
  }

  Widget _redBody() {
    final items = _redItems;
    if (items.isEmpty) {
      return const SrEmptyState(
text: 'موردی برای نمایش وجود ندارد');
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            _criterionRace(
              direction: 'candidate',
              index: i,
              item: items[i],
              accent: context.redColor,
              soft: context.redStatusContainer,
              showEdit: false,
              showReason: true,
            ),
        ],
      ),
    );
  }

  Widget _criterionRace({
    required String direction,
    required int index,
    required RedlineBreakdownItem item,
    required Color accent,
    required Color soft,
    required bool showEdit,
    required bool showReason,
  }) {
    final cacheKey = _usersCacheKey(direction, item.key);
    final expanded = _expandedKeys.contains(cacheKey);
    final reason =
        item.topReasons.isNotEmpty ? item.topReasons.first.reason : null;

    return SrRaceRow(
      index: index,
      title: item.title,
      importance: item.importance,
      count: item.removedCount,
      percent: item.removedPercent,
      accent: accent,
      soft: soft,
      reason: showReason ? reason : null,
      onEdit: showEdit ? () => _editPriority(item) : null,
      onEditImportance: showEdit ? () => _editImportance(item) : null,
      expandChild: _ownCustomer
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SrExpandBar(
                  title: 'گزینه‌های حذف‌شده با این معیار',
                  count: item.removedCount,
                  expanded: expanded,
                  accent: accent,
                  soft: soft,
                  onTap: () => _toggleUsers(direction, item.key),
                ),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 250),
                  crossFadeState: expanded
                      ? CrossFadeState.showFirst
                      : CrossFadeState.showSecond,
                  firstChild: _usersBody(direction, item),
                  secondChild: const SizedBox.shrink(),
                ),
              ],
            ),
    );
  }

  Widget _usersBody(String direction, RedlineBreakdownItem item) {
    if (!_isApiMode) return _usersList(item.users);
    final cacheKey = _usersCacheKey(direction, item.key);

    if (_usersLoading[cacheKey] == true &&
        (_usersCache[cacheKey] ?? const []).isEmpty) {
      return const SizedBox(
        height: 64,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    final users = _usersCache[cacheKey] ?? const <RedlineRemovedUser>[];
    final hasMore = _usersHasMore[cacheKey] == true;
    return Column(
      children: [
        _usersList(users),
        if (hasMore)
          InkWell(
            onTap: _usersLoadingMore[cacheKey] == true
                ? null
                : () => _loadUsersPage(direction, item.key, nextPage: true),
            child: Container(
              height: 42,
              alignment: Alignment.center,
              child: _usersLoadingMore[cacheKey] == true
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 15, color: context.primary500),
                        const SizedBox(width: 4),
                        Text(
                          'مشاهده بیشتر',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: context.primary500,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
      ],
    );
  }

  Widget _usersList(List<RedlineRemovedUser> users) {
    if (users.isEmpty) {
      return const SrEmptyState(
text: 'کاربری ثبت نشده است');
    }
    return Column(
      children: [
        const SizedBox(height: 8),
        for (var i = 0; i < users.length; i++)
          SrUserDesktopRow(
            user: users[i],
            index: i,
            isLast: i == users.length - 1,
            onView: _ownCustomer ? null : () => _openPairAnalysis(users[i]),
          ),
      ],
    );
  }
}
