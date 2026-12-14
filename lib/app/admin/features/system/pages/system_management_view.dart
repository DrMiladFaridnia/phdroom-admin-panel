// lib/app/pages/system/system_management_view.dart
// 🎯 Dart imports:
import 'dart:ui';

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;
import 'package:shamsi_date/shamsi_date.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/system_core_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/app/providers/system_core_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/app/models/system_core_models.dart';
import 'package:smart_admin_app/app/admin/features/system/pages/system_user_activity_dialog.dart';
import 'package:smart_admin_app/app/admin/features/system/pages/system_activity_detail_dialog.dart';
import 'package:smart_admin_app/app/admin/features/system/pages/score_templates_dialog.dart';
import 'package:smart_admin_app/app/admin/features/system/pages/custom_dashboard_view.dart';

// 📌 آیکون‌های چرخشی برای ردیف‌های جدول گزارش کاربران
const List<IconData> _reportUserIcons = [
  Icons.person,
  Icons.person_outline,
  Icons.account_circle,
  Icons.face,
  Icons.face_retouching_natural,
  Icons.badge,
  Icons.assignment_ind,
  Icons.perm_identity,
  Icons.person_pin,
  Icons.people_outline,
];

// ============================================================
// 📌 مدل سبک برای ردیف‌های جدول «فیلتر پیشرفته رویدادها» (Audit Log)
// ⚠️ نام فیلدها بر اساس ساختار AuditLog مدل و رفتار معمول
// AuditLogListSerializer فرض شده است. اگر نام کلیدهای JSON واقعی در
// system_core/serializers.py متفاوت است (مثلاً user_full_name به‌جای
// user.full_name)، فقط کافیست این fromJson را مطابق آن اصلاح کنید.
// ============================================================
class AuditLogEntry {
  final int id;
  final String username;
  final String fullName;
  final String module;
  final String entityType;
  final String entityTitle;
  final int action;
  final String actionDisplay;
  final int status;
  final String statusDisplay;
  final String? ipAddress;
  final String createdAt;

