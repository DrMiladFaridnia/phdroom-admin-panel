// lib/app/pages/matchmaking/views/case_intro_report_view.dart
//
// «گزارش گزینه‌های معرفی‌شده»
// داده/اکشن‌ها از acquaintance API.
// هیرو و کروم بصری مطابق case_detail (case_detail_design).

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/matchmaking/services/acquaintance_service.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_kit.dart'
    show SrPageHeader;
import 'package:smart_admin_app/shared/matchmaking/pages/strictness_result/strictness_result_section.dart'
    show StrictnessResultArgs;
import 'package:smart_admin_app/shared/matchmaking/pages/pair_analysis_args.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_detail_design.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/matchmaking_form_widgets.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/pair_analysis_picker_dialog.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

// ============================================================
// 🧩 مدل داده گزینه (از داده واقعی بک‌اند ساخته می‌شود)
// ============================================================

enum _IoStatus { active, pending, approved, rejected, cancelled, blocked }

enum _ItemKind { active, received, history, cancelled, blocked }

class _IntroItem {
  const _IntroItem({
    required this.kind,
    required this.index,
    required this.name,
    required this.statusLabel,
    required this.statusColor,
    required this.badgeText,
    required this.date,
    this.requestId,
    this.blockId,
    this.caseNumber = '',
    this.code = '',
    this.gender = '',
    this.age,
    this.city = '',
    this.statusKey = '',
    this.note = '',
    this.decisionNote = '',
    this.mediatorName = '',
    this.deciderName = '',
    this.decidedAt,
    this.outgoing = true,
    this.directionLabel = '',
    this.initiatorLabel = '',
    this.sourceLabel = '',
  });

  final _ItemKind kind;
  final int index;
  final int? requestId;
  final int? blockId;
  final String name;
  final String caseNumber;
  final String code;
  final String gender;
  final int? age;
  final String city;
  final String statusKey;
  final String statusLabel;
  final String badgeText;
  final _IoStatus statusColor;
  final DateTime? date;
  final DateTime? decidedAt;
  final String note;
  final String decisionNote;
  final String mediatorName;
  final String deciderName;
  final bool outgoing;
  final String directionLabel;
  final String initiatorLabel;
  final String sourceLabel;

  bool get isBlocked => kind == _ItemKind.blocked;

  String get genderLabel => gender == 'male'
      ? 'مرد'
      : gender == 'female'
          ? 'زن'
          : '—';
}

// ============================================================
// 🛠 کمکی‌ها
// ============================================================

String _fa(int n) {
  const digits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  return n.toString().split('').map((d) => digits[int.parse(d)]).join();
}

String _faMaybe(int? n) => n == null ? '—' : _fa(n);

DateTime? _parseDate(dynamic v) {
  if (v == null) return null;
  try {
    return DateTime.parse(v.toString());
  } catch (_) {
    return null;
  }
}

String _dateShort(DateTime? d) =>
    d == null ? '—' : DateHelper.toPersianDateShort(d);

String _dateTimeFull(DateTime? d) =>
    d == null ? '—' : DateHelper.toPersianDateTime(d);

String _value(dynamic v, [String fallback = '']) {
  final s = v?.toString() ?? '';
  return s.trim().isEmpty ? fallback : s.trim();
}

_IoStatus _statusToColor(String statusKey, _ItemKind kind) {
  switch (kind) {
    case _ItemKind.cancelled:
      return _IoStatus.cancelled;
    case _ItemKind.blocked:
      return _IoStatus.blocked;
    default:
      break;
  }
  switch (statusKey) {
    case 'approved':
    case 'completed':
    case 'matched':
      return _IoStatus.approved;
    case 'rejected':
      return _IoStatus.rejected;
    case 'pending':
    case 'mediator_pending':
    case 'mediator_approved':
      return _IoStatus.pending;
    default:
      return _IoStatus.active;
  }
}

Color _statusColor(BuildContext context, _IoStatus status) {
  switch (status) {
    case _IoStatus.active:
      return context.info;
    case _IoStatus.pending:
      return context.warning;
    case _IoStatus.approved:
      return context.success;
    case _IoStatus.rejected:
    case _IoStatus.cancelled:
    case _IoStatus.blocked:
      return context.error;
  }
}

// ============================================================
// 🖼 صفحه اصلی
// ============================================================

class CaseIntroReportView extends StatefulWidget {
  const CaseIntroReportView({super.key, required this.caseId});

  final int caseId;

  @override
  State<CaseIntroReportView> createState() => _CaseIntroReportViewState();
}

class _CaseIntroReportViewState extends State<CaseIntroReportView> {
  final AcquaintanceService _service = AcquaintanceService();

  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _status;
  List<Map<String, dynamic>> _cancelled = const [];
  List<Map<String, dynamic>> _blocks = const [];

  int _selected = 0;
  int _activeTab = 0; // پرده/فصل: ۰ درخواست / ۱ فرد / ۲ تصمیم
  String _sortLabel = 'تاریخ معرفی (جدیدترین)';
  List<_IntroItem> _items = const [];
  /// ریل بینش معرفی — بدون دکمه بستن؛ بستن صفحه از SrPageHeader
  bool _insightRailOpen = true;
  int? _caseCustomerId;
  String _caseCustomerName = '';
  String _caseCustomerGender = '';

  static const List<String> _sortItems = [
    'تاریخ معرفی (جدیدترین)',
    'تاریخ معرفی (قدیمی‌ترین)',
  ];

  static const List<String> _tabs = [
    'اطلاعات درخواست',
    'مشخصات فرد',
    'تصمیم و ارزیابی',
  ];