  AuditLogEntry({
    required this.id,
    required this.username,
    required this.fullName,
    required this.module,
    required this.entityType,
    required this.entityTitle,
    required this.action,
    required this.actionDisplay,
    required this.status,
    required this.statusDisplay,
    required this.ipAddress,
    required this.createdAt,
  });

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) {
    final userField = json['user'];
    String username = '';
    String fullName = '';
    if (userField is Map) {
      username = (userField['username'] ?? '').toString();
      fullName =
          (userField['full_name'] ??
                  userField['fullName'] ??
                  userField['name'] ??
                  '')
              .toString();
    } else {
      username = (json['username'] ?? userField ?? '').toString();
      fullName = (json['full_name'] ?? json['user_full_name'] ?? '').toString();
    }

    return AuditLogEntry(
      id: json['id'] ?? 0,
      username: username,
      fullName: fullName,
      module: (json['module'] ?? '').toString(),
      entityType: (json['entity_type'] ?? '').toString(),
      entityTitle: (json['entity_title'] ?? '').toString(),
      action: json['action'] is int
          ? json['action']
          : int.tryParse('${json['action']}') ?? 0,
      actionDisplay: (json['action_display'] ?? json['action_label'] ?? '')
          .toString(),
      status: json['status'] is int
          ? json['status']
          : int.tryParse('${json['status']}') ?? 0,
      statusDisplay: (json['status_display'] ?? json['status_label'] ?? '')
          .toString(),
      ipAddress: json['ip_address']?.toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}

// ============================================================
// 📌 دیالوگ انتخاب تاریخ شمسی (برای فیلتر بازه زمانی گزارش‌ها)
// برگرفته از استایل _JalaliDatePickerDialog پروژه (_region_form_dialog.dart)
// با این تفاوت که هیچ محدودیت «فقط از امروز به بعد» ندارد، چون قرار است
// روی رویدادهای گذشته فیلتر بزنیم.
// ============================================================
class _ReportsJalaliDatePickerDialog extends StatefulWidget {
  final int initialYear;
  final int initialMonth;
  final int initialDay;
  final List<int> yearsList;
  final List<int> monthsList;
  final void Function(int year, int month, int day) onConfirm;

  const _ReportsJalaliDatePickerDialog({
    required this.initialYear,
    required this.initialMonth,
    required this.initialDay,
    required this.yearsList,
    required this.monthsList,
    required this.onConfirm,
  });

  @override
  State<_ReportsJalaliDatePickerDialog> createState() =>
      _ReportsJalaliDatePickerDialogState();
}

class _ReportsJalaliDatePickerDialogState
    extends State<_ReportsJalaliDatePickerDialog> {
  late int _tempYear;
  late int _tempMonth;
  late int _tempDay;
  late List<int> _daysList;

  late FixedExtentScrollController _yearController;
  late FixedExtentScrollController _monthController;
  late FixedExtentScrollController _dayController;

  @override
  void initState() {
    super.initState();
    _tempYear = widget.initialYear;
    _tempMonth = widget.initialMonth;
    _tempDay = widget.initialDay;
    _daysList = _getDaysList(_tempYear, _tempMonth);

    _yearController = FixedExtentScrollController(
      initialItem: widget.yearsList
          .indexOf(_tempYear)
          .clamp(0, widget.yearsList.length - 1),
    );
    _monthController = FixedExtentScrollController(
      initialItem: widget.monthsList
          .indexOf(_tempMonth)
          .clamp(0, widget.monthsList.length - 1),
    );
    _dayController = FixedExtentScrollController(
      initialItem: _daysList.indexOf(_tempDay).clamp(0, _daysList.length - 1),
    );
  }

  @override
  void dispose() {
    _yearController.dispose();
    _monthController.dispose();
    _dayController.dispose();
    super.dispose();
  }

  int _getJalaliMonthDays(int year, int month) {
    if (month <= 6) return 31;
    if (month <= 11) return 30;
    return Jalali(year, month, 1).isLeapYear() ? 30 : 29;
  }

  List<int> _getDaysList(int year, int month) {
    final daysInMonth = _getJalaliMonthDays(year, month);
    return List.generate(daysInMonth, (i) => i + 1);
  }

  String _monthName(int month) {
    const names = [
      'فروردین',
      'اردیبهشت',
      'خرداد',
      'تیر',
      'مرداد',
      'شهریور',
      'مهر',
      'آبان',
      'آذر',
      'دی',
      'بهمن',
      'اسفند',
    ];
    return names[month - 1];
  }

  void _updateDayList() {
    final newDays = _getDaysList(_tempYear, _tempMonth);
    if (_tempDay > newDays.length) {
      _tempDay = newDays.length;
    }
    _daysList = newDays;
  }

  void _onYearChanged(int value) {
    setState(() {
      _tempYear = value;
      _updateDayList();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final index = _daysList.indexOf(_tempDay);
        if (index >= 0) _dayController.jumpToItem(index);
      });
    });
  }

  void _onMonthChanged(int value) {
    setState(() {
      _tempMonth = value;
      _updateDayList();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final index = _daysList.indexOf(_tempDay);
        if (index >= 0) _dayController.jumpToItem(index);
      });
    });
  }

  void _onDayChanged(int value) {
    setState(() => _tempDay = value);
  }

  Widget _buildScrollPicker({
    required List<int> items,
    required int selectedValue,
    required String label,
    required FixedExtentScrollController controller,
    required ValueChanged<int> onChanged,
    bool isMonth = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                colorScheme.primary,
                colorScheme.primary.withOpacity(0.8),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 140,
          child: ListWheelScrollView(
            controller: controller,
            itemExtent: 36,
            diameterRatio: 1.2,
            perspective: 0.008,
            offAxisFraction: 0,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (index) {
              if (index >= 0 && index < items.length) onChanged(items[index]);
            },
            children: items.map((item) {
              final isSelected = item == selectedValue;
              return Container(
                alignment: Alignment.center,
                child: Text(
                  isMonth ? _monthName(item) : item.toString().toPersianNumber,
                  style: TextStyle(
                    fontSize: isSelected ? 20 : 16,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                    color: isSelected ? colorScheme.primary : Colors.grey[600],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: isDark ? Colors.grey[900] : Colors.white,
      child: Container(
        width: 380,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colorScheme.primary,
                    colorScheme.primary.withOpacity(0.7),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.calendar_month_outlined,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'انتخاب تاریخ',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildScrollPicker(
                    items: _daysList,
                    selectedValue: _tempDay,
                    label: 'روز',
                    controller: _dayController,
                    onChanged: _onDayChanged,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildScrollPicker(
                    items: widget.monthsList,
                    selectedValue: _tempMonth,
                    label: 'ماه',
                    controller: _monthController,
                    onChanged: _onMonthChanged,
                    isMonth: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildScrollPicker(
                    items: widget.yearsList,
                    selectedValue: _tempYear,
                    label: 'سال',
                    controller: _yearController,
                    onChanged: _onYearChanged,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('انصراف'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      widget.onConfirm(_tempYear, _tempMonth, _tempDay);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('تایید'),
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
// 📌 ترجمه فارسی نام ماژول‌ها و انواع رکورد برای نمایش در فیلترها/جدول
// ⚠️ این نگاشت بر اساس حدس منطقی از نام‌های رایج ماژول‌هاست. اگر مقدار
// واقعی‌ای که از بک‌اند می‌آید در این لیست نبود، همان متن اصلی نمایش داده
// می‌شود؛ کافیست کلید/مقدار جدید را به این Map اضافه کنید.
// ============================================================
const Map<String, String> _kModuleLabelsFa = {
  'user': 'کاربران',
  'users': 'کاربران',
  'user_management': 'مدیریت کاربران',
  'auth': 'احراز هویت',
  'workflow': 'گردش کار',
  'workflows': 'گردش کار',
  'notification': 'اعلان‌ها',
  'notifications': 'اعلان‌ها',
  'score': 'امتیازدهی',
  'scoring': 'امتیازدهی',
  'system': 'سیستم',
  'region': 'موسسه',
  'regions': 'موسسه‌ها',
  'center': 'مرکز',
  'centers': 'مراکز',
  'job': 'کارها',
  'jobs': 'کارها',
  'leaderboard': 'جدول امتیازات',
  'report': 'گزارش',
  'reports': 'گزارش‌ها',
  'audit': 'رویدادها',
  'profile': 'پروفایل',
  'template': 'الگو',
  'templates': 'الگوها',
};

const Map<String, String> _kEntityTypeLabelsFa = {
  'user': 'کاربر',
  'region': 'موسسه',
  'center': 'مرکز',
  'workflow': 'گردش کار',
  'notification': 'اعلان',
  'score': 'امتیاز',
  'score_rule': 'قانون امتیازدهی',
  'template': 'الگو',
  'job': 'کار',
  'system_settings': 'تنظیمات سیستم',
  'role': 'نقش',
  'permission': 'دسترسی',
};

String _faModuleLabel(String raw) => _kModuleLabelsFa[raw.toLowerCase()] ?? raw;

String _faEntityTypeLabel(String raw) =>
    _kEntityTypeLabelsFa[raw.toLowerCase()] ?? raw;

class SystemManagementView extends StatefulWidget {
  const SystemManagementView({super.key});

  /// نگاشت نام مسیرِ روت (آخرین بخش URL مثل `/system/notifications`) به ایندکس تب.
  /// با این جدول صفحه از همان تبِ درست باز می‌شود — قبلاً همهٔ مسیرها روی
  /// تب داشبورد می‌نشستند و «مشاهده همهٔ اعلان‌ها» به صفحه‌ای بی‌ربط می‌رسید.
  static const Map<String, int> _kTabByRouteSegment = {
    'dashboard': 0,
    'audit': 1,
    'workflow': 2,
    'notifications': 3,
    'scheduler': 4,
    'score': 5,
  };

  static int initialTabForPath(String? path) {
    final segment = (path ?? '')
        .split('/')
        .where((s) => s.isNotEmpty)
        .lastOrNull;
    return _kTabByRouteSegment[segment] ?? 0;
  }

  @override
  State<SystemManagementView> createState() => _SystemManagementViewState();
}

class _SystemManagementViewState extends State<SystemManagementView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final SystemCoreService _service = SystemCoreService();

  // ============================================================
  // 📌 State Variables
  // ============================================================
  int _currentPage = 0;
  int _rowsPerPage = 10;
  String _searchQuery = '';
  bool _selectAll = false;
  int _selectedTab = 0;

  // Dashboard
  DashboardStats? _dashboardStats;

  // User Summary (جایگزین Audit)
  List<UserAuditSummaryModel> _userSummaries = [];
  bool _isUserSummaryLoading = false;

  // Workflow
  List<WorkflowInstanceModel> _workflows = [];
  bool _isWorkflowLoading = false;

  // Notifications
  List<NotificationModel> _notifications = [];
  bool _isNotificationLoading = false;

  // Jobs
  List<SchedulerJobModel> _jobs = [];
  bool _isJobLoading = false;

  // Leaderboard
  List<LeaderboardItemModel> _leaderboard = [];
  bool _isLeaderboardLoading = false;

  // ✅ Score Templates برای فیلتر
  List<ScoreTemplateModel> _scoreTemplates = [];
  bool _isScoreTemplatesLoading = false;
  String? _selectedTemplateTitle;
  int _selectedPeriod =
      3; // 1=daily, 2=weekly, 3=monthly, 4=quarterly, 5=yearly

  // دوره‌های زمانی
  final List<Map<String, dynamic>> _periods = [
    {'value': 1, 'label': 'روزانه'},
    {'value': 2, 'label': 'هفتگی'},
    {'value': 3, 'label': 'ماهانه'},
    {'value': 4, 'label': 'فصلانه'},
    {'value': 5, 'label': 'سالانه'},
  ];

  // ============================================================
  // 📌 فیلتر پیشرفته رویدادها (Audit Log) - مرکز، منطقه، بازه زمانی، نوع عملیات
  // ============================================================
  List<AuditLogEntry> _auditLogs = [];
  bool _isAuditLoading = false;
  int _auditCurrentPage = 0; // صفحه‌بندی سمت سرور، جدا از بقیه تب‌ها
  int _auditTotalPages = 1;
  int _auditTotalCount = 0;

  bool _isAuditFilterOptionsLoading = false;
  List<String> _auditModules = [];
  List<String> _auditEntityTypes = [];
  List<int> _auditCenters = [];
  List<int> _auditRegions = [];
  List<Map<String, dynamic>> _auditActions = [];
  List<Map<String, dynamic>> _auditStatuses = [];

  String? _auditFilterModule;
  int? _auditFilterAction;
  String? _auditFilterEntityType;
  int? _auditFilterStatus;
  int? _auditFilterCenterId;
  int? _auditFilterRegionId;
  final TextEditingController _auditSearchController = TextEditingController();

  // ✅ تاریخ شمسی (ویجت انتخاب چرخشی، مثل بقیه اپ - نه ورودی متنی)
  int? _auditDateFromYear;
  int? _auditDateFromMonth;
  int? _auditDateFromDay;
  int? _auditDateToYear;
  int? _auditDateToMonth;
  int? _auditDateToDay;

  // ✅ باز/بسته بودن مستقل هر جدول (پیش‌فرض باز، تا چیزی گم نشه)
  bool _isAuditTableExpanded = true;
  bool _isSessionTableExpanded = true;

  bool _loadsStarted = false;
  bool _tabsReady = false;

  @override
  void initState() {
    super.initState();
    // TabController after didChangeDependencies — ModalRoute/GoRouter inheritables
    // are not safe to read inside initState (web red-screen on /system/scheduler).
    _tabController = TabController(length: 6, initialIndex: 0, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() => _selectedTab = _tabController.index);
        _loadTabData(_tabController.index);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tabsReady) return;
    _tabsReady = true;
    // تب اولیه از مسیر فعلی (مثل /system/notifications|/system/scheduler)
    final routePath = ModalRoute.of(context)?.settings.name;
    final initialTab = SystemManagementView.initialTabForPath(routePath);
    _selectedTab = initialTab;
    if (_tabController.index != initialTab) {
      _tabController.index = initialTab;
    }
  }

  bool get _viewerIsManager {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.user?.isSuperuser == true) return true;
    return auth.roles.any((role) => role.code == 'manager');
  }

  @override
  void dispose() {
    _tabController.dispose();
    _auditSearchController.dispose();
    super.dispose();
  }

  List<String> get _tabTitles => [
    'داشبورد',
    'گزارش‌ها',
    'گردش کار',
    'اعلان‌ها',
    'زمانبندی',
    'امتیازات',
  ];

  // ============================================================
  // 📌 Load Data
  // ============================================================
  Future<void> _loadDashboard() async {
    if (!_viewerIsManager) return;
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final result = await _service.getDashboardSummary(
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!mounted) return;

    if (result['success']) {
      final stats = result['stats'];
      final recentLogs = result['recent_logs'] as List? ?? [];
      final activeWorkflows = result['active_workflows'] as List? ?? [];
      final pendingJobs = result['pending_jobs'] as List? ?? [];
      final notifications = result['notifications'] as List? ?? [];

      setState(() {
        _dashboardStats = stats != null
            ? DashboardStats.fromJson(stats)
            : DashboardStats(
                totalAuditLogs: 0,
                activeWorkflows: 0,
                pendingJobs: 0,
                unreadNotifications: 0,
                totalKpis: 0,
                totalScoreTemplates: 0,
              );
        _userSummaries = recentLogs
            .map((e) => UserAuditSummaryModel.fromJson(e))
            .toList();
        _workflows = activeWorkflows
            .map((e) => WorkflowInstanceModel.fromJson(e))
            .toList();
        _jobs = pendingJobs.map((e) => SchedulerJobModel.fromJson(e)).toList();
        _notifications = notifications
            .map((e) => NotificationModel.fromJson(e))
            .toList();
      });
    }
  }

  Future<void> _loadTabData(int tabIndex) async {
    if (tabIndex != 3 && !_viewerIsManager) return;
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    switch (tabIndex) {
      case 0:
        await _loadDashboard();
        break;
      case 1:
        await _loadUserSummary();
        if (_auditActions.isEmpty && !_isAuditFilterOptionsLoading) {
          await _loadAuditFilterOptions();
        }
        await _loadAuditLogs();
        break;
      case 2:
        await _loadWorkflows(centerProvider.centerId, centerProvider.regionId);
        break;
      case 3:
        await _loadNotifications();
        break;
      case 4:
        await _loadJobs();
        break;
      case 5:
        await _loadScoreTemplates();
        break;
    }
  }

  Future<void> _loadUserSummary() async {
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    setState(() => _isUserSummaryLoading = true);

    final result = await _service.getUserAuditSummary(
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!mounted) return;

    if (result['success']) {
      final sessionsList = result['sessions'];

      if (sessionsList is List && sessionsList.isNotEmpty) {
        setState(() {
          _userSummaries = sessionsList.map((e) {
            return UserAuditSummaryModel.fromJson(e);
          }).toList();
          _isUserSummaryLoading = false;
        });
      } else {
        setState(() {
          _userSummaries = [];
          _isUserSummaryLoading = false;
        });
      }
    } else {
      setState(() => _isUserSummaryLoading = false);
    }
  }

  // ============================================================
  // 📌 گزینه‌های فیلتر پیشرفته (ماژول، عملیات، وضعیت، مرکز، منطقه)
  // ============================================================
  Future<void> _loadAuditFilterOptions() async {
    setState(() => _isAuditFilterOptionsLoading = true);
    final result = await _service.getAuditLogFilterOptions();
    if (!mounted) return;

    if (result['success']) {
      setState(() {
        _auditModules = List<String>.from(result['modules'] ?? []);
        _auditEntityTypes = List<String>.from(result['entityTypes'] ?? []);
        _auditCenters = List<int>.from(result['centers'] ?? []);
        _auditRegions = List<int>.from(result['regions'] ?? []);
        _auditActions = List<Map<String, dynamic>>.from(
          result['actions'] ?? [],
        );
        _auditStatuses = List<Map<String, dynamic>>.from(
          result['statuses'] ?? [],
        );
        _isAuditFilterOptionsLoading = false;
      });
    } else {
      setState(() => _isAuditFilterOptionsLoading = false);
    }
  }

  // ============================================================
  // 📌 بارگذاری رویدادهای Audit Log بر اساس فیلترهای فعال
  // ============================================================
  Future<void> _loadAuditLogs() async {
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    setState(() => _isAuditLoading = true);

    String jalaliToApiString(int? y, int? m, int? d) {
      if (y == null || m == null || d == null) return '';
      return '$y-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
    }

    final result = await _service.getAuditLogs(
      page: _auditCurrentPage + 1,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
      module: _auditFilterModule ?? '',
      action: _auditFilterAction?.toString() ?? '',
      entityType: _auditFilterEntityType ?? '',
      status: _auditFilterStatus?.toString() ?? '',
      search: _auditSearchController.text.trim(),
      dateFrom: jalaliToApiString(
        _auditDateFromYear,
        _auditDateFromMonth,
        _auditDateFromDay,
      ),
      dateTo: jalaliToApiString(
        _auditDateToYear,
        _auditDateToMonth,
        _auditDateToDay,
      ),
      filterCenterId: _auditFilterCenterId,
      filterRegionId: _auditFilterRegionId,
    );

    if (!mounted) return;

    if (result['success']) {
      setState(() {
        _auditLogs = (result['results'] as List)
            .map((e) => AuditLogEntry.fromJson(e as Map<String, dynamic>))
            .toList();
        _auditTotalCount = result['count'] ?? 0;
        _auditTotalPages = (result['totalPages'] ?? 1) < 1
            ? 1
            : result['totalPages'];
        _isAuditLoading = false;
      });
    } else {
      setState(() {
        _auditLogs = [];
        _isAuditLoading = false;
      });
      if (mounted) {
        ToastService().showErrorGlobal(
          result['error']?.toString() ?? 'خطا در دریافت رویدادها',
        );
      }
    }
  }

  void _applyAuditFilters() {
    setState(() {
      _auditCurrentPage = 0;
      _currentPage = 0;
      _searchQuery = _auditSearchController.text.trim();
    });
    _loadAuditLogs();
  }

  void _resetAuditFilters() {
    setState(() {
      _auditFilterModule = null;
      _auditFilterAction = null;
      _auditFilterEntityType = null;
      _auditFilterStatus = null;
      _auditFilterCenterId = null;
      _auditFilterRegionId = null;
      _auditSearchController.clear();
      _auditDateFromYear = null;
      _auditDateFromMonth = null;
      _auditDateFromDay = null;
      _auditDateToYear = null;
      _auditDateToMonth = null;
      _auditDateToDay = null;
      _auditCurrentPage = 0;
      _currentPage = 0;
      _searchQuery = '';
    });
    _loadAuditLogs();
  }

  // ✅ باز کردن دیالوگ انتخاب تاریخ شمسی برای «از تاریخ» یا «تا تاریخ»
  void _openReportsDatePicker({required bool isFrom}) {
    final now = DateTime.now().toJalali();
    final yearsList = List.generate(
      7,
      (i) => now.year - 5 + i,
    ); // ۵ سال قبل تا ۱ سال بعد
    final monthsList = List.generate(12, (i) => i + 1);

    final initialYear =
        (isFrom ? _auditDateFromYear : _auditDateToYear) ?? now.year;
    final initialMonth =
        (isFrom ? _auditDateFromMonth : _auditDateToMonth) ?? now.month;
    final initialDay =
        (isFrom ? _auditDateFromDay : _auditDateToDay) ?? now.day;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => _ReportsJalaliDatePickerDialog(
        initialYear: initialYear,
        initialMonth: initialMonth,
        initialDay: initialDay,
        yearsList: yearsList,
        monthsList: monthsList,
        onConfirm: (year, month, day) {
          setState(() {
            if (isFrom) {
              _auditDateFromYear = year;
              _auditDateFromMonth = month;
              _auditDateFromDay = day;
            } else {
              _auditDateToYear = year;
              _auditDateToMonth = month;
              _auditDateToDay = day;
            }
          });
        },
      ),
    );
  }

  void _auditGoToPreviousPage() {
    if (_auditCurrentPage > 0) {
      setState(() => _auditCurrentPage--);
      _loadAuditLogs();
    }
  }

  void _auditGoToNextPage() {
    if (_auditCurrentPage < _auditTotalPages - 1) {
      setState(() => _auditCurrentPage++);
      _loadAuditLogs();
    }
  }

  Future<void> _loadWorkflows(int centerId, int regionId) async {
    setState(() => _isWorkflowLoading = true);
    final result = await _service.getWorkflows(
      page: _currentPage + 1,
      centerId: centerId,
      regionId: regionId,
    );
    if (!mounted) return;
    if (result['success']) {
      setState(() {
        _workflows = (result['results'] as List)
            .map((e) => WorkflowInstanceModel.fromJson(e))
            .toList();
        _isWorkflowLoading = false;
      });
    } else {
      setState(() => _isWorkflowLoading = false);
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'دسترسی به این بخش را ندارید',
      );
    }
  }

  Future<void> _loadNotifications() async {
    setState(() => _isNotificationLoading = true);
    final result = await _service.getNotifications(page: _currentPage + 1);
    if (result['success'] && mounted) {
      setState(() {
        _notifications = (result['results'] as List)
            .map((e) => NotificationModel.fromJson(e))
            .toList();
        _isNotificationLoading = false;
      });
    }
  }

  Future<void> _loadJobs() async {
    setState(() => _isJobLoading = true);
    final result = await _service.getSchedulerJobs(page: _currentPage + 1);
    if (!mounted) return;
    if (result['success']) {
      setState(() {
        _jobs = (result['results'] as List)
            .map((e) => SchedulerJobModel.fromJson(e))
            .toList();
        _isJobLoading = false;
      });
    } else {
      setState(() => _isJobLoading = false);
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'دسترسی به این بخش را ندارید',
      );
    }
  }

  // ============================================================
  // 📌 Score Templates و Leaderboard
  // ============================================================
  Future<void> _loadScoreTemplates() async {
    setState(() => _isScoreTemplatesLoading = true);

    try {
      final provider = Provider.of<SystemCoreProvider>(context, listen: false);
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );

      await provider.loadScoreTemplates(
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      if (mounted) {
        setState(() {
          _scoreTemplates = List.from(
            provider.scoreTemplates,
          ); // ✅ استفاده از List.from
          _isScoreTemplatesLoading = false;

          // ✅ چاپ برای دیباگ
          print('📋 تعداد تمپلیت‌های بارگذاری شده: ${_scoreTemplates.length}');
          for (var t in _scoreTemplates) {
            print('📋 تمپلیت: ${t.title} (${t.id})');
          }

          if (_scoreTemplates.isNotEmpty) {
            if (_selectedTemplateTitle == null) {
              _selectedTemplateTitle = _scoreTemplates.first.title;
            }
            _loadLeaderboard();
          } else {
            setState(() {
              _leaderboard = [];
              _isLeaderboardLoading = false;
            });
          }
        });
      }
    } catch (e) {
      print('❌ خطا در بارگذاری تمپلیت‌ها: $e');
      if (mounted) {
        setState(() => _isScoreTemplatesLoading = false);
      }
    }
  }

  Future<void> _loadLeaderboard() async {
    if (_selectedTemplateTitle == null) {
      setState(() {
        _leaderboard = [];
        _isLeaderboardLoading = false;
      });
      return;
    }

    setState(() => _isLeaderboardLoading = true);

    try {
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );

      // ✅ استفاده از period به جای template
      final result = await _service.getLeaderboard(
        period: _selectedPeriod,
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      if (mounted) {
        if (result['success']) {
          final leaderboardList = result["data"]["leaderboard"] as List? ?? [];
          setState(() {
            _leaderboard = leaderboardList
                .map(
                  (e) =>
                      LeaderboardItemModel.fromJson(e as Map<String, dynamic>),
                )
                .toList();
            _isLeaderboardLoading = false;
          });
        } else {
          setState(() {
            _leaderboard = [];
            _isLeaderboardLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _leaderboard = [];
          _isLeaderboardLoading = false;
        });
      }
    }
  }

  void _onTemplateChanged(String? title) {
    setState(() {
      _selectedTemplateTitle = title;
      _currentPage = 0;
    });
    _loadLeaderboard();
  }

  void _onPeriodChanged(int? period) {
    if (period != null) {
      setState(() {
        _selectedPeriod = period;
        _currentPage = 0;
      });
      _loadLeaderboard();
    }
  }

  void _setSearchQuery(String query) {
    setState(() {
      _searchQuery = query;
      _currentPage = 0;
    });
  }

  void _selectAllRows(bool select) {
    setState(() {
      for (var data in _getCurrentData()) {
        if (data is NotificationModel) data.isSelected = select;
      }
      _selectAll = select;
    });
  }

  // فیلترشده بر اساس جستجو (نام کامل یا نام‌کاربری) - فقط برای تب گزارش‌ها
  List<UserAuditSummaryModel> get _filteredUserSummaries {
    if (_searchQuery.trim().isEmpty) return _userSummaries;
    final q = _searchQuery.trim().toLowerCase();
    return _userSummaries.where((u) {
      final name = u.fullName.isNotEmpty ? u.fullName : u.username;
      return name.toLowerCase().contains(q) ||
          u.username.toLowerCase().contains(q);
    }).toList();
  }

  // برش صفحه‌بندی‌شده از داده فیلترشده کاربران (چون این تب سمت کلاینت صفحه‌بندی می‌شود)
  List<UserAuditSummaryModel> get _pagedUserSummaries {
    final filtered = _filteredUserSummaries;
    final start = _currentPage * _rowsPerPage;
    if (start >= filtered.length) return [];
    final end = (start + _rowsPerPage).clamp(0, filtered.length);
    return filtered.sublist(start, end);
  }

  List<T> _pageWindow<T>(List<T> items) {
    if (items.isEmpty) return items;
    final start = _currentPage * _rowsPerPage;
    if (start >= items.length) return <T>[];
    final end = (start + _rowsPerPage).clamp(0, items.length);
    return items.sublist(start, end);
  }

  // ✅ فیلتر شده بر اساس جستجو برای لیدربورد
  List<LeaderboardItemModel> get _filteredLeaderboard {
    if (_searchQuery.trim().isEmpty) return _leaderboard;
    final q = _searchQuery.trim().toLowerCase();
    return _leaderboard.where((item) {
      final name = item.fullName.isNotEmpty ? item.fullName : item.username;
      return name.toLowerCase().contains(q) ||
          item.username.toLowerCase().contains(q);
    }).toList();
  }

  List<dynamic> _getCurrentData() {
    switch (_selectedTab) {
      case 1:
        return _filteredUserSummaries;
      case 2:
        return _workflows;
      case 3:
        return _notifications;
      case 4:
        return _jobs;
      case 5:
        return _filteredLeaderboard;
      default:
        return [];
    }
  }

  int get _totalPages {
    final count = _getCurrentData().length;
    return count > 0 ? (count / _rowsPerPage).ceil() : 1;
  }

  int get _totalCount => _getCurrentData().length;

  void _goToPreviousPage() {
    if (_currentPage > 0) setState(() => _currentPage--);
  }

  void _goToNextPage() {
    if (_currentPage < _totalPages - 1) setState(() => _currentPage++);
  }

  void _setRowsPerPage(int value) {
    setState(() {
      _rowsPerPage = value;
      _currentPage = 0;
    });
  }

  // ============================================================
  // 📌 Helper برای فرمت تاریخ-زمان شمسی با اعداد فارسی
  // ============================================================
  String _formatDateTime(String? isoTimestamp) {
    if (isoTimestamp == null || isoTimestamp.isEmpty) return '—';
    try {
      final dt = DateTime.parse(isoTimestamp).toLocal();
      final jalali = dt.toJalali();
      final date =
          '${jalali.year}/${jalali.month.toString().padLeft(2, '0')}/${jalali.day.toString().padLeft(2, '0')}';
      final time =
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      return '$date - $time'.toPersianNumber;
    } catch (e) {
      return isoTimestamp;
    }
  }

  // ============================================================
  // 📌 نمایش دیالوگ فعالیت‌های کاربر
  // ============================================================
  Future<void> _showUserActivityDialog(UserAuditSummaryModel user) async {
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    final effectiveLogout = user.status == 'online'
        ? null
        : (user.lastLogout ?? user.endTime);

    final result = await _service.getUserActivityDetail(
      userId: user.userId,
      loginTime: user.firstLogin,
      logoutTime: effectiveLogout,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!result['success'] || !mounted) return;

    showDialog(
      context: context,
      builder: (_) => SystemUserActivityDialog(
        user: user,
        loginTime: user.firstLogin,
        logoutTime: effectiveLogout,
      ),
    );
  }

  // ============================================================
  // 📌 نمایش دیالوگ جزئیات فعالیت
  // ============================================================
  Future<void> _showActivityDetailDialog(int auditId) async {
    showDialog(
      context: context,
      builder: (_) => SystemActivityDetailDialog(auditId: auditId),
    );
  }

  // ============================================================
  // 📌 نمایش دیالوگ تمپلیت‌های امتیازات
  // ============================================================
  void _showScoreTemplatesDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const ScoreTemplatesDialog(),
    );
  }

  // ============================================================
  // 📌 Build
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final manager =
        auth.user?.isSuperuser == true ||
        auth.roles.any((role) => role.code == 'manager');
    final roleKnown = auth.user?.isSuperuser == true || auth.roles.isNotEmpty;
    final notificationsTab = _selectedTab == 3;
    if (!roleKnown && !notificationsTab) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (roleKnown && !manager && !notificationsTab) {
      return const Scaffold(
        body: Center(
          child: Text(
            'دسترسی این بخش برای نقش شما فعال نیست.',
            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 16),
          ),
        ),
      );
    }
    if (!_loadsStarted && (manager || notificationsTab)) {
      _loadsStarted = true;
      final tab = _selectedTab;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _loadTabData(tab);
      });
    }
    final _sizeInfo = rf.ResponsiveValue<_SizeInfo>(
      context,
      conditionalValues: [
        const rf.Condition.between(
          start: 0,
          end: 480,
          value: _SizeInfo(padding: EdgeInsets.all(16), innerSpacing: 16),
        ),
        const rf.Condition.between(
          start: 481,
          end: 576,
          value: _SizeInfo(padding: EdgeInsets.all(16), innerSpacing: 16),
        ),
        const rf.Condition.between(
          start: 577,
          end: 992,
          value: _SizeInfo(padding: EdgeInsets.all(16), innerSpacing: 16),
        ),
      ],
      defaultValue: const _SizeInfo(),
    ).value;

    final textTheme = Theme.of(context).textTheme;
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 576;
    final isTablet = screenWidth >= 576 && screenWidth < 992;

    return Scaffold(
      body: Padding(
        padding: _sizeInfo.padding,
        child: ShadowContainer(
          showHeader: false,
          contentPadding: EdgeInsets.zero,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ===== Header with TabBar =====
                    Padding(
                      padding: _sizeInfo.padding,
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: TabBar(
                                  indicatorPadding: EdgeInsets.zero,
                                  splashBorderRadius: BorderRadius.circular(12),
                                  isScrollable: !isMobile,
                                  tabAlignment: isMobile
                                      ? TabAlignment.fill
                                      : TabAlignment.start,
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: EdgeInsets.zero,
                                  indicatorSize: TabBarIndicatorSize.tab,
                                  controller: _tabController,
                                  indicatorColor: context.primary500,
                                  indicatorWeight: 2.0,
                                  dividerColor: Colors.transparent,
                                  unselectedLabelColor:
                                      theme.colorScheme.onTertiary,
                                  onTap: (value) =>
                                      setState(() => _selectedTab = value),
                                  tabs: _tabTitles
                                      .map(
                                        (e) => Tab(
                                          child: Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: isMobile
                                                  ? 4
                                                  : _sizeInfo.innerSpacing / 2,
                                            ),
                                            child: Text(
                                              e,
                                              maxLines: 1,
                                              style: textTheme.bodySmall,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ],
                          ),
                          Divider(
                            thickness: 0.3,
                            height: 0,
                            color: theme.colorScheme.outline,
                          ),
                        ],
                      ),
                    ),

                    // ===== Content =====
                    if (_selectedTab == 0)
                      _buildDashboardContent(
                        _sizeInfo,
                        textTheme,
                        theme,
                        constraints,
                      )
                    else if (_selectedTab == 1)
                      Padding(
                        padding: _sizeInfo.padding,
                        child: _buildReportsTabBox(
                          theme,
                          textTheme,
                          isMobile,
                          isTablet,
                          constraints,
                        ),
                      )
                    else
                      Padding(
                        padding: _sizeInfo.padding,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildHeaderRow(isMobile, _sizeInfo, textTheme),
                            const SizedBox(height: 16),
                            _buildTabTable(constraints, theme, textTheme),
                            if (!isMobile && !isTablet)
                              Padding(
                                padding: EdgeInsets.only(
                                  top: _sizeInfo.innerSpacing,
                                ),
                                child: _buildPaginationFooter(theme, textTheme),
                              ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // 📌 Dashboard Content
  // ============================================================
  Widget _buildDashboardContent(
    _SizeInfo sizeInfo,
    TextTheme textTheme,
    ThemeData theme,
    BoxConstraints constraints,
  ) {
    return const CustomDashboardView();
  }
  // Widget _buildDashboardContent(
  //   _SizeInfo sizeInfo,
  //   TextTheme textTheme,
  //   ThemeData theme,
  //   BoxConstraints constraints,
  // ) {
  //   final stats = _dashboardStats;
  //   if (stats == null) {
  //     return const Center(
  //       child: Padding(
  //         padding: EdgeInsets.all(40),
  //         child: CircularProgressIndicator(),
  //       ),
  //     );
  //   }

  //   final isWide = constraints.maxWidth > 600;

  //   return Padding(
  //     padding: sizeInfo.padding,
  //     child: Column(
  //       crossAxisAlignment: CrossAxisAlignment.start,
  //       children: [
  //         Wrap(
  //           spacing: 12,
  //           runSpacing: 12,
  //           children: [
  //             _buildStatCard(
  //               'گزارش‌ها',
  //               stats.totalAuditLogs.toPersian,
  //               Icons.list_alt_rounded,
  //               context.primary500,
  //             ),
  //             _buildStatCard(
  //               'گردش کار',
  //               stats.activeWorkflows.toPersian,
  //               Icons.arrow_right_alt_rounded,
  //               context.warning,
  //             ),
  //             _buildStatCard(
  //               'کارهای در صف',
  //               stats.pendingJobs.toPersian,
  //               Icons.schedule_rounded,
  //               context.info,
  //             ),
  //             _buildStatCard(
  //               'اعلان‌ها',
  //               stats.unreadNotifications.toPersian,
  //               Icons.notifications_rounded,
  //               context.error,
  //             ),
  //             _buildStatCard(
  //               'KPI ها',
  //               stats.totalKpis.toPersian,
  //               Icons.trending_up_rounded,
  //               context.success,
  //             ),
  //             _buildStatCard(
  //               'امتیازات',
  //               stats.totalScoreTemplates.toPersian,
  //               Icons.star_rounded,
  //               context.primary700,
  //             ),
  //           ],
  //         ),
  //         const SizedBox(height: 20),
  //         if (isWide)
  //           Row(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: [
  //               Expanded(
  //                 child: _buildMiniTable(
  //                   'کارهای در صف',
  //                   _jobs
  //                       .map(
  //                         (e) => [
  //                           e.jobTypeDisplay,
  //                           e.statusDisplay,
  //                           e.executeAt,
  //                         ],
  //                       )
  //                       .toList(),
  //                   ['نوع', 'وضعیت', 'زمان اجرا'],
  //                 ),
  //               ),
  //               const SizedBox(width: 16),
  //               Expanded(
  //                 child: _buildMiniTable(
  //                   'اعلان‌ها',
  //                   _notifications
  //                       .map(
  //                         (e) => [
  //                           e.title,
  //                           e.typeDisplay,
  //                           e.isRead ? 'خوانده شده' : 'خوانده نشده',
  //                         ],
  //                       )
  //                       .toList(),
  //                   ['عنوان', 'نوع', 'وضعیت'],
  //                 ),
  //               ),
  //             ],
  //           )
  //         else ...[
  //           _buildMiniTable(
  //             'کارهای در صف',
  //             _jobs
  //                 .map((e) => [e.jobTypeDisplay, e.statusDisplay, e.executeAt])
  //                 .toList(),
  //             ['نوع', 'وضعیت', 'زمان اجرا'],
  //           ),
  //           const SizedBox(height: 16),
  //           _buildMiniTable(
  //             'اعلان‌ها',
  //             _notifications
  //                 .map(
  //                   (e) => [
  //                     e.title,
  //                     e.typeDisplay,
  //                     e.isRead ? 'خوانده شده' : 'خوانده نشده',
  //                   ],
  //                 )
  //                 .toList(),
  //             ['عنوان', 'نوع', 'وضعیت'],
  //           ),
  //         ],
  //       ],
  //     ),
  //   );
  // }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      width: 155,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(fontSize: 11, color: color.withOpacity(0.7)),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniTable(
    String title,
    List<List<String>> rows,
    List<String> headers,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.15)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Divider(
            height: 1,
            color: theme.colorScheme.outline.withOpacity(0.15),
          ),
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('داده‌ای یافت نشد'),
            )
          else
            ...rows
                .take(5)
                .map(
                  (row) => Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: row
                          .map(
                            (cell) => Expanded(
                              child: Text(
                                cell,
                                style: textTheme.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  // ============================================================
  // 📌 Header Row - با فیلتر تمپلیت و دوره برای تب امتیازات
  // ============================================================
  Widget _buildHeaderRow(
    bool isMobile,
    _SizeInfo sizeInfo,
    TextTheme textTheme,
  ) {
    // اگر تب امتیازات است
    if (_selectedTab == 5) {
      if (isMobile) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ردیف اول: دکمه مشاهده تمپلیت‌ها
            Row(
              children: [
                _buildViewTemplatesButton(textTheme),
                const SizedBox(width: 8),
                Expanded(child: _buildTemplateFilter(textTheme)),
              ],
            ),
            const SizedBox(height: 8),
            // ردیف دوم: فیلتر دوره + سرچ
            Row(
              children: [
                Expanded(flex: 1, child: _buildPeriodFilter(textTheme)),
                SizedBox(width: sizeInfo.innerSpacing),
                Expanded(flex: 2, child: _buildSearchField(textTheme)),
              ],
            ),
          ],
        );
      }
      return Row(
        children: [
          _buildViewTemplatesButton(textTheme),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: _buildTemplateFilter(textTheme)),
          const SizedBox(width: 12),
          Expanded(flex: 1, child: _buildPeriodFilter(textTheme)),
          const SizedBox(width: 16),
          Expanded(flex: 2, child: _buildSearchField(textTheme)),
        ],
      );
    }

    // برای سایر تب‌ها
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(flex: 1, child: _buildShowingDropdown(textTheme)),
              SizedBox(width: sizeInfo.innerSpacing),
              Expanded(flex: 2, child: _buildSearchField(textTheme)),
            ],
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(flex: 1, child: _buildShowingDropdown(textTheme)),
        const SizedBox(width: 16),
        Expanded(flex: 2, child: _buildSearchField(textTheme)),
      ],
    );
  }

  // ============================================================
  // 📌 فیلتر تمپلیت
  // ============================================================
  Widget _buildTemplateFilter(TextTheme textTheme) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_isScoreTemplatesLoading) {
      return Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: isDark ? Colors.grey[800] : Colors.grey[100],
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text('در حال بارگذاری...'),
          ],
        ),
      );
    }

    if (_scoreTemplates.isEmpty) {
      return Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: isDark ? Colors.grey[800] : Colors.grey[100],
        ),
        child: const Row(
          children: [
            Icon(Icons.warning_rounded, size: 18, color: Colors.orange),
            SizedBox(width: 8),
            Text('هیچ تمپلیتی یافت نشد'),
          ],
        ),
      );
    }

    return Container(
      constraints: const BoxConstraints(minWidth: 150),
      child: DropdownButtonFormField2<String>(
        isExpanded: true,
        value: _selectedTemplateTitle,
        hint: Text('انتخاب تمپلیت', style: textTheme.bodySmall),
        items: _scoreTemplates.map((template) {
          return DropdownMenuItem<String>(
            value: template.title,
            child: Text(
              template.title,
              style: textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );
        }).toList(),
        onChanged: _onTemplateChanged,
        dropdownStyleData: DropdownStyleData(
          maxHeight: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: isDark ? Colors.grey[800] : Colors.white,
          ),
        ),
        menuItemStyleData: const MenuItemStyleData(
          height: 40,
          padding: EdgeInsets.symmetric(horizontal: 12),
        ),
        buttonStyleData: const ButtonStyleData(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          height: 44,
        ),
        iconStyleData: IconStyleData(
          icon: Icon(
            Icons.arrow_drop_down_rounded,
            color: theme.colorScheme.onSurfaceVariant,
            size: 24,
          ),
        ),
        decoration: InputDecoration(
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: theme.colorScheme.outline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: theme.colorScheme.outline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          fillColor: isDark ? Colors.grey[850] : Colors.white,
          filled: true,
        ),
      ),
    );
  }

  // ============================================================
  // 📌 فیلتر دوره زمانی
  // ============================================================
  Widget _buildPeriodFilter(TextTheme textTheme) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      constraints: const BoxConstraints(minWidth: 120),
      child: DropdownButtonFormField2<int>(
        isExpanded: true,
        value: _selectedPeriod,
        hint: Text('دوره', style: textTheme.bodySmall),
        items: _periods.map((period) {
          return DropdownMenuItem<int>(
            value: period['value'] as int,
            child: Text(period['label'] as String, style: textTheme.bodySmall),
          );
        }).toList(),
        onChanged: _onPeriodChanged,
        dropdownStyleData: DropdownStyleData(
          maxHeight: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: isDark ? Colors.grey[800] : Colors.white,
          ),
        ),
        menuItemStyleData: const MenuItemStyleData(
          height: 40,
          padding: EdgeInsets.symmetric(horizontal: 12),
        ),
        buttonStyleData: const ButtonStyleData(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          height: 44,
        ),
        iconStyleData: IconStyleData(
          icon: Icon(
            Icons.arrow_drop_down_rounded,
            color: theme.colorScheme.onSurfaceVariant,
            size: 24,
          ),
        ),
        decoration: InputDecoration(
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: theme.colorScheme.outline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: theme.colorScheme.outline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          fillColor: isDark ? Colors.grey[850] : Colors.white,
          filled: true,
        ),
      ),
    );
  }

  Widget _buildViewTemplatesButton(TextTheme textTheme) {
    return ElevatedButton.icon(
      onPressed: _showScoreTemplatesDialog,
      style: ElevatedButton.styleFrom(
        backgroundColor: context.primary500,
        foregroundColor: context.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 0,
      ),
      icon: const Icon(Icons.emoji_events_rounded, size: 18),
      label: Text(
        'تمپلیت‌ها',
        style: textTheme.bodySmall?.copyWith(
          color: context.onPrimary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildShowingDropdown(TextTheme textTheme) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(maxWidth: 110, minWidth: 100),
      child: DropdownButtonFormField2<int>(
        dropdownStyleData: DropdownStyleData(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: theme.colorScheme.primaryContainer,
          ),
        ),
        isExpanded: true,
        value: _rowsPerPage,
        items: [10, 20, 30, 40, 50].map((int value) {
          return DropdownMenuItem<int>(
            value: value,
            child: Text('نمایش $value', style: textTheme.bodySmall),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null) _setRowsPerPage(value);
        },
      ),
    );
  }

  Widget _buildSearchField(TextTheme textTheme) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 440, minWidth: 150),
      child: TextFormField(
        decoration: InputDecoration(
          isDense: true,
          hintText: 'جستجو...',
          hintStyle: textTheme.bodySmall,
          suffixIcon: Container(
            margin: const EdgeInsets.all(4.0),
            decoration: BoxDecoration(
              color: context.primary700,
              borderRadius: BorderRadius.circular(6.0),
            ),
            child: const Icon(Icons.search, color: Colors.white),
          ),
        ),
        onChanged: _setSearchQuery,
      ),
    );
  }

  // ============================================================
  // 📌 Tab Tables
  // ============================================================
  Widget _buildTabTable(
    BoxConstraints constraints,
    ThemeData theme,
    TextTheme textTheme,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: constraints.maxWidth),
        child: _getCurrentTabTable(theme, textTheme),
      ),
    );
  }

  Widget _getCurrentTabTable(ThemeData theme, TextTheme textTheme) {
    switch (_selectedTab) {
      case 1:
        return _buildUserSummaryTable(theme, textTheme);
      case 2:
        return _buildWorkflowTable(theme, textTheme);
      case 3:
        return _buildNotificationTable(theme, textTheme);
      case 4:
        return _buildJobTable(theme, textTheme);
      case 5:
        return _buildLeaderboardTable(theme, textTheme);
      default:
        return const SizedBox.shrink();
    }
  }

  // ============================================================
  // 📌 User Summary Table
  // ============================================================
  Widget _buildUserSummaryTable(ThemeData theme, TextTheme textTheme) {
    final rows = _pagedUserSummaries;

    if (_userSummaries.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Text('داده‌ای یافت نشد'),
        ),
      );
    }
    if (rows.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Text('نتیجه‌ای برای این جستجو یافت نشد'),
        ),
      );
    }

    final styleColumns = textTheme.bodyMedium?.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w400,
    );

    return Theme(
      data: theme.copyWith(
        dividerColor: theme.colorScheme.outline,
        dividerTheme: DividerThemeData(color: theme.colorScheme.outline),
      ),
      child: DataTable(
        headingTextStyle: textTheme.titleMedium,
        dataTextStyle: textTheme.bodySmall,
        headingRowColor: WidgetStateProperty.all(theme.colorScheme.surface),
        showBottomBorder: true,
        columnSpacing: 12,
        columns: const [
          DataColumn(label: Text('#')),
          DataColumn(label: Text('کاربر')),
          DataColumn(label: Text('زمان ورود')),
          DataColumn(label: Text('زمان خروج')),
          DataColumn(label: Text('وضعیت')),
          DataColumn(label: Text('فعالیت‌ها')),
        ],
        rows: rows.asMap().entries.map((entry) {
          final localIndex = entry.key;
          final user = entry.value;
          final rowNumber = _currentPage * _rowsPerPage + localIndex + 1;
          final iconData =
              _reportUserIcons[localIndex % _reportUserIcons.length];

          final loginDisplay = _formatDateTime(user.firstLogin);
          final logoutDisplay = user.status == 'online'
              ? 'آنلاین'
              : _formatDateTime(user.lastLogout);

          return DataRow(
            color: WidgetStateColor.transparent,
            cells: [
              DataCell(Text(rowNumber.toString().toPersianNumber)),
              DataCell(
                InkWell(
                  onTap: () => _showUserActivityDialog(user),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(iconData, size: 16, color: context.primary500),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          user.fullName.isNotEmpty
                              ? user.fullName
                              : user.username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: styleColumns?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: context.primary700,
                            decoration: TextDecoration.underline,
                            decorationColor: context.primary700.withOpacity(
                              0.4,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              DataCell(Text(loginDisplay)),
              DataCell(Text(logoutDisplay)),
              DataCell(_buildOnlineStatusBadge(user.status)),
              DataCell(
                Text(
                  '${user.totalActivities.toString().toPersianNumber} فعالیت',
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ============================================================
  // 📌 Workflow Table
  // ============================================================
  Widget _buildWorkflowTable(ThemeData theme, TextTheme textTheme) {
    return Theme(
      data: theme.copyWith(
        dividerColor: theme.colorScheme.outline,
        dividerTheme: DividerThemeData(color: theme.colorScheme.outline),
      ),
      child: DataTable(
        headingTextStyle: textTheme.titleMedium,
        dataTextStyle: textTheme.bodySmall,
        headingRowColor: WidgetStateProperty.all(theme.colorScheme.surface),
        showBottomBorder: true,
        columnSpacing: 12,
        columns: const [
          DataColumn(label: Text('#')),
          DataColumn(label: Text('ماژول')),
          DataColumn(label: Text('موجودیت')),
          DataColumn(label: Text('گام فعلی')),
          DataColumn(label: Text('وضعیت')),
          DataColumn(label: Text('تاریخچه')),
        ],
        rows: _pageWindow(_workflows).map((wf) {
          return DataRow(
            cells: [
              DataCell(Text(wf.id.toString())),
              DataCell(Text(wf.module)),
              DataCell(Text(wf.entityDisplay)),
              DataCell(Text(wf.currentStep)),
              DataCell(_buildStatusBadge(wf.statusDisplay, wf.status)),
              DataCell(Text('${wf.historyCount} گام')),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ============================================================
  // 📌 Notification Table
  // ============================================================
  Widget _buildNotificationTable(ThemeData theme, TextTheme textTheme) {
    return Theme(
      data: theme.copyWith(
        dividerColor: theme.colorScheme.outline,
        dividerTheme: DividerThemeData(color: theme.colorScheme.outline),
      ),
      child: DataTable(
        headingTextStyle: textTheme.titleMedium,
        dataTextStyle: textTheme.bodySmall,
        headingRowColor: WidgetStateProperty.all(theme.colorScheme.surface),
        showBottomBorder: true,
        columnSpacing: 12,
        columns: const [
          DataColumn(label: Text('#')),
          DataColumn(label: Text('عنوان')),
          DataColumn(label: Text('نوع')),
          DataColumn(label: Text('وضعیت')),
          DataColumn(label: Text('تاریخ')),
        ],
        rows: _pageWindow(_notifications).map((notif) {
          return DataRow(
            cells: [
              DataCell(Text(notif.id.toString())),
              DataCell(
                Text(notif.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              DataCell(Text(notif.typeDisplay)),
              DataCell(
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: notif.isRead
                        ? Colors.grey.withOpacity(0.1)
                        : context.primary100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    notif.isRead ? 'خوانده شده' : 'خوانده نشده',
                    style: textTheme.bodySmall,
                  ),
                ),
              ),
              DataCell(Text(_formatDateTime(notif.createdAt))),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ============================================================
  // 📌 Job Table
  // ============================================================
  Widget _buildJobTable(ThemeData theme, TextTheme textTheme) {
    return Theme(
      data: theme.copyWith(
        dividerColor: theme.colorScheme.outline,
        dividerTheme: DividerThemeData(color: theme.colorScheme.outline),
      ),
      child: DataTable(
        headingTextStyle: textTheme.titleMedium,
        dataTextStyle: textTheme.bodySmall,
        headingRowColor: WidgetStateProperty.all(theme.colorScheme.surface),
        showBottomBorder: true,
        columnSpacing: 12,
        columns: const [
          DataColumn(label: Text('#')),
          DataColumn(label: Text('نوع')),
          DataColumn(label: Text('وضعیت')),
          DataColumn(label: Text('اولویت')),
          DataColumn(label: Text('زمان اجرا')),
          DataColumn(label: Text('تلاش')),
        ],
        rows: _pageWindow(_jobs).map((job) {
          return DataRow(
            cells: [
              DataCell(Text(job.id.toString())),
              DataCell(Text(job.jobTypeDisplay)),
              DataCell(_buildJobStatusBadge(job.statusDisplay, job.status)),
              DataCell(Text(job.priorityDisplay)),
              DataCell(Text(_formatDateTime(job.executeAt))),
              DataCell(Text('${job.retryCount}/${job.maxRetries}')),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ============================================================
  // 📌 Leaderboard Table
  // ============================================================
  Widget _buildLeaderboardTable(ThemeData theme, TextTheme textTheme) {
    final filteredData = _filteredLeaderboard;
    final pagedData = _pageWindow(filteredData);

    if (_isLeaderboardLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Column(
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('در حال بارگذاری امتیازات...'),
            ],
          ),
        ),
      );
    }

    if (_scoreTemplates.isEmpty && !_isScoreTemplatesLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            children: [
              Icon(
                Icons.emoji_events_rounded,
                size: 64,
                color: theme.colorScheme.onSurfaceVariant.withOpacity(0.3),
              ),
              const SizedBox(height: 16),
              Text(
                'هیچ تمپلیتی یافت نشد',
                style: textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'لطفاً ابتدا یک قالب امتیازی ایجاد کنید',
                style: textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _showScoreTemplatesDialog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.primary500,
                  foregroundColor: context.onPrimary,
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('افزودن تمپلیت'),
              ),
            ],
          ),
        ),
      );
    }

    if (filteredData.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            children: [
              Icon(
                Icons.emoji_events_rounded,
                size: 64,
                color: theme.colorScheme.onSurfaceVariant.withOpacity(0.3),
              ),
              const SizedBox(height: 16),
              Text(
                'هیچ امتیازی یافت نشد',
                style: textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'کاربران هنوز امتیازی کسب نکرده‌اند',
                style: textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Theme(
      data: theme.copyWith(
        dividerColor: theme.colorScheme.outline,
        dividerTheme: DividerThemeData(color: theme.colorScheme.outline),
      ),
      child: DataTable(
        headingTextStyle: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        dataTextStyle: textTheme.bodySmall,
        headingRowColor: WidgetStateProperty.all(theme.colorScheme.surface),
        showBottomBorder: true,
        columnSpacing: 12,
        columns: const [
          DataColumn(
            label: Row(
              children: [
                Icon(Icons.emoji_events_rounded, size: 16),
                SizedBox(width: 4),
                Text('رتبه'),
              ],
            ),
            numeric: true,
          ),
          DataColumn(label: Text('کاربر')),
          DataColumn(label: Text('نام کامل')),
          DataColumn(
            label: Row(
              children: [
                Icon(Icons.star_rounded, size: 16, color: Colors.amber),
                SizedBox(width: 4),
                Text('امتیاز'),
              ],
            ),
            numeric: true,
          ),
        ],
        rows: pagedData.asMap().entries.map((entry) {
          final index = _currentPage * _rowsPerPage + entry.key;
          final item = entry.value;
          final isTop3 = index < 3;

          return DataRow(
            color: isTop3
                ? WidgetStateProperty.all(
                    Colors.amber.withOpacity(
                      index == 0 ? 0.15 : (index == 1 ? 0.10 : 0.05),
                    ),
                  )
                : WidgetStateColor.transparent,
            cells: [
              DataCell(
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isTop3
                        ? Colors.amber.withOpacity(
                            index == 0 ? 0.3 : (index == 1 ? 0.2 : 0.1),
                          )
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    item.rank.toString().toPersianNumber,
                    style: TextStyle(
                      fontWeight: isTop3 ? FontWeight.bold : FontWeight.normal,
                      color: isTop3
                          ? Colors.amber.shade800
                          : theme.colorScheme.onSurface,
                      fontSize: isTop3 ? 16 : 14,
                    ),
                  ),
                ),
              ),
              DataCell(
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: context.primary500.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(
                          item.username.isNotEmpty
                              ? item.username[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            color: context.primary500,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.username,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              DataCell(
                Text(
                  item.fullName.isNotEmpty ? item.fullName : item.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              DataCell(
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isTop3
                        ? Colors.amber.withOpacity(
                            index == 0 ? 0.2 : (index == 1 ? 0.15 : 0.1),
                          )
                        : context.primary500.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    item.finalScore.toStringAsFixed(1).toPersianNumber,
                    style: TextStyle(
                      fontWeight: isTop3 ? FontWeight.bold : FontWeight.w600,
                      color: isTop3
                          ? Colors.amber.shade800
                          : context.primary500,
                      fontSize: isTop3 ? 16 : 14,
                    ),
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ============================================================
  // 📌 تب «گزارش‌ها» - یک کادر واحد: فیلتر پیشرفته + دو جدول مستقل (هرکدام قابل جمع‌شدن)
  // ============================================================
  Widget _buildReportsTabBox(
    ThemeData theme,
    TextTheme textTheme,
    bool isMobile,
    bool isTablet,
    BoxConstraints constraints,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.filter_alt_rounded,
                color: context.primary500,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'جستجو و فیلتر رویدادها',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildAuditFilterBar(textTheme, isMobile),

          const SizedBox(height: 20),
          Divider(color: theme.colorScheme.outline.withOpacity(0.15)),
          const SizedBox(height: 8),

          // ✅ جدول اول: رویدادها (Audit Log) - قابل جمع‌شدن مستقل
          _buildCollapsibleSectionHeader(
            textTheme,
            title: 'رویدادها',
            expanded: _isAuditTableExpanded,
            onTap: () =>
                setState(() => _isAuditTableExpanded = !_isAuditTableExpanded),
          ),
          if (_isAuditTableExpanded) ...[
            const SizedBox(height: 12),
            if (_isAuditLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              SizedBox(
                width: double.infinity,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: _buildAuditLogTable(theme, textTheme),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            _buildAuditPaginationFooter(theme, textTheme),
          ],

          const SizedBox(height: 20),
          Divider(color: theme.colorScheme.outline.withOpacity(0.15)),
          const SizedBox(height: 8),

          // ✅ جدول دوم: خلاصه ورود/خروج کاربران - قابل جمع‌شدن مستقل
          _buildCollapsibleSectionHeader(
            textTheme,
            title: 'خلاصه ورود/خروج کاربران',
            expanded: _isSessionTableExpanded,
            onTap: () => setState(
              () => _isSessionTableExpanded = !_isSessionTableExpanded,
            ),
            trailing: SizedBox(
              width: 130,
              child: _buildShowingDropdown(textTheme),
            ),
          ),
          if (_isSessionTableExpanded) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: _buildUserSummaryTable(theme, textTheme),
                ),
              ),
            ),
            if (!isMobile && !isTablet)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: _buildPaginationFooter(theme, textTheme),
              ),
          ],
        ],
      ),
    );
  }

  // ✅ سربرگ قابل کلیک برای جمع‌کردن/بازکردن هرکدام از دو جدول
  Widget _buildCollapsibleSectionHeader(
    TextTheme textTheme, {
    required String title,
    required bool expanded,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            AnimatedRotation(
              turns: expanded ? 0.25 : 0,
              duration: const Duration(milliseconds: 150),
              child: const Icon(Icons.chevron_right_rounded, size: 22),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1.4,
                  letterSpacing: 0,
                ),
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildAuditFilterBar(TextTheme textTheme, bool isMobile) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    InputDecoration fieldDecoration(String hint) => InputDecoration(
      isDense: true,
      hintText: hint,
      hintStyle: textTheme.bodySmall,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.colorScheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.colorScheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.colorScheme.primary, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      fillColor: isDark ? Colors.grey[850] : Colors.white,
      filled: true,
    );

    Widget dropdown<T>({
      required String hint,
      required T? value,
      required List<DropdownMenuItem<T>> items,
      required ValueChanged<T?> onChanged,
    }) {
      return DropdownButtonFormField2<T>(
        isExpanded: true,
        value: value,
        hint: Text(hint, style: textTheme.bodySmall),
        items: items,
        onChanged: onChanged,
        dropdownStyleData: DropdownStyleData(
          maxHeight: 260,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: isDark ? Colors.grey[800] : Colors.white,
          ),
        ),
        menuItemStyleData: const MenuItemStyleData(
          height: 40,
          padding: EdgeInsets.symmetric(horizontal: 12),
        ),
        buttonStyleData: const ButtonStyleData(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          height: 44,
        ),
        iconStyleData: IconStyleData(
          icon: Icon(
            Icons.arrow_drop_down_rounded,
            color: theme.colorScheme.onSurfaceVariant,
            size: 22,
          ),
        ),
        decoration: fieldDecoration(''),
      );
    }

    final fieldWidth = isMobile ? double.infinity : 190.0;

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        // ✅ مرکز - در صورت خالی بودن یعنی دسترسی کاربر محدود به یک مرکز است
        SizedBox(
          width: fieldWidth,
          child: dropdown<int>(
            hint: 'مرکز',
            value: _auditFilterCenterId,
            items: _auditCenters
                .map(
                  (c) => DropdownMenuItem(
                    value: c,
                    child: Text(
                      'مرکز $c'.toPersianNumber,
                      style: textTheme.bodySmall,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _auditFilterCenterId = v),
          ),
        ),
        // ✅ منطقه
        SizedBox(
          width: fieldWidth,
          child: dropdown<int>(
            hint: 'موسسه',
            value: _auditFilterRegionId,
            items: _auditRegions
                .map(
                  (r) => DropdownMenuItem(
                    value: r,
                    child: Text(
                      'موسسه $r'.toPersianNumber,
                      style: textTheme.bodySmall,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _auditFilterRegionId = v),
          ),
        ),
        // ✅ ماژول
        SizedBox(
          width: fieldWidth,
          child: dropdown<String>(
            hint: 'ماژول',
            value: _auditFilterModule,
            items: _auditModules
                .map(
                  (m) => DropdownMenuItem(
                    value: m,
                    child: Text(_faModuleLabel(m), style: textTheme.bodySmall),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _auditFilterModule = v),
          ),
        ),
        // ✅ نوع رکورد هدف
        SizedBox(
          width: fieldWidth,
          child: dropdown<String>(
            hint: 'نوع رکورد',
            value: _auditFilterEntityType,
            items: _auditEntityTypes
                .map(
                  (e) => DropdownMenuItem(
                    value: e,
                    child: Text(
                      _faEntityTypeLabel(e),
                      style: textTheme.bodySmall,
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _auditFilterEntityType = v),
          ),
        ),
        // ✅ نوع عملیات (چه عملیاتی انجام داده)
        SizedBox(
          width: fieldWidth,
          child: dropdown<int>(
            hint: 'نوع عملیات',
            value: _auditFilterAction,
            items: _auditActions
                .map(
                  (a) => DropdownMenuItem(
                    value: a['value'] as int,
                    child: Text('${a['label']}', style: textTheme.bodySmall),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _auditFilterAction = v),
          ),
        ),
        // ✅ وضعیت (موفق/ناموفق)
        SizedBox(
          width: fieldWidth,
          child: dropdown<int>(
            hint: 'وضعیت',
            value: _auditFilterStatus,
            items: _auditStatuses
                .map(
                  (s) => DropdownMenuItem(
                    value: s['value'] as int,
                    child: Text('${s['label']}', style: textTheme.bodySmall),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _auditFilterStatus = v),
          ),
        ),
        // ✅ از تاریخ (شمسی) - دیالوگ چرخشی مثل بقیه اپ
        SizedBox(
          width: fieldWidth,
          child: _buildReportsDateField(
            textTheme: textTheme,
            hint: 'از تاریخ',
            year: _auditDateFromYear,
            month: _auditDateFromMonth,
            day: _auditDateFromDay,
            onTap: () => _openReportsDatePicker(isFrom: true),
          ),
        ),
        // ✅ تا تاریخ (شمسی) - دیالوگ چرخشی مثل بقیه اپ
        SizedBox(
          width: fieldWidth,
          child: _buildReportsDateField(
            textTheme: textTheme,
            hint: 'تا تاریخ',
            year: _auditDateToYear,
            month: _auditDateToMonth,
            day: _auditDateToDay,
            onTap: () => _openReportsDatePicker(isFrom: false),
          ),
        ),
        // ✅ جستجوی آزاد (کاربر / عنوان رکورد / توضیحات) - دقیقاً هم‌استایل با سرچ خودِ اپ
        SizedBox(
          width: isMobile ? double.infinity : 260,
          child: TextFormField(
            controller: _auditSearchController,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'جستجو...',
              hintStyle: textTheme.bodySmall,
              suffixIcon: Container(
                margin: const EdgeInsets.all(4.0),
                decoration: BoxDecoration(
                  color: context.primary700,
                  borderRadius: BorderRadius.circular(6.0),
                ),
                child: const Icon(Icons.search, color: Colors.white),
              ),
            ),
            style: textTheme.bodySmall,
            onFieldSubmitted: (_) => _applyAuditFilters(),
          ),
        ),
        // ✅ دکمه‌های اعمال / پاک‌سازی فیلتر
        SizedBox(
          width: isMobile ? double.infinity : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton.icon(
                onPressed: _applyAuditFilters,
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.primary500,
                  foregroundColor: context.onPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.search, size: 18),
                label: Text(
                  'اعمال فیلتر',
                  style: textTheme.bodySmall?.copyWith(
                    color: context.onPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _resetAuditFilters,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text('پاک کردن', style: textTheme.bodySmall),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ✅ فیلد نمایش تاریخ - دقیقاً هم‌استایل _buildDateField در _region_form_dialog.dart
  Widget _buildReportsDateField({
    required TextTheme textTheme,
    required String hint,
    required int? year,
    required int? month,
    required int? day,
    required VoidCallback onTap,
  }) {
    final palette = context.palette;
    final hasValue = year != null && month != null && day != null;
    final label = hasValue
        ? '$year/${month.toString().padLeft(2, '0')}/${day.toString().padLeft(2, '0')}'
              .toPersianNumber
        : hint;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: palette.primaryContainer,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: palette.outline),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(
              Icons.calendar_today_outlined,
              color: palette.onSurfaceVariant,
              size: 18,
            ),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(color: palette.onSurface),
              ),
            ),
            Icon(
              Icons.arrow_drop_down,
              color: palette.onSurfaceVariant,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuditLogTable(ThemeData theme, TextTheme textTheme) {
    if (_auditLogs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Text(
            'رویدادی با این فیلترها یافت نشد',
            style: textTheme.bodyMedium,
          ),
        ),
      );
    }

    // ⚠️ توجه: اینجا دیگر SingleChildScrollView جداگانه نداریم؛ عرض کامل و
    // اسکرول افقی را کادر بیرونی (_buildReportsTabBox) با یک ConstrainedBox
    // واحد کنترل می‌کند تا جدول تمام‌عرض بماند (نه اسکرول تودرتو).
    return Theme(
      data: theme.copyWith(
        dividerColor: theme.colorScheme.outline,
        dividerTheme: DividerThemeData(color: theme.colorScheme.outline),
      ),
      child: DataTable(
        headingTextStyle: textTheme.titleMedium,
        dataTextStyle: textTheme.bodySmall,
        headingRowColor: WidgetStateProperty.all(theme.colorScheme.surface),
        showBottomBorder: true,
        columnSpacing: 16,
        columns: const [
          DataColumn(label: Text('زمان')),
          DataColumn(label: Text('کاربر')),
          DataColumn(label: Text('ماژول')),
          DataColumn(label: Text('نوع رکورد')),
          DataColumn(label: Text('عنوان')),
          DataColumn(label: Text('عملیات')),
          DataColumn(label: Text('وضعیت')),
          DataColumn(label: Text('IP')),
          DataColumn(label: Text('')),
        ],
        rows: _auditLogs.take(_rowsPerPage).map((log) {
          return DataRow(
            color: WidgetStateColor.transparent,
            cells: [
              DataCell(Text(_formatDateTime(log.createdAt))),
              DataCell(
                Text(log.fullName.isNotEmpty ? log.fullName : log.username),
              ),
              DataCell(Text(_faModuleLabel(log.module))),
              DataCell(Text(_faEntityTypeLabel(log.entityType))),
              DataCell(
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(
                    log.entityTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              DataCell(_buildActionBadge(log.actionDisplay)),
              DataCell(_buildAuditStatusBadge(log.statusDisplay, log.status)),
              DataCell(Text(log.ipAddress ?? '—')),
              DataCell(
                IconButton(
                  icon: const Icon(Icons.visibility_outlined, size: 20),
                  tooltip: 'جزئیات',
                  onPressed: () => _showActivityDetailDialog(log.id),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildActionBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: context.primary500.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text.isNotEmpty ? text : '—',
        style: TextStyle(
          color: context.primary500,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildAuditStatusBadge(String text, int status) {
    // ⚠️ فرض: status == 1 معادل AuditStatus.SUCCESS است. اگر مقدار عددی
    // enum واقعی متفاوت است، این شرط را مطابق enums.py اصلاح کنید.
    final c = status == 1 ? Colors.green : Colors.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text.isNotEmpty ? text : '—',
        style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }

  Widget _buildAuditPaginationFooter(ThemeData theme, TextTheme textTheme) {
    const pageSize = 20; // اندازه صفحه ثابت بک‌اند (Paginator(logs, 20))
    final start = _auditTotalCount == 0
        ? 0
        : (_auditCurrentPage * pageSize + 1);
    final end = ((_auditCurrentPage + 1) * pageSize).clamp(0, _auditTotalCount);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            'نمایش $start تا $end از $_auditTotalCount'.toPersianNumber,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        DataTablePaginator(
          currentPage: _auditCurrentPage + 1,
          totalPages: _auditTotalPages,
          onPreviousTap: _auditGoToPreviousPage,
          onNextTap: _auditGoToNextPage,
        ),
      ],
    );
  }

  // ============================================================
  // 📌 Helpers
  // ============================================================
  Widget _buildOnlineStatusBadge(String status) {
    Color c;
    String text;
    switch (status) {
      case 'online':
        c = Colors.green;
        text = 'آنلاین';
        break;
      case 'offline':
        c = Colors.grey;
        text = 'آفلاین';
        break;
      default:
        c = Colors.orange;
        text = 'نامشخص';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }

  Widget _buildStatusBadge(String text, int status) {
    Color c;
    switch (status) {
      case 1:
        c = Colors.grey;
      case 3:
        c = Colors.blue;
      case 4:
        c = Colors.green;
      case 5:
        c = Colors.red;
      case 7:
        c = Colors.orange;
      default:
        c = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }

  Widget _buildJobStatusBadge(String text, int status) {
    Color c;
    switch (status) {
      case 1:
        c = Colors.orange;
      case 2:
        c = Colors.blue;
      case 3:
        c = Colors.green;
      case 4:
        c = Colors.red;
      case 5:
        c = Colors.grey;
      case 6:
        c = Colors.purple;
      default:
        c = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }

  // ============================================================
  // 📌 Pagination
  // ============================================================
  Widget _buildPaginationFooter(ThemeData theme, TextTheme textTheme) {
    final start = (_currentPage * _rowsPerPage + 1);
    final end = ((_currentPage + 1) * _rowsPerPage).clamp(0, _totalCount);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            'نمایش $start تا $end از $_totalCount',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        DataTablePaginator(
          currentPage: _currentPage + 1,
          totalPages: _totalPages,
          onPreviousTap: _goToPreviousPage,
          onNextTap: _goToNextPage,
        ),
      ],
    );
  }
}

class _SizeInfo {
  final EdgeInsetsGeometry padding;
  final double innerSpacing;
  const _SizeInfo({
    this.padding = const EdgeInsets.all(16),
    this.innerSpacing = 16,
  });
}