  bool get _isStaff {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.isStaff || auth.user?.isSuperuser == true) return true;
    final roleCodes = auth.roles.map((r) => r.code).toSet();
    return roleCodes.any(
      (r) => const {
        'mediator',
        'counselor',
        'manager',
        'secretary',
        'clinical'
      }.contains(r),
    );
  }

  bool get _canMediatorDecide {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.user?.isSuperuser == true) return true;
    final roleCodes = auth.roles.map((r) => r.code).toSet();
    return roleCodes.contains('mediator') || roleCodes.contains('manager');
  }

  Map<String, dynamic>? get _meeting {
    final raw = _status?['meeting'];
    return raw is Map<String, dynamic> ? raw : null;
  }

  /// نتیجه نهایی آشنایی (ازدواج موفق / عدم ازدواج) از بک‌اند
  Map<String, dynamic>? get _finalResult {
    final raw = _status?['final_result'];
    return raw is Map<String, dynamic> ? raw : null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _selectOption(int index) {
    if (index < 0 || index >= _items.length) return;
    setState(() {
      _selected = index;
      _activeTab = 0;
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Map<String, dynamic>>([
        _service.caseAcquaintanceStatus(caseId: widget.caseId),
        _service.caseCancelledRequests(caseId: widget.caseId),
        _service.caseSearchBlocks(caseId: widget.caseId),
      ]);
      if (!mounted) return;

      final statusResult = results[0];
      final cancelledResult = results[1];
      final blocksResult = results[2];

      Map<String, dynamic>? status;
      if (statusResult['success'] == true) {
        final raw = statusResult['data'];
        status = raw is Map<String, dynamic> ? raw : null;
      }
      final cancelled = <Map<String, dynamic>>[];
      if (cancelledResult['success'] == true &&
          cancelledResult['data'] is List) {
        for (final item in cancelledResult['data'] as List) {
          if (item is Map<String, dynamic>) cancelled.add(item);
        }
      }
      final blocks = <Map<String, dynamic>>[];
      if (blocksResult['success'] == true && blocksResult['data'] is List) {
        for (final item in blocksResult['data'] as List) {
          if (item is Map<String, dynamic>) blocks.add(item);
        }
      }

      setState(() {
        _status = status;
        _cancelled = cancelled;
        _blocks = blocks;
        _rebuildItems();
        _loading = false;
      });
      _loadCaseMeta();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is DioException
            ? e.friendlyMessage
            : 'خطا در دریافت اطلاعات معرفی‌ها';
      });
    }
  }

  Future<void> _loadCaseMeta() async {
    try {
      final center = Provider.of<CenterProvider>(context, listen: false);
      final resp = await ApiClient().dio.get(
        '/matchmaking/cases/${widget.caseId}/',
        queryParameters: {
          'center_id': center.centerId,
          'region_id': center.regionId,
        },
      );
      if (!mounted || resp.data is! Map) return;
      final raw = Map<String, dynamic>.from(resp.data as Map);
      final customer = raw['customer'];
      int? cid;
      String name = '';
      String gender = '';
      if (customer is Map) {
        final id = customer['id'];
        if (id is int) {
          cid = id;
        } else if (id is num) {
          cid = id.toInt();
        }
        name = (customer['full_name'] ?? customer['name'] ?? '').toString();
        gender = (customer['gender'] ?? '').toString();
      }
      if (name.isEmpty) {
        name = (raw['full_name'] ?? raw['customer_name'] ?? '').toString();
      }
      if (gender.isEmpty) {
        gender = (raw['gender'] ?? '').toString();
      }
      setState(() {
        _caseCustomerId = cid;
        _caseCustomerName = name;
        _caseCustomerGender = gender;
      });
    } catch (_) {
      // دکمه‌های پرونده در صورت نبود متا غیرفعال می‌مانند
    }
  }

  Future<void> _openSuggestOptions() async {
    final cid = _caseCustomerId;
    if (cid == null) {
      ToastService().showErrorGlobal('شناسه متقاضی پرونده یافت نشد');
      return;
    }
    context.push(
      '/matchmaking/smart-search?customerId=$cid&caseId=${widget.caseId}',
    );
  }

  Future<void> _openPairAnalysis() async {
    final cid = _caseCustomerId;
    if (cid == null) {
      ToastService().showErrorGlobal('شناسه متقاضی پرونده یافت نشد');
      return;
    }
    final opposite =
        _caseCustomerGender == 'male' ? 'female' : 'male';
    final selected =
        await showPairAnalysisPickerDialog(context, gender: opposite);
    if (selected == null || !mounted) return;
    context.go(
      '/customer-dashboard/pair-analysis',
      extra: PairAnalysisArgs(
        customerAId: cid,
        customerBId: selected.id,
      ),
    );
  }

  Future<void> _openRedlineDiagnosis() async {
    final cid = _caseCustomerId;
    if (cid == null) {
      ToastService().showErrorGlobal('شناسه متقاضی پرونده یافت نشد');
      return;
    }
    await context.push(
      '/customer-dashboard/strictness-result',
      extra: StrictnessResultArgs(
        customerId: cid,
        customerName: _caseCustomerName,
      ),
    );
  }

  /// دکمه‌های پرونده (مثل هیرو جزئیات پرونده)
  List<
      ({
        String label,
        IconData icon,
        Color color,
        Color? textColor,
        VoidCallback onTap
      })> _caseHeroActions(BuildContext context) {
    final p = context.palette;
    final own = !_isStaff;
    return [
      (
        label: 'پیشنهاد گزینه',
        icon: IconsaxPlusLinear.magic_star,
        color: p.appsColor,
        textColor: p.onAppsColor,
        onTap: _openSuggestOptions,
      ),
      if (!own)
        (
          label: 'تحلیل دو نفره',
          icon: Icons.compare_arrows_rounded,
          color: p.pairActionColor,
          textColor: p.onPairActionColor,
          onTap: _openPairAnalysis,
        ),
      (
        label: 'تشخیص سخت‌گیری',
        icon: Icons.tune_rounded,
        color: p.redlineColor,
        textColor: p.onRedlineColor,
        onTap: _openRedlineDiagnosis,
      ),
    ];
  }

  // ------------------------------------------------------------
  // ساخت آیتم‌ها از داده خام بک‌اند
  // ------------------------------------------------------------

  _IntroItem _fromMap(
    Map<String, dynamic> m,
    _ItemKind kind,
    int index,
  ) {
    final statusKey = _value(m['status']);
    final name = _value(
      m['other_name'],
      _value(m['from_name'], _value(m['blocked_name'], '—')),
    );
    DateTime? date = _parseDate(m['created_at']);
    if (date == null && kind == _ItemKind.cancelled) {
      date = _parseDate(m['cancelled_at']);
    }
    String badge;
    switch (kind) {
      case _ItemKind.active:
        badge = 'درخواست فعال';
        break;
      case _ItemKind.received:
        badge = 'دریافتی';
        break;
      case _ItemKind.history:
        badge = statusKey == 'rejected' ? 'رد شده' : _value(m['status_label'], '—');
        break;
      case _ItemKind.cancelled:
        badge = 'لغو شده';
        break;
      case _ItemKind.blocked:
        badge = 'بلاک‌شده';
        break;
    }
    return _IntroItem(
      kind: kind,
      index: index,
      requestId: kind == _ItemKind.blocked
          ? null
          : (m['id'] is num ? (m['id'] as num).toInt() : null),
      blockId: kind == _ItemKind.blocked
          ? (m['id'] is num ? (m['id'] as num).toInt() : null)
          : null,
      name: name,
      caseNumber: _value(m['other_case_number'],
          _value(m['target_case_number'], _value(m['case_number'], ''))),
      code: _value(m['other_code']),
      gender: _value(m['other_gender'], _value(m['blocked_gender'], '')),
      age: m['other_age'] is num
          ? (m['other_age'] as num).toInt()
          : (m['blocked_age'] is num ? (m['blocked_age'] as num).toInt() : null),
      city: _value(m['other_city'], _value(m['blocked_city'], '')),
      statusKey: statusKey,
      statusLabel: _value(m['status_label'],
          kind == _ItemKind.blocked ? 'بلاک‌شده' : '—'),
      badgeText: badge,
      statusColor: _statusToColor(statusKey, kind),
      date: date,
      decidedAt: _parseDate(m['decided_at']),
      note: _value(m['note']),
      decisionNote: _value(m['decision_note']),
      mediatorName: _value(m['mediator_name']),
      deciderName: _value(m['decider_name']),
      outgoing: m['outgoing'] == true,
      directionLabel: _value(m['direction_label']),
      initiatorLabel: _value(m['initiator_label']),
      sourceLabel: _value(m['source_label']),
    );
  }

  void _rebuildItems() {
    final items = <_IntroItem>[];
    final active = _status?['active_request'];
    if (active is Map<String, dynamic>) {
      items.add(_fromMap(active, _ItemKind.active, items.length + 1));
    }
    final receivedRaw = _status?['received_requests'];
    if (receivedRaw is List) {
      for (final m in receivedRaw) {
        if (m is Map<String, dynamic>) {
          items.add(_fromMap(m, _ItemKind.received, items.length + 1));
        }
      }
    }
    final historyRaw = _status?['request_history'];
    if (historyRaw is List) {
      for (final m in historyRaw) {
        if (m is Map<String, dynamic>) {
          items.add(_fromMap(m, _ItemKind.history, items.length + 1));
        }
      }
    }
    for (final m in _cancelled) {
      items.add(_fromMap(m, _ItemKind.cancelled, items.length + 1));
    }
    for (final m in _blocks) {
      items.add(_fromMap(m, _ItemKind.blocked, items.length + 1));
    }
    _applySortOrder(items);
  }

  void _applySortOrder(List<_IntroItem> items) {
    final list = List<_IntroItem>.from(items);
    int ts(_IntroItem i) => i.date?.millisecondsSinceEpoch ?? 0;
    if (_sortLabel == 'تاریخ معرفی (قدیمی‌ترین)') {
      list.sort((a, b) => ts(a).compareTo(ts(b)));
    } else {
      list.sort((a, b) => ts(b).compareTo(ts(a)));
    }
    _items = list;
    if (_selected >= _items.length) _selected = 0;
  }

  void _applySort(String label) {
    setState(() {
      _sortLabel = label;
      _rebuildItems();
    });
  }

  _IntroItem get _current =>
      _items[_selected.clamp(0, _items.length - 1)];

  int get _approvedCount => _items
      .where((i) => i.kind != _ItemKind.blocked && i.statusKey == 'approved')
      .length;
  int get _rejectedCount => _items
      .where((i) => i.kind != _ItemKind.blocked && i.statusKey == 'rejected')
      .length;
  int get _cancelledCount =>
      _items.where((i) => i.kind == _ItemKind.cancelled).length;
  int get _totalCount =>
      _items.where((i) => i.kind != _ItemKind.blocked).length;

  // ------------------------------------------------------------
  // اکشن‌ها (تایید/رد/لغو/برگشت/آزادسازی/جلسه)
  // ------------------------------------------------------------

  Future<void> _mediatorDecide(bool approve) async {
    final id = _current.requestId;
    if (id == null) return;
    final confirmed = await DialogService().confirmAction(
      context: context,
      title: approve ? 'تایید توسط واسط' : 'رد توسط واسط',
      message: approve
          ? 'با تایید واسط، درخواست برای دریافت‌کننده ارسال می‌شود. ادامه می‌دهید؟'
          : 'با رد توسط واسط، این درخواست لغو و فرستنده بلاک می‌شود. ادامه می‌دهید؟',
      confirmText: approve ? 'تایید واسط' : 'رد واسط',
      cancelText: 'انصراف',
      confirmColor: approve ? context.palette.success : context.palette.error,
      icon: approve ? Icons.check_circle_rounded : Icons.cancel_rounded,
    );
    if (!confirmed || !mounted) return;
    final result = approve
        ? await _service.staffMediatorApprove(requestId: id)
        : await _service.staffMediatorReject(requestId: id);
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal(
        approve ? 'تایید واسط ثبت شد' : 'درخواست توسط واسط رد شد',
      );
      _load();
    } else {
      ToastService().showErrorGlobal(
        result['error'] as String? ?? 'خطا در ثبت تصمیم واسط',
      );
    }
  }

  Future<void> _decideReceived(bool approve) async {
    final id = _current.requestId;
    if (id == null) return;
    if (_current.statusKey == 'mediator_pending') {
      ToastService().showErrorGlobal(
        'این درخواست اول باید توسط واسط فرستنده تایید شود',
      );
      return;
    }
    final confirmed = await DialogService().confirmAction(
      context: context,
      title: approve ? 'تایید درخواست' : 'رد درخواست',
      message: approve
          ? 'آیا از تایید درخواست معرفی «${_current.name}» اطمینان دارید؟'
          : 'آیا از رد درخواست معرفی «${_current.name}» اطمینان دارید؟\n'
              'با رد شدن، فرستنده بلاک می‌شود.',
      confirmText: approve ? 'تایید' : 'رد',
      cancelText: 'انصراف',
      confirmColor: approve ? context.palette.success : context.palette.error,
      icon: approve ? Icons.check_circle_rounded : Icons.cancel_rounded,
    );
    if (!confirmed || !mounted) return;
    final result = approve
        ? await _service.staffApprove(requestId: id)
        : await _service.staffReject(requestId: id);
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal(
        approve ? 'درخواست تایید شد' : 'درخواست رد شد',
      );
      _load();
    } else {
      ToastService().showErrorGlobal(
        result['error'] as String? ?? 'خطا در ثبت تصمیم',
      );
    }
  }

  /// دیالوگ دلیل + لغو فرایند آشنایی (حتی برای درخواست تاییدشده)
  Future<void> _cancelActive() async {
    final id = _current.requestId;
    if (id == null) return;
    final confirmed = await DialogService().confirmAction(
      context: context,
      title: 'لغو فرایند آشنایی',
      message:
          'آیا از لغو فرایند آشنایی «${_current.name}» اطمینان دارید؟\n'
          'پس از لغو، امکان تنظیم جلسه جدید وجود ندارد.\n'
          'درخواست به لیست لغو شده‌ها منتقل و قابل بازگرداندن است.',
      confirmText: 'لغو فرایند',
      cancelText: 'انصراف',
      confirmColor: context.palette.error,
      icon: Icons.cancel_rounded,
    );
    if (!confirmed || !mounted) return;
    final result = await _service.staffCancel(requestId: id);
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('فرایند آشنایی لغو شد');
      _load();
    } else {
      ToastService().showErrorGlobal(
        result['error'] as String? ?? 'خطا در لغو درخواست',
      );
    }
  }

  /// ثبت نتیجه نهایی آشنایی توسط واسط/مدیر (ازدواج موفق / عدم ازدواج)
  Future<void> _recordFinalResult({required bool married}) async {
    final id = _current.requestId;
    if (id == null) return;

    final controller = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: context.palette.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Icon(
                married ? Icons.favorite_rounded : Icons.heart_broken_rounded,
                size: 22,
                color: married
                    ? context.palette.success
                    : context.palette.error,
              ),
              const SizedBox(width: 10),
              Text(
                married ? 'ثبت ازدواج موفق' : 'ثبت عدم ازدواج',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: context.palette.onSurface,
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  married
                      ? 'نتیجه نهایی آشنایی «${_current.name}» را ازدواج موفق ثبت می‌کنید؟'
                      : 'نتیجه نهایی آشنایی «${_current.name}» را عدم ازدواج ثبت می‌کنید؟',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    height: 1.8,
                    color: context.palette.onSurfaceVariant,
                  ),
                ),
                if (married && _meeting == null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'برای این آشنایی جلسه‌ای ثبت نشده است. ازدواج موفق بدون جلسه آشنایی ثبت نمی‌شود؛ ابتدا جلسه را ثبت کنید.',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      height: 1.7,
                      fontWeight: FontWeight.w700,
                      color: context.palette.error,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                MatchmakingFormField(
                  label: 'گزارش متنی (اجباری)',
                  icon: Icons.notes_rounded,
                  controller: controller,
                  hint: 'دلیل تصمیم را بنویسید...',
                  maxLines: 4,
                ),
              ],
            ),
          ),
          actionsAlignment: MainAxisAlignment.start,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'انصراف',
                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: (married && _meeting == null)
                  ? null
                  : () {
                if (controller.text.trim().isEmpty) {
                  ToastService().showErrorGlobal('گزارش متنی الزامی است');
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text(
                'ثبت نتیجه',
                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: married
                    ? context.palette.success
                    : context.palette.error,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );

    if (result != true || !mounted) return;
    final res = await _service.staffRecordResult(
      requestId: id,
      status: married ? 'married' : 'rejected',
      reportText: controller.text.trim(),
    );
    if (!mounted) return;
    if (res['success'] == true) {
      ToastService().showSuccessGlobal(
        married ? 'ازدواج موفق ثبت شد' : 'عدم ازدواج ثبت شد',
      );
      _load();
    } else {
      ToastService().showErrorGlobal(
        res['error'] as String? ?? 'خطا در ثبت نتیجه نهایی',
      );
    }
  }

  Future<void> _restoreCancelled() async {
    final id = _current.requestId;
    if (id == null) return;
    final result = await _service.staffRestore(requestId: id);
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('درخواست بازگردانده شد');
      _load();
    } else {
      ToastService().showErrorGlobal(
        result['error'] as String? ?? 'خطا در بازگرداندن درخواست',
      );
    }
  }

  Future<void> _removeBlock() async {
    final id = _current.blockId;
    if (id == null) return;
    final confirmed = await DialogService().confirmAction(
      context: context,
      title: 'حذف از بلاک',
      message:
          'آیا از خارج کردن «${_current.name}» از بلاک اطمینان دارید؟\n'
          'پس از آزادسازی، این فرد می‌تواند مجدداً در جستجوی هوشمند نمایش داده شود.',
      confirmText: 'آزادسازی',
      cancelText: 'انصراف',
    );
    if (!confirmed || !mounted) return;
    final result = await _service.caseRemoveBlock(
      caseId: widget.caseId,
      blockId: id,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('فرد از بلاک خارج شد');
      _load();
    } else {
      ToastService().showErrorGlobal(
        result['error'] as String? ?? 'خطا در آزادسازی از بلاک',
      );
    }
  }

  Future<void> _openMeetingDialog({bool reschedule = false}) async {
    final meeting = _meeting;
    final int? requestId =
        _current.requestId;
    final int? meetingId =
        meeting?['id'] is num ? (meeting!['id'] as num).toInt() : null;
    if (!reschedule && requestId == null) return;
    if (reschedule && meetingId == null) return;

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => IntroMeetingScheduleDialog(
        reschedule: reschedule,
        requestId: requestId,
        meetingId: meetingId,
        otherCaseNumber:
            _current.caseNumber.isNotEmpty ? _current.caseNumber : '—',
        otherName: _current.name,
        initialLocation: _value(meeting?['location']),
        initialNote: _value(meeting?['note']),
        initialDateTime: _parseDate(meeting?['scheduled_at']),
        onSubmit: (scheduledAt, location, note) async {
          if (reschedule) {
            return _service.staffRescheduleMeeting(
              meetingId: meetingId!,
              scheduledAt: scheduledAt,
              location: location,
              note: note,
            );
          }
          return _service.staffScheduleMeeting(
            requestId: requestId!,
            scheduledAt: scheduledAt,
            location: location,
            note: note,
          );
        },
      ),
    );
    if (saved == true && mounted) {
      ToastService().showSuccessGlobal(
        reschedule ? 'زمان جلسه ویرایش شد' : 'جلسه دیدار تنظیم شد',
      );
      _load();
    }
  }

  /// تکمیل/لغو جلسه دیدار جاری (staff)
  Future<void> _completeMeeting(String status) async {
    final meeting = _meeting;
    final id = meeting?['id'] is num ? (meeting!['id'] as num).toInt() : null;
    if (id == null) return;
    final isCancel = status != 'completed';
    final confirmed = await DialogService().confirmAction(
      context: context,
      title: isCancel ? 'لغو جلسه' : 'ثبت برگزاری جلسه',
      message: isCancel
          ? 'آیا از لغو این جلسه دیدار اطمینان دارید؟'
          : 'این جلسه دیدار را «برگزار شده» ثبت می‌کنید؟\n'
              'پس از ثبت، طرفین باید بازخورد جلسه را ثبت کنند.',
      confirmText: isCancel ? 'لغو جلسه' : 'برگزار شد',
      cancelText: 'انصراف',
      confirmColor: isCancel ? context.palette.error : context.palette.success,
      icon: isCancel ? Icons.event_busy_rounded : Icons.event_available_rounded,
    );
    if (!confirmed || !mounted) return;
    final result = await _service.staffCompleteMeeting(
      meetingId: id,
      status: status,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal(
        isCancel ? 'جلسه لغو شد' : 'جلسه برگزار شد',
      );
      _load();
    } else {
      ToastService().showErrorGlobal(
        result['error'] as String? ?? 'خطا در ثبت وضعیت جلسه',
      );
    }
  }

  // ------------------------------------------------------------
  // اکشن‌های گزینه انتخاب‌شده — کاملاً واکنش‌گرا بر اساس وضعیت
  // ------------------------------------------------------------

  /// وضعیت جلسه جاری برای تصمیم‌گیری واکنش‌گرا
  String get _meetingStatusKey {
    final meeting = _meeting;
    if (meeting == null) return '';
    return _value(meeting['status'], 'scheduled');
  }

  List<({String label, IconData icon, Color color, Color? textColor, VoidCallback onTap})>
      _currentActions() {
    final item = _current;
    final p = context.palette;
    final actions = <(
      String label,
      IconData icon,
      Color color,
      Color? textColor,
      VoidCallback onTap
    )>[];
    void add(String label, IconData icon, Color color, Color? textColor,
        VoidCallback onTap) {
      actions.add((label, icon, color, textColor, onTap));
    }

    final staff = _isStaff;
    final meetingStatus = _meetingStatusKey;

    // نتیجه نهایی (ازدواج موفق / عدم ازدواج) ثبت شده → این زوج دیگر
    // اکشنی ندارند؛ فقط تاریخچه و نتیجه در پنل نمایش داده می‌شود.
    if (_finalResult != null && item.kind == _ItemKind.active) {
      return const [];
    }

    if (item.kind == _ItemKind.active) {
      switch (item.statusKey) {
        case 'mediator_pending':
          if (_canMediatorDecide) {
            add('تایید واسط', Icons.check_circle_rounded, p.success,
                Colors.white, () => _mediatorDecide(true));
            add('رد واسط', Icons.cancel_rounded, p.error, Colors.white,
                () => _mediatorDecide(false));
          }
          if (staff) {
            add('لغو فرایند', Icons.block_rounded, p.onSurfaceVariant, null,
                _cancelActive);
          }
          break;
        case 'pending':
        case 'mediator_approved':
          if (staff) {
            add('لغو فرایند', Icons.block_rounded, p.onSurfaceVariant, null,
                _cancelActive);
          }
          break;
        case 'approved':
          if (staff) {
            // جلسه زمان‌بندی‌شده بازی → فقط تکمیل/لغو جلسه + ویرایش
            if (meetingStatus == 'scheduled') {
              add('ثبت برگزاری جلسه', Icons.event_available_rounded,
                  p.success, Colors.white, () => _completeMeeting('completed'));
              add('لغو جلسه', Icons.event_busy_rounded, p.error,
                  Colors.white, () => _completeMeeting('cancelled'));
              add('ویرایش زمان جلسه', Icons.edit_calendar_rounded,
                  p.primary500, null, () => _openMeetingDialog(reschedule: true));
            } else {
              // جلسه بازی وجود ندارد → تنظیم جلسه جدید (منطق بک‌اند خودش
              // بازخورد دو طرف را چک می‌کند)
              add('زمان‌بندی جلسه', Icons.event_available_rounded, p.primary500,
                  Colors.white, () => _openMeetingDialog());
            }
            // نتیجه نهایی — فقط واسط/مدیر
            if (_canMediatorDecide) {
              add('ثبت ازدواج موفق', Icons.favorite_rounded, p.success,
                  Colors.white, () => _recordFinalResult(married: true));
              add('ثبت عدم ازدواج', Icons.heart_broken_rounded, p.error,
                  Colors.white, () => _recordFinalResult(married: false));
            }
            add('لغو فرایند', Icons.block_rounded, p.onSurfaceVariant, null,
                _cancelActive);
          }
          break;
        default:
          break;
      }
    } else if (item.kind == _ItemKind.received) {
      if (staff && item.statusKey == 'pending') {
        add('تایید', Icons.check_circle_rounded, p.success, Colors.white,
            () => _decideReceived(true));
        add('رد', Icons.cancel_rounded, p.error, Colors.white,
            () => _decideReceived(false));
      }
    } else if (item.kind == _ItemKind.cancelled) {
      if (staff) {
        add('بازگرداندن', Icons.restore_rounded, p.primary500, Colors.white,
            _restoreCancelled);
      }
    } else if (item.kind == _ItemKind.blocked) {
      if (staff) {
        add('آزادسازی', Icons.lock_open_rounded, p.primary500, Colors.white,
            _removeBlock);
      }
    }
    return actions
        .map((a) => (
              label: a.$1,
              icon: a.$2,
              color: a.$3,
              textColor: a.$4,
              onTap: a.$5,
            ))
        .toList();
  }
  // ============================================================
  // UI — هیرو عین case_detail + بدنه با همان زبان بصری
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 960;

    if (_loading) {
      return Scaffold(
        backgroundColor: context.scaffoldBackground,
        body: CaseDetailPageBackdrop(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: const Center(child: CircularProgressIndicator()),
          ),
        ),
      );
    }

    if (_error != null || _items.isEmpty) {
      return Scaffold(
        backgroundColor: context.scaffoldBackground,
        body: CaseDetailPageBackdrop(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: SrPageHeader(
                      title: 'گزارش معرفی‌ها',
                      subtitle: 'گزینه‌های معرفی‌شده پرونده',
                      onClose: _goBack,
                      compact: true,
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _error != null
                                  ? IconsaxPlusLinear.danger
                                  : IconsaxPlusLinear.note,
                              size: 48,
                              color: _error != null
                                  ? context.error.withValues(alpha: 0.45)
                                  : context.onSurfaceVariant.withValues(alpha: 0.55),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              _error ??
                                  'هیچ معرفی‌ای برای این پرونده ثبت نشده است.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                height: 1.7,
                                color: context.onSurfaceVariant,
                              ),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 16),
                              CaseDetailActionButton(
                                label: 'تلاش مجدد',
                                icon: IconsaxPlusLinear.refresh,
                                color: context.primary500,
                                textColor: Colors.white,
                                onTap: _load,
                              ),
                            ],
                          ],
                        ),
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

    final actions = _currentActions();
    final item = _current;
    final pad = wide
        ? CaseDetailTokens.pagePadDesktop
        : CaseDetailTokens.pagePadMobile;

    return Scaffold(
      backgroundColor: context.scaffoldBackground,
      body: CaseDetailPageBackdrop(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: Column(
              children: [
                // هدر بستن — همان الگوی تشخیص سخت‌گیری (SrPageHeader)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    pad.left,
                    wide ? 12 : 8,
                    pad.right,
                    0,
                  ),
                  child: SrPageHeader(
                    title: 'گزارش معرفی‌ها',
                    subtitle: 'گزینه‌های معرفی‌شده پرونده',
                    onClose: _goBack,
                    compact: !wide,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(pad.left, 8, pad.right, 0),
                  child: Row(
                    children: [
                      const Spacer(),
                      IconButton(
                        onPressed: _loading ? null : _load,
                        tooltip: 'بازخوانی',
                        icon: Icon(
                          IconsaxPlusLinear.refresh,
                          color: context.primary500,
                        ),
                      ),
                      PopupMenuButton<String>(
                        initialValue: _sortLabel,
                        onSelected: _applySort,
                        itemBuilder: (_) => [
                          for (final x in _sortItems)
                            PopupMenuItem(
                              value: x,
                              child: Text(
                                x,
                                style: const TextStyle(fontFamily: 'Vazirmatn'),
                              ),
                            ),
                        ],
                        child: Icon(
                          Icons.swap_vert_rounded,
                          color: context.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      pad.left,
                      8,
                      pad.right,
                      actions.isNotEmpty && !wide ? 100 : pad.bottom,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1536),
                        child: CaseDetailSplitBody(
                          showInsight: true,
                          insightClosable: false,
                          insightOpen: _insightRailOpen,
                          onOpenInsight: () =>
                              setState(() => _insightRailOpen = true),
                          onCloseInsight: () =>
                              setState(() => _insightRailOpen = false),
                          insightTitle: 'بینش گزارش معرفی',
                          insightSubtitle: 'خلاصه وضعیت گزینه انتخاب‌شده',
                          openButtonLabel: 'نمایش بینش معرفی',
                          insightIcon: IconsaxPlusLinear.send_2,
                          insight: _IntroInsightBody(
                            item: item,
                            total: _totalCount,
                            approved: _approvedCount,
                            rejected: _rejectedCount,
                            cancelled: _cancelledCount,
                            beats: _timelineEvents(item),
                            meetingBody: _meetingBody(item),
                          ),
                          main: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _IntroHeroCard(
                                item: item,
                                actions: actions,
                                embedActions: wide,
                                caseActions: _caseHeroActions(context),
                              ),
                              const SizedBox(height: 24),
                              _IntroMetricRow(
                                total: _totalCount,
                                approved: _approvedCount,
                                rejected: _rejectedCount,
                                cancelled: _cancelledCount,
                                item: item,
                                wide: wide,
                              ),
                              if (_items.length > 1) ...[
                                const SizedBox(height: 20),
                                _IntroOptionsStrip(
                                  items: _items,
                                  selected: _selected,
                                  onSelect: _selectOption,
                                ),
                              ],
                              const SizedBox(height: 20),
                              _IntroTabsPanel(
                                activeTab: _activeTab,
                                onTab: (i) =>
                                    setState(() => _activeTab = i),
                                tabLabels: _tabs,
                                infoRows: _infoRows(item),
                                beats: _timelineEvents(item),
                                meetingBody: _meetingBody(item),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (!wide &&
                    (actions.isNotEmpty ||
                        _caseHeroActions(context).isNotEmpty))
                  _IntroMobileDock(
                    actions: [
                      ..._caseHeroActions(context),
                      ...actions,
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/matchmaking/cases');
    }
  }

  List<(String, String)> _infoRows(_IntroItem item) {
    switch (_activeTab) {
      case 1:
        return [
          ('نام و نام خانوادگی', item.name),
          ('کد متقاضی', item.code.isNotEmpty ? item.code : '—'),
          ('جنسیت', item.genderLabel),
          ('سن', '${_faMaybe(item.age)} سال'),
          ('شهر', item.city.isNotEmpty ? item.city : '—'),
          (
            'شماره پرونده مقابل',
            item.caseNumber.isNotEmpty ? item.caseNumber : '—'
          ),
        ];
      case 2:
        return [
          ('واسط', item.mediatorName.isNotEmpty ? item.mediatorName : '—'),
          (
            'تصمیم‌گیرنده',
            item.deciderName.isNotEmpty ? item.deciderName : '—'
          ),
          ('تاریخ تصمیم', _dateShort(item.decidedAt)),
          (
            'توضیح تصمیم',
            item.decisionNote.isNotEmpty ? item.decisionNote : '—'
          ),
          ('یادداشت معرفی', item.note.isNotEmpty ? item.note : '—'),
        ];
      default:
        return [
          ('وضعیت فعلی', item.statusLabel),
          ('مسیر', item.outgoing ? 'ارسالی' : 'دریافتی'),
          (
            'جهت درخواست',
            item.directionLabel.isNotEmpty ? item.directionLabel : '—'
          ),
          (
            'نحوه شروع',
            item.initiatorLabel.isNotEmpty ? item.initiatorLabel : '—'
          ),
          ('تاریخ ثبت', _dateShort(item.date)),
          if (item.kind == _ItemKind.blocked && item.sourceLabel.isNotEmpty)
            ('منشا بلاک', item.sourceLabel),
        ];
    }
  }

  List<_StoryBeat> _timelineEvents(_IntroItem item) {
    final beats = <_StoryBeat>[];
    final primary = context.primary500;

    if (item.kind == _ItemKind.blocked) {
      beats.add(_StoryBeat(
        'بلاک شدن',
        _dateShort(item.date),
        item.sourceLabel.isNotEmpty
            ? item.sourceLabel
            : 'این فرد از جستجوی هوشمند این پرونده بلاک شده است.',
        context.error,
        IconsaxPlusLinear.forbidden,
      ));
    } else {
      beats.add(_StoryBeat(
        'ثبت درخواست معرفی',
        _dateShort(item.date),
        [
          if (item.initiatorLabel.isNotEmpty) item.initiatorLabel,
          if (item.directionLabel.isNotEmpty) item.directionLabel,
        ].join(' • '),
        primary,
        IconsaxPlusLinear.send_2,
      ));
      if (item.mediatorName.isNotEmpty) {
        beats.add(_StoryBeat(
          'تایید واسط',
          '—',
          'واسط: ${item.mediatorName}',
          primary,
          IconsaxPlusLinear.verify,
        ));
      }
      if (item.decidedAt != null || item.deciderName.isNotEmpty) {
        beats.add(_StoryBeat(
          'تصمیم نهایی',
          _dateShort(item.decidedAt),
          [
            if (item.deciderName.isNotEmpty) 'تصمیم: ${item.deciderName}',
            if (item.decisionNote.isNotEmpty) item.decisionNote,
          ].join(' — '),
          _statusColor(context, item.statusColor),
          IconsaxPlusLinear.judge,
        ));
      }
      if (item.kind == _ItemKind.cancelled) {
        beats.add(_StoryBeat(
          'لغو درخواست',
          _dateShort(item.date),
          'این معرفی لغو شده و در جریان نیست.',
          context.error,
          IconsaxPlusLinear.close_circle,
        ));
      } else if (item.statusKey == 'pending' ||
          item.statusKey == 'mediator_pending' ||
          item.statusKey == 'mediator_approved') {
        beats.add(_StoryBeat(
          'در جریان',
          '—',
          item.statusLabel,
          context.warning,
          IconsaxPlusLinear.clock,
        ));
      } else if (item.statusKey == 'approved' &&
          item.kind == _ItemKind.active) {
        final fr = _finalResult;
        if (fr != null) {
          beats.add(_StoryBeat(
            'نتیجه نهایی — ${_value(fr['status_label'], '—')}',
            _dateShort(_parseDate(fr['decided_at'])),
            _value(fr['report_text'], '—'),
            _value(fr['status']) == 'married'
                ? context.success
                : context.error,
            IconsaxPlusLinear.heart,
          ));
        } else {
          final meeting = _meeting;
          beats.add(_StoryBeat(
            'در انتظار جلسه دیدار',
            '—',
            meeting != null && meeting['scheduled_at'] != null
                ? 'جلسه: ${_dateTimeFull(_parseDate(meeting['scheduled_at']))}'
                : 'درخواست تایید شده است؛ جلسه دیدار تنظیم کنید.',
            context.warning,
            IconsaxPlusLinear.calendar_1,
          ));
        }
      }
    }

    if (beats.isEmpty) {
      beats.add(_StoryBeat(
        'بدون رویداد',
        '—',
        'رویدادی ثبت نشده است.',
        context.onSurfaceVariant,
        IconsaxPlusLinear.info_circle,
      ));
    }
    return beats;
  }

  Widget _meetingBody(_IntroItem item) {
    final fr = _finalResult;
    final finalStatus = fr == null ? '' : _value(fr['status']);
    if (finalStatus == 'married' || finalStatus == 'not_married') {
      final married = finalStatus == 'married';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _kv(
            'وضعیت',
            married ? 'ازدواج موفق ثبت شده است' : 'عدم ازدواج ثبت شده است',
          ),
          if (_value(fr!['status_label']).isNotEmpty)
            _kv('نتیجه', _value(fr['status_label'])),
          if (_value(fr['report_text']).isNotEmpty)
            _kv('گزارش', _value(fr['report_text'])),
        ],
      );
    }
    final meeting = _meeting;
    final hasMeeting = item.kind == _ItemKind.active && meeting != null;
    final canSchedule =
        item.kind == _ItemKind.active && item.statusKey == 'approved';

    if (hasMeeting) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _kv('وضعیت', _value(meeting['status_label'], '—')),
          _kv('زمان', _dateTimeFull(_parseDate(meeting['scheduled_at']))),
          _kv('محل', _value(meeting['location'], '—')),
          _kv('یادداشت', _value(meeting['note'], '—')),
          if (item.statusKey == 'approved' &&
              _isStaff &&
              _meetingStatusKey == 'scheduled') ...[
            const SizedBox(height: 8),
            CaseDetailActionButton(
              label: 'ویرایش زمان جلسه',
              icon: Icons.edit_calendar_rounded,
              color: context.primary500,
              textColor: Colors.white,
              compact: true,
              onTap: () => _openMeetingDialog(reschedule: true),
            ),
          ],
          if (_finalResult != null) ...[
            const SizedBox(height: 6),
            _kv(
              'نتیجه نهایی',
              '${_value(_finalResult!['status_label'], '—')}${_value(_finalResult!['report_text']).isNotEmpty ? ' — ${_value(_finalResult!['report_text'])}' : ''}',
            ),
          ],
        ],
      );
    }

    final tipColor = canSchedule ? context.success : context.info;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _kv('وضعیت', 'جلسه‌ای تنظیم نشده است'),
        _kv('گزینه انتخاب‌شده', item.name),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              tipColor.withValues(alpha: 0.08),
              context.palette.cardBackground,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tipColor.withValues(alpha: 0.28)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                canSchedule
                    ? IconsaxPlusLinear.calendar_tick
                    : IconsaxPlusLinear.info_circle,
                size: 18,
                color: tipColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  canSchedule
                      ? 'درخواست تایید شده است؛ از بخش اکشن‌ها جلسه دیدار تعریف کنید.'
                      : 'جلسه دیدار فقط برای درخواست فعالِ تاییدشده قابل تنظیم است.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    height: 1.7,
                    fontWeight: FontWeight.w600,
                    color: context.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              k,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: context.onSurface,
              ),
            ),
          ),
          Expanded(
            child: Text(
              v,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                height: 1.5,
                color: context.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================

class _StoryBeat {
  const _StoryBeat(
    this.title,
    this.date,
    this.description,
    this.color,
    this.icon,
  );
  final String title;
  final String date;
  final String description;
  final Color color;
  final IconData icon;
}

String _photoOf(_IntroItem item) => item.gender == 'female'
    ? 'assets/images/gender_image/girls.png'
    : 'assets/images/gender_image/boys.png';

// ============================================================
// ریل بینش — اطلاعات مخصوص گزارش معرفی
// ============================================================

class _IntroInsightBody extends StatelessWidget {
  const _IntroInsightBody({
    required this.item,
    required this.total,
    required this.approved,
    required this.rejected,
    required this.cancelled,
    required this.beats,
    required this.meetingBody,
  });

  final _IntroItem item;
  final int total;
  final int approved;
  final int rejected;
  final int cancelled;
  final List<_StoryBeat> beats;
  final Widget meetingBody;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CaseDetailInsightBox(
          accent: p.primary500,
          title: 'نمای کلی معرفی‌ها',
          icon: IconsaxPlusLinear.chart,
          child: Text(
            'از ${_fa(total)} معرفی ثبت‌شده، ${_fa(approved)} تأیید، '
            '${_fa(rejected)} رد و ${_fa(cancelled)} لغو شده است. '
            'گزینهٔ فعال: ${item.name}.',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              height: 1.75,
              color: p.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 12),
        CaseDetailInsightBox(
          accent: _statusColor(context, item.statusColor),
          title: 'نکته کلیدی گزینه',
          icon: IconsaxPlusLinear.flash_1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.badgeText.isNotEmpty ? item.badgeText : item.statusLabel,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: p.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  CaseDetailInfoChip(
                    icon: IconsaxPlusLinear.routing,
                    label: item.outgoing ? 'مسیر: ارسالی' : 'مسیر: دریافتی',
                    color: p.info,
                  ),
                  if (item.directionLabel.isNotEmpty)
                    CaseDetailInfoChip(
                      icon: IconsaxPlusLinear.arrow_swap_horizontal,
                      label: item.directionLabel,
                      color: p.appsColor,
                    ),
                  if (item.initiatorLabel.isNotEmpty)
                    CaseDetailInfoChip(
                      icon: IconsaxPlusLinear.user_tag,
                      label: item.initiatorLabel,
                      color: p.feat,
                    ),
                  if (item.mediatorName.isNotEmpty)
                    CaseDetailInfoChip(
                      icon: IconsaxPlusLinear.people,
                      label: 'واسط: ${item.mediatorName}',
                      color: p.primary500,
                    ),
                  if (item.sourceLabel.isNotEmpty)
                    CaseDetailInfoChip(
                      icon: IconsaxPlusLinear.info_circle,
                      label: item.sourceLabel,
                      color: p.warning,
                    ),
                ],
              ),
              if (item.note.isNotEmpty || item.decisionNote.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  item.decisionNote.isNotEmpty
                      ? item.decisionNote
                      : item.note,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    height: 1.65,
                    color: p.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        CaseDetailInsightBox(
          accent: p.success,
          title: 'آخرین رویدادها',
          icon: IconsaxPlusLinear.clock,
          child: Column(
            children: [
              for (int i = 0; i < beats.take(3).length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(top: 5),
                      decoration: BoxDecoration(
                        color: beats[i].color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${beats[i].title}'
                        '${beats[i].date != '—' ? ' · ${beats[i].date}' : ''}',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: p.onSurface,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (beats.isEmpty)
                Text(
                  'رویدادی برای این گزینه ثبت نشده است.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    color: p.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        CaseDetailInsightBox(
          accent: p.info,
          title: 'وضعیت جلسه',
          icon: IconsaxPlusLinear.calendar_1,
          child: meetingBody,
        ),
      ],
    );
  }
}

// ============================================================
// هیرو — کلون الگوی case_detail
// ============================================================

class _IntroHeroCard extends StatelessWidget {
  const _IntroHeroCard({
    required this.item,
    required this.actions,
    required this.embedActions,
    this.caseActions = const [],
  });

  final _IntroItem item;
  final List<
      ({
        String label,
        IconData icon,
        Color color,
        Color? textColor,
        VoidCallback onTap
      })> actions;
  final List<
      ({
        String label,
        IconData icon,
        Color color,
        Color? textColor,
        VoidCallback onTap
      })> caseActions;
  final bool embedActions;

  @override
  Widget build(BuildContext context) {
    return CaseDetailPanel(
      padding: const EdgeInsets.fromLTRB(28, 28, 32, 28),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontal = constraints.maxWidth >= 640;
          final avatar = _buildAvatar(context);
          final details = _buildDetails(context);

          final showHeroActions =
              embedActions && (caseActions.isNotEmpty || actions.isNotEmpty);

          if (!horizontal) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: avatar),
                const SizedBox(height: 24),
                details,
                if (showHeroActions) ...[
                  const SizedBox(height: 24),
                  _buildActions(),
                ],
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(width: 176, child: Center(child: avatar)),
                  const SizedBox(width: 32),
                  Expanded(child: details),
                ],
              ),
              if (showHeroActions) ...[
                const SizedBox(height: 24),
                _buildActions(),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final initial = item.name.trim().isEmpty
        ? '؟'
        : item.name.trim().characters.first;
    return CaseDetailHeroAvatar(
      initial: initial,
      size: 150,
      image: SmartImage.asset(
        _photoOf(item),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildDetails(BuildContext context) {
    final p = context.palette;
    final statusColor = _statusColor(context, item.statusColor);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      item.name,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: p.onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    IconsaxPlusLinear.verify,
                    size: 22,
                    color: p.primary500,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 20),
            CaseDetailStatusBadge(
              wide: true,
              color: statusColor,
              label: item.badgeText.isNotEmpty
                  ? item.badgeText
                  : item.statusLabel,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          item.code.isNotEmpty
              ? 'کد متقاضی: ${item.code}'
              : (item.caseNumber.isNotEmpty
                  ? 'شماره پرونده: ${item.caseNumber}'
                  : 'کد متقاضی: ---'),
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: p.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            CaseDetailInfoChip(
              icon: IconsaxPlusLinear.calendar_1,
              label: item.age != null
                  ? '${_fa(item.age!)} ساله'
                  : 'سن نامشخص',
              color: p.primary500,
            ),
            CaseDetailInfoChip(
              icon: IconsaxPlusLinear.profile,
              label: item.genderLabel,
              color: p.primary500,
            ),
            CaseDetailInfoChip(
              icon: IconsaxPlusLinear.location,
              label: item.city.isNotEmpty ? item.city : 'شهر نامشخص',
              color: p.primary500,
            ),
            CaseDetailInfoChip(
              icon: IconsaxPlusLinear.flag,
              label: item.statusLabel.isNotEmpty
                  ? item.statusLabel
                  : 'وضعیت نامشخص',
              color: p.primary500,
            ),
            CaseDetailInfoChip(
              icon: IconsaxPlusLinear.calendar_edit,
              label: 'تاریخ معرفی: ${_dateShort(item.date)}',
              color: p.primary500,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActions() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final a in caseActions)
          CaseDetailActionButton(
            width: 166,
            label: a.label,
            icon: a.icon,
            color: a.color,
            textColor: a.textColor ?? Colors.white,
            onTap: a.onTap,
          ),
        for (final a in actions)
          CaseDetailActionButton(
            width: 166,
            label: a.label,
            icon: a.icon,
            color: a.color,
            textColor: a.textColor ?? Colors.white,
            onTap: a.onTap,
          ),
      ],
    );
  }
}

// ============================================================
// متریک‌های پاستلی — مثل کارت‌های خلاصه case_detail
// ============================================================

class _IntroMetricRow extends StatelessWidget {
  const _IntroMetricRow({
    required this.total,
    required this.approved,
    required this.rejected,
    required this.cancelled,
    required this.item,
    required this.wide,
  });

  final int total;
  final int approved;
  final int rejected;
  final int cancelled;
  final _IntroItem item;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final cards = [
      (
        'کل معرفی‌ها',
        '${_fa(total)} گزینه ثبت‌شده',
        IconsaxPlusLinear.people,
        p.primary500,
      ),
      (
        'تأیید شده',
        '${_fa(approved)} معرفی موفق',
        IconsaxPlusLinear.tick_circle,
        p.success,
      ),
      (
        'رد شده',
        '${_fa(rejected)} معرفی ردشده',
        IconsaxPlusLinear.close_circle,
        p.error,
      ),
      (
        'لغو شده',
        '${_fa(cancelled)} معرفی لغو شده',
        IconsaxPlusLinear.forbidden,
        p.warning,
      ),
      (
        'وضعیت فعلی',
        item.statusLabel.isNotEmpty ? item.statusLabel : '—',
        IconsaxPlusLinear.flag,
        p.info,
      ),
      // اگر «نوع گزینه» همان متن وضعیت باشد، کارت تکراری نشان داده نمی‌شود.
      if (item.badgeText.trim().isNotEmpty &&
          item.badgeText.trim() != item.statusLabel.trim())
        (
          'نوع گزینه',
          item.badgeText,
          IconsaxPlusLinear.category,
          p.appsColor,
        ),
    ];

    if (!wide) {
      return SizedBox(
        height: 196,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: cards.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) {
            final c = cards[i];
            return SizedBox(
              width: 156,
              child: CaseDetailMetricCard(
                title: c.$1,
                description: c.$2,
                icon: c.$3,
                color: c.$4,
                compact: true,
              ),
            );
          },
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 1100 ? 6 : (c.maxWidth >= 720 ? 3 : 2);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: cols >= 6 ? 0.95 : 1.15,
          ),
          itemBuilder: (_, i) {
            final card = cards[i];
            return CaseDetailMetricCard(
              title: card.$1,
              description: card.$2,
              icon: card.$3,
              color: card.$4,
            );
          },
        );
      },
    );
  }
}

// ============================================================
// ریل انتخاب گزینه
// ============================================================

class _IntroOptionsStrip extends StatelessWidget {
  const _IntroOptionsStrip({
    required this.items,
    required this.selected,
    required this.onSelect,
  });

  final List<_IntroItem> items;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return CaseDetailPanel(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CaseDetailSectionHeader(
            title: 'گزینه‌های معرفی‌شده',
            subtitle: '${_fa(items.length)} گزینه — برای دیدن جزئیات انتخاب کنید',
            icon: IconsaxPlusLinear.profile_2user,
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 118,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              // بدون reverse تا در RTL از راست شروع شود
              physics: const BouncingScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final item = items[i];
                final on = i == selected;
                final accent = _statusColor(context, item.statusColor);
                return GestureDetector(
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 210,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(CaseDetailTokens.rMd),
                      color: on
                          ? accent.withValues(alpha: 0.08)
                          : p.surfaceContainerLow.withValues(alpha: 0.55),
                      border: Border.all(
                        color: on
                            ? accent.withValues(alpha: 0.45)
                            : p.divider,
                        width: on ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        CaseDetailHeroAvatar(
                          initial: item.name.trim().isEmpty
                              ? '؟'
                              : item.name.trim().characters.first,
                          size: 54,
                          image: SmartImage.asset(
                            _photoOf(item),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: p.onSurface,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${item.city.isNotEmpty ? item.city : '—'} · ${_faMaybe(item.age)} سال',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 11.5,
                                  color: p.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 6),
                              CaseDetailStatusBadge(
                                label: item.badgeText,
                                color: accent,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// پنل تب‌دار پایین — الگوی case_detail
// ============================================================

class _IntroTabsPanel extends StatelessWidget {
  const _IntroTabsPanel({
    required this.activeTab,
    required this.onTab,
    required this.tabLabels,
    required this.infoRows,
    required this.beats,
    required this.meetingBody,
  });

  final int activeTab;
  final ValueChanged<int> onTab;
  final List<String> tabLabels;
  final List<(String, String)> infoRows;
  final List<_StoryBeat> beats;
  final Widget meetingBody;

  static const _icons = [
    IconsaxPlusLinear.category,
    IconsaxPlusLinear.profile,
    IconsaxPlusLinear.judge,
  ];

  @override
  Widget build(BuildContext context) {
    return CaseDetailPanel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaseDetailTabStrip(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    for (int i = 0; i < tabLabels.length; i++)
                      CaseDetailTabPill(
                        label: tabLabels[i],
                        icon: _icons[i],
                        active: i == activeTab,
                        onTap: () => onTab(i),
                      ),
                    CaseDetailTabPill(
                      label: 'تاریخچه',
                      icon: IconsaxPlusLinear.clock,
                      active: activeTab == 3,
                      onTap: () => onTab(3),
                    ),
                    CaseDetailTabPill(
                      label: 'جلسه دیدار',
                      icon: IconsaxPlusLinear.calendar_1,
                      active: activeTab == 4,
                      onTap: () => onTab(4),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: KeyedSubtree(
                key: ValueKey(activeTab),
                child: _buildBody(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (activeTab == 3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CaseDetailSectionHeader(
            title: 'تاریخچه وضعیت این گزینه',
            subtitle: 'رویدادهای ثبت‌شده به‌ترتیب جریان',
            icon: IconsaxPlusLinear.clock,
          ),
          const SizedBox(height: 14),
          for (int i = 0; i < beats.length; i++)
            CaseDetailTimelineTile(
              title: beats[i].title,
              subtitle:
                  '${beats[i].date}${beats[i].description.trim().isNotEmpty ? ' — ${beats[i].description}' : ''}',
              icon: beats[i].icon,
              color: beats[i].color,
              isLast: i == beats.length - 1,
            ),
        ],
      );
    }

    if (activeTab == 4) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CaseDetailSectionHeader(
            title: 'جلسه دیدار',
            subtitle: 'وضعیت هماهنگی ملاقات دو طرف',
            icon: IconsaxPlusLinear.calendar_1,
          ),
          const SizedBox(height: 14),
          meetingBody,
        ],
      );
    }

    // تب‌های اطلاعات
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CaseDetailSectionHeader(
          title: tabLabels[activeTab.clamp(0, tabLabels.length - 1)],
          subtitle: 'جزئیات ثبت‌شده برای گزینه انتخاب‌شده',
          icon: _icons[activeTab.clamp(0, _icons.length - 1)],
        ),
        const SizedBox(height: 12),
        for (final row in infoRows)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: context.surfaceContainerLow.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
              border: Border.all(
                color: context.divider.withValues(alpha: 0.9),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 130,
                  child: Text(
                    row.$1,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: context.onSurface,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    row.$2,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13.5,
                      height: 1.55,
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

class _IntroMobileDock extends StatelessWidget {
  const _IntroMobileDock({required this.actions});
  final List<
      ({
        String label,
        IconData icon,
        Color color,
        Color? textColor,
        VoidCallback onTap
      })> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: context.cardBackground,
        border: Border(top: BorderSide(color: context.divider)),
        boxShadow: CaseDetailTokens.softShadow(context.cardShadow),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        reverse: true,
        child: Row(
          children: [
            for (int i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              CaseDetailActionButton(
                label: actions[i].label,
                icon: actions[i].icon,
                color: actions[i].color,
                textColor: actions[i].textColor ?? Colors.white,
                compact: true,
                onTap: actions[i].onTap,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================

class IntroMeetingScheduleDialog extends StatefulWidget {
  const IntroMeetingScheduleDialog({
    super.key,
    required this.reschedule,
    this.requestId,
    this.meetingId,
    required this.otherCaseNumber,
    required this.otherName,
    required this.initialLocation,
    required this.initialNote,
    this.initialDateTime,
    required this.onSubmit,
  });

  final bool reschedule;
  final int? requestId;
  final int? meetingId;
  final String otherCaseNumber;
  final String otherName;
  final String initialLocation;
  final String initialNote;
  final DateTime? initialDateTime;
  final Future<Map<String, dynamic>> Function(
    String scheduledAt,
    String location,
    String note,
  ) onSubmit;

  @override
  State<IntroMeetingScheduleDialog> createState() =>
      _IntroMeetingScheduleDialogState();
}

class _IntroMeetingScheduleDialogState
    extends State<IntroMeetingScheduleDialog> {
  DateTime? _selectedDateTime;
  late final TextEditingController _locationCtl;
  late final TextEditingController _noteCtl;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _selectedDateTime = widget.initialDateTime;
    _locationCtl = TextEditingController(text: widget.initialLocation);
    _noteCtl = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _locationCtl.dispose();
    _noteCtl.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      _selectedDateTime != null && !_submitting;

  Future<void> _submit() async {
    if (_selectedDateTime == null) {
      ToastService().showErrorGlobal('لطفاً زمان جلسه را انتخاب کنید');
      return;
    }
    setState(() => _submitting = true);
    final result = await widget.onSubmit(
      _selectedDateTime!.toIso8601String(),
      _locationCtl.text.trim(),
      _noteCtl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result['success'] == true) {
      Navigator.pop(context, true);
    } else {
      ToastService().showErrorGlobal(
        result['error'] as String? ?? 'خطا در ثبت جلسه',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? Colors.grey[900] : Colors.white;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: bg,
      child: Container(
        padding: const EdgeInsets.all(24),
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 620),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ===== هدر (مشابه دیالوگ منشی) =====
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colorScheme.primary,
                    colorScheme.primary.withValues(alpha: 0.7)
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.event_available_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.reschedule
                              ? 'ویرایش زمان جلسه دیدار'
                              : 'زمان‌بندی جلسه دیدار',
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                        Text(
                          'پرونده ${widget.otherCaseNumber}'
                          '${widget.otherName.isNotEmpty ? ' • ${widget.otherName}' : ''}',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.close,
                          color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MatchmakingDateField(
                      label: 'زمان جلسه دیدار',
                      icon: Icons.schedule_rounded,
                      value: _selectedDateTime,
                      onChanged: (dt) =>
                          setState(() => _selectedDateTime = dt),
                    ),
                    const SizedBox(height: 14),
                    MatchmakingFormField(
                      label: 'محل جلسه (اختیاری)',
                      icon: Icons.location_on_rounded,
                      controller: _locationCtl,
                      hint: 'مثال: دفتر مرکزی...',
                      maxLines: 1,
                    ),
                    const SizedBox(height: 14),
                    MatchmakingFormField(
                      label: 'توضیحات (اختیاری)',
                      icon: Icons.notes_rounded,
                      controller: _noteCtl,
                      hint: 'مثال: هماهنگی انجام شد...',
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ===== دکمه ثبت =====
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: _canSubmit ? _submit : null,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.event_available_rounded, size: 19),
                label: Text(
                  widget.reschedule ? 'ذخیره تغییرات' : 'ثبت جلسه دیدار',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ابزار مشترک (تاریخ شمسی) — برای سازگاری با بقیه صفحه
// ============================================================

String introReportPersianDate(DateTime? d) =>
    d == null ? '—' : DateHelper.toPersianDateShort(d);
