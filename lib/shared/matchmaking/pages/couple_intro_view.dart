// lib/app/pages/customer/couple_intro_view.dart
//
// «جزئیات معرفی / تطبیق همسر» — صفحه موبایل فارسی RTL
// سوار بر MobilePageScaffold (هدر استاندارد پروژه — هم‌ساختار با فرم همسریابی)
// بدنه با پالت تم پروژه (Theme-driven) — بدون رنگ هاردکد
//
// ساختار (سه تب):
//   بخش معرفی (دو پروفایل با عکس جنسیتی + درصد تطابق)
//   → مشخصات (فقط مشخصات گزینه) / اولویت‌ها (فقط عنوان + اهمیت) / آمار و نتیجه
//   → دکمه «ارسال درخواست» با رنگ Primary

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/matchmaking/services/smart_match_service.dart';
import 'package:smart_admin_app/shared/matchmaking/services/acquaintance_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_page_scaffold/mobile_page_scaffold.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_data.dart';
import 'package:smart_admin_app/shared/dialogs/mobile_dialogs/subscription_gate_dialog_view.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

// ============================================================
// 🎨 Design System — مبتنی بر تم پروژه (Theme-driven)
// ============================================================

const String _font = 'Vazirmatn';
const String _faDigits = '۰۱۲۳۴۵۶۷۸۹';

String _faNum(num value) {
  var result = '';
  for (final ch in value.toStringAsFixed(0).split('')) {
    final parsed = int.tryParse(ch);
    result += parsed != null ? _faDigits[parsed] : ch;
  }
  return result;
}

Color _navy(BuildContext c) => c.onSurface;
Color _muted(BuildContext c) => c.onSurfaceVariant;
Color _softMuted(BuildContext c) => c.onSurfaceVariant.withValues(alpha: 0.7);
Color _border(BuildContext c) => c.outlineVariant;
Color _card(BuildContext c) => c.cardBackground;
Color _bg(BuildContext c) =>
    Color.alphaBlend(c.primary.withValues(alpha: 0.035), c.cardBackground);
Color _primary(BuildContext c) => c.primary;
Color _primaryLight(BuildContext c) => c.accentContainer;
Color _pink(BuildContext c) => c.error;
Color _pinkLight(BuildContext c) =>
    Color.alphaBlend(c.error.withValues(alpha: 0.08), _card(c));
Color _green(BuildContext c) => c.success;

TextStyle _ts(BuildContext c, double size, FontWeight weight, Color color) =>
    TextStyle(
      fontFamily: _font,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.35,
    );

const List<BoxShadow> _softShadow = [
  BoxShadow(
    color: Color.fromRGBO(16, 27, 61, 0.05),
    blurRadius: 14,
    offset: Offset(0, 4),
  ),
];

// عکس پروفایل بر اساس جنسیت
const String _boyImage = 'assets/images/gender_image/boys.png';
const String _girlImage = 'assets/images/gender_image/girls.png';

String _genderImage(String? gender) =>
    gender == 'male' ? _boyImage : _girlImage;

/// ترجمه مقدار خام انگلیسی (snake_case) به برچسب فارسی با OptionsData.
/// اگر مقدار فارسی باشد دست‌نخورده برمی‌گردد؛ اگر ترجمه نبود همان خام برمی‌گردد.
final RegExp _asciiRe = RegExp(r'^[A-Za-z0-9_\s\-،,]+$');

String _faValue(String raw) {
  final v = raw.trim();
  if (v.isEmpty || v == 'null' || v == '—') return '';
  if (!_asciiRe.hasMatch(v)) return v; // فارسی است
  const lists = [
    OptionsData.maritalStatus,
    OptionsData.educationLevel,
    OptionsData.educationStatus,
    OptionsData.educationGroup,
    OptionsData.jobCategory,
    OptionsData.incomeRange,
    OptionsData.employmentStatus,
    OptionsData.religiosityLevel,
    OptionsData.hijabStyle,
    OptionsData.makeup,
    OptionsData.menDress,
    OptionsData.hobbies,
    OptionsData.ethnicity,
    OptionsData.familyWealth,
  ];
  for (final list in lists) {
    for (final o in list) {
      if (o.value == v) return o.label;
    }
  }
  return v;
}

/// رنگ بر اساس درصد تطابق — کم: قرمز، متوسط: نارنجی، خوب: سبز، عالی: تم
Color _percentColor(BuildContext c, double percent) {
  if (percent >= 85) return _primary(c);
  if (percent >= 70) return _green(c);
  if (percent >= 50) return c.warning;
  return _pink(c);
}

// ============================================================
// 🧰 داده — ردیف‌های اولویت و فیلتر «فقط مهم‌ها»
// ============================================================

/// ردیف‌های اولویت متقاضیِ لاگین‌شده (boy_priority_rows خروجی smart-search/detail/)
List<Map<String, dynamic>> _priorityRowsOf(Map<String, dynamic>? detail) {
  if (detail == null) return const [];
  final rows = detail['boy_priority_rows'];
  if (rows is! List) return const [];
  return rows.whereType<Map<String, dynamic>>().toList();
}

/// برچسب‌های اهمیت از بک‌اند: «خط قرمز | خیلی مهم | مهم است | نسبتاً مهم است |
/// اهمیت کمی دارد | فرقی نمی‌کند» — چهار تای اول «مهم» محسوب می‌شوند.
bool _isImportant(String? importance) {
  final imp = (importance ?? '').trim();
  if (imp.isEmpty) return false;
  if (imp.contains('خط قرمز')) return true;
  if (imp.contains('خیلی')) return true;
  if (imp.contains('مهم') && !imp.contains('کمی')) return true;
  return false;
}

/// آیکون مناسب هر مشخصه/اولویت (بر اساس عنوان فارسی ردیف)
IconData _specIcon(String title) {
  final t = title.trim();
  if (t.contains('تحصیل') || t.contains('مدرک') || t.contains('دانشگاه')) {
    return Icons.school_outlined;
  }
  if (t.contains('سن') || t.contains('اختلاف سنی')) {
    return Icons.cake_outlined;
  }
  if (t.contains('شغل') || t.contains('اشتغال') || t.contains('درآمد')) {
    return Icons.work_outline_rounded;
  }
  if (t.contains('سکونت') || t.contains('شهر') || t.contains('استان')) {
    return Icons.location_on_outlined;
  }
  if (t.contains('دین') ||
      t.contains('مذهب') ||
      t.contains('عباد') ||
      t.contains('نماز') ||
      t.contains('روزه')) {
    return Icons.mosque_outlined;
  }
  if (t.contains('پوشش') ||
      t.contains('حجاب') ||
      t.contains('چادر') ||
      t.contains('آرایش')) {
    return Icons.checkroom_outlined;
  }
  if (t.contains('قد') ||
      t.contains('وزن') ||
      t.contains('ظاهر') ||
      t.contains('چشم') ||
      t.contains('پوست')) {
    return Icons.accessibility_new_outlined;
  }
  if (t.contains('سلامت') ||
      t.contains('بیمار') ||
      t.contains('معیوب') ||
      t.contains('معلول')) {
    return Icons.health_and_safety_outlined;
  }
  if (t.contains('خانواده') || t.contains('قوم') || t.contains('تمکن')) {
    return Icons.family_restroom_outlined;
  }
  if (t.contains('تأهل') ||
      t.contains('تاهل') ||
      t.contains('ازدواج') ||
      t.contains('فرزند') ||
      t.contains('بچه')) {
    return Icons.favorite_border_rounded;
  }
  if (t.contains('مهریه') || t.contains('جهیزیه')) {
    return Icons.request_quote_outlined;
  }
  if (t.contains('مهاجر')) return Icons.flight_takeoff_outlined;
  if (t.contains('سبک زندگی') || t.contains('نگرش') || t.contains('مشترک')) {
    return Icons.home_outlined;
  }
  return Icons.badge_outlined;
}

/// رنگ اهمیت — خط قرمز قرمز، خیلی مهم تم، مهم نارنجی
Color _importanceColor(BuildContext c, String importance) {
  if (importance.contains('خط قرمز')) return _pink(c);
  if (importance.contains('خیلی')) return _primary(c);
  return _orangeCompat(c);
}

Color _orangeCompat(BuildContext c) => c.warning;

// ============================================================
// 📄 صفحه اصلی
// ============================================================

class CoupleIntroView extends StatefulWidget {
  const CoupleIntroView({
    super.key,
    this.candidateName,
    this.candidateMeta,
    this.candidateJob,
    this.myName,
    this.matchPercent,
    this.requestId,
    this.candidateId,
    this.sourceCaseId,
    this.targetCaseId,
    this.allowIntroduce = true,
  });

  final String? candidateName;
  final String? candidateMeta;
  final String? candidateJob;
  final String? myName;
  final double? matchPercent;
  final int? requestId;

  /// شناسه گزینه (برای دریافت جزئیات واقعی از سرور)
  final int? candidateId;

  /// پرونده مبدأ / مقصد برای معرفی کارشناسی
  final int? sourceCaseId;
  final int? targetCaseId;

  /// مشتری دکمهٔ معرفی را نمی‌بیند؛ فقط واسط/کارشناس یا جریان requestId
  final bool allowIntroduce;

  @override
  State<CoupleIntroView> createState() => _CoupleIntroViewState();
}

class _CoupleIntroViewState extends State<CoupleIntroView> {
  int _tab = 1;
  bool _sent = false;
  bool _rejected = false;
  bool _loading = true;

  /// جزئیات واقعی گزینه (خروجی smart-search/detail/)
  Map<String, dynamic>? _detail;

  /// اطلاعات کاربر لاگین‌شده (نام و جنسیت واقعی از /customers/me/)
  String? _myName;
  String? _myGender;

  /// مشاهدهٔ پروفایل طرف مقابل فقط وقتی خود کاربر عکس پروفایل دارد.
  bool _hasProfilePhoto = false;
  bool _myInfoLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadMyInfo();
    if (widget.candidateId != null) {
      _loadDetail();
    } else {
      _loading = false;
    }
  }

  bool get _canViewOtherProfile => _hasProfilePhoto;

  /// نام و جنسیت واقعی کاربر لاگین‌شده
  Future<void> _loadMyInfo() async {
    try {
      final resp = await ApiClient().dio.get('/customers/me/');
      final data = resp.data;
      if (!mounted || data is! Map) return;
      final first = data['first_name']?.toString() ?? '';
      final last = data['last_name']?.toString() ?? '';
      final profile = data['profile'];
      final photo = profile is Map ? profile['photo'] : null;
      final hasPhoto = photo != null && photo.toString().trim().isNotEmpty;
      setState(() {
        _myName = ('$first $last').trim();
        _myGender = data['gender']?.toString();
        _hasProfilePhoto = hasPhoto;
        _myInfoLoaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _myInfoLoaded = true);
    }
  }

  Future<void> _loadDetail() async {
    final result = await SmartMatchService().mySmartSearchDetail(
      candidateId: widget.candidateId!,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result['success'] == true) {
        _detail = result['data'] as Map<String, dynamic>?;
      }
    });
  }

  double get _matchPercent {
    if (_detail != null && _detail!['scores'] is Map) {
      final s = (_detail!['scores'] as Map)['combined'];
      if (s is num) return s.toDouble();
    }
    return widget.matchPercent ?? 86;
  }

  String get _candidateName {
    if (_detail != null && _detail!['candidate'] is Map) {
      final n = (_detail!['candidate'] as Map)['full_name'];
      if (n is String && n.isNotEmpty) return n;
    }
    return widget.candidateName ?? 'گزینه';
  }

  String? get _candidateGender {
    if (_detail != null && _detail!['candidate'] is Map) {
      final g = (_detail!['candidate'] as Map)['gender'];
      if (g is String) return g;
    }
    return null;
  }

  int? get _candidateCaseId {
    if (widget.targetCaseId != null) return widget.targetCaseId;
    if (_detail != null && _detail!['candidate'] is Map) {
      final c = (_detail!['candidate'] as Map)['case_id'];
      if (c is num) return c.toInt();
    }
    return null;
  }

  bool get _asCustomerViewer {
    try {
      return ((Provider.of<AuthProvider>(context, listen: false)).userType == 'customer');
    } catch (_) {
      return false;
    }
  }

  /// نمایش دکمهٔ معرفی: فقط برای واسط/کارشناس، یا جریان تأیید requestId
  bool get _canShowIntroduce =>
      widget.requestId != null ||
      (widget.allowIntroduce && !_asCustomerViewer);

  String get _myDisplayName {
    final fromWidget = widget.myName?.trim() ?? '';
    if (fromWidget.isNotEmpty) return fromWidget;
    return _myName?.trim() ?? '';
  }

  void _onTabChanged(int i) {
    if (i == _tab) return;
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    return MobilePageScaffold(
      title: 'جزئیات معرفی',
      backgroundColor: _bg(context),
      maxBodyWidth: 560,
      bodyPadding: const EdgeInsets.only(top: 16, bottom: 120),
      body: _loading
          ? const SizedBox(
              height: 420,
              child: Center(child: CircularProgressIndicator()),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopIntro(
                  candidateName: _candidateName,
                  candidateGender: _candidateGender,
                  myName: _myDisplayName,
                  myGender: _myGender,
                  matchPercent: _matchPercent,
                ),
                const SizedBox(height: 14),
                _TabBarSection(index: _tab, onChanged: _onTabChanged),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.02),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: _buildTabContent(ValueKey<int>(_tab)),
                ),
              ],
            ),
    );
  }

  Widget _buildTabContent(Key key) {
    if (_tab != 2 && _myInfoLoaded && !_canViewOtherProfile) {
      return _PhotoRequiredGate(key: key);
    }
    return switch (_tab) {
      0 => _SpecsTab(key: key, detail: _detail),
      2 => _StatsTab(
        key: key,
        sent: _sent,
        rejected: _rejected,
        onSend: _sendRequest,
        onReject: _reject,
        detail: _detail,
        matchPercent: _matchPercent,
        showIntroduceActions: _canShowIntroduce,
      ),
      _ => _PrioritiesTab(key: key, detail: _detail),
    };
  }

  /// ارسال درخواست معرفی به گزینه
  Future<void> _sendRequest() async {
    if (!_canShowIntroduce) return;

    // اگر requestId موجود است (جریان معرفی موجود)، همان تأیید می‌شود
    final requestId = widget.requestId;
    if (requestId != null) {
      final confirmed = await DialogService().confirmAction(
        context: context,
        title: 'ارسال درخواست معرفی',
        message: 'آیا از ارسال درخواست معرفی به «$_candidateName» اطمینان دارید؟',
        confirmText: 'ارسال',
        cancelText: 'انصراف',
      );
      if (confirmed != true || !mounted) return;
      setState(() {
        _sent = true;
        _rejected = false;
      });
      final result = await AcquaintanceService().myDecideRequest(
        requestId: requestId,
        action: 'approve',
      );
      if (!mounted) return;
      if (result['success'] == true) {
        ToastService().showSuccessGlobal('درخواست معرفی با موفقیت ارسال شد.');
      } else {
        ToastService().showErrorGlobal(
          result['error']?.toString() ?? 'خطا در ارسال درخواست',
        );
      }
      return;
    }

    // مشتری نباید معرفی جدید بسازد
    if (_asCustomerViewer) {
      ToastService().showErrorGlobal(
        'امکان ارسال معرفی برای حساب مشتری وجود ندارد.',
      );
      return;
    }

    final caseId = _candidateCaseId;
    final sourceCaseId = widget.sourceCaseId;
    if (caseId == null) {
      _toast('پرونده گزینه در دسترس نیست');
      return;
    }
    if (sourceCaseId == null) {
      ToastService().showErrorGlobal(
        'پروندهٔ متقاضی مبدأ در دسترس نیست؛ '
        'از صفحهٔ پروندهٔ فعال برای این متقاضی معرفی انجام شود.',
      );
      return;
    }

    final bool lowMatch = _matchPercent < 75;
    final confirmed = await DialogService().confirmAction(
      context: context,
      title: lowMatch ? 'درصد تطابق پایین' : 'معرفی به فرد',
      message: lowMatch
          ? 'میزان تطابق «$_candidateName» (${_matchPercent.round()}٪) کمتر از ۷۵٪ است. '
              'آیا از معرفی مطمئن هستید؟'
          : 'آیا از معرفی «$_candidateName» به این متقاضی اطمینان دارید؟',
      confirmText: 'تایید',
      cancelText: 'انصراف',
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _sent = true;
      _rejected = false;
    });

    final result = await AcquaintanceService().staffCreateRequest(
      caseId: sourceCaseId,
      targetCaseId: caseId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('درخواست معرفی با موفقیت ارسال شد.');
    } else {
      setState(() => _sent = false);
      final code = (result['code'] ?? '').toString();
      final message = result['error']?.toString() ?? 'خطا در ارسال درخواست';
      if (CommerceErrorHandler.isGateCode(code)) {
        await showSubscriptionGateDialog(
          context,
          errorCode: code,
          messageOverride: message,
          nextAvailableAt: CommerceErrorHandler.nextAvailableIn(
            (result['details'] as Map?)?.cast<String, dynamic>(),
          ),
          featureKey: 'matchmaking.match_request',
          featureTitle: 'ارسال معرفی',
          allowPurchaseCta: false,
        );
      } else {
        ToastService().showErrorGlobal(message);
      }
    }
  }

  Future<void> _reject() async {
    final confirmed = await DialogService().confirmAction(
      context: context,
      title: 'رد معرفی',
      message: 'آیا از رد این معرفی اطمینان دارید؟',
      confirmText: 'رد',
      cancelText: 'انصراف',
      confirmColor: _pink(context),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _rejected = true;
      _sent = false;
    });
    final requestId = widget.requestId;
    if (requestId == null) {
      ToastService().showSuccessGlobal('این گزینه از نتایج شما حذف شد.');
      return;
    }
    final result = await AcquaintanceService().myDecideRequest(
      requestId: requestId,
      action: 'reject',
    );
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('معرفی رد شد.');
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در رد معرفی',
      );
    }
  }

  void _toast(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: _ts(context, 12.5, FontWeight.w600, _navy(context)),
          ),
          backgroundColor: _card(context),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }
}

// ============================================================
// 🎴 TOP — بخش معرفی (دو پروفایل با عکس جنسیتی + درصد تطابق)
// ============================================================

class _TopIntro extends StatelessWidget {
  final String? candidateName;
  final String? candidateGender;
  final String? myName;
  final String? myGender;
  final double? matchPercent;

  const _TopIntro({
    this.candidateName,
    this.candidateGender,
    this.myName,
    this.myGender,
    this.matchPercent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: _card(context),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
        boxShadow: _softShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: _PersonSummary(
              name: candidateName ?? 'گزینه',
              imageAsset: _genderImage(candidateGender),
              tint: _pink(context),
            ),
          ),
          _MatchRing(matchPercent: matchPercent),
          Expanded(
            child: _PersonSummary(
              name: myName ?? '',
              imageAsset: _genderImage(myGender),
              tint: _green(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonSummary extends StatelessWidget {
  const _PersonSummary({
    required this.name,
    required this.imageAsset,
    required this.tint,
  });

  /// اگر خالی باشد، متن نام نمایش داده نمی‌شود (بدون نام جعلی)
  final String name;
  final String imageAsset;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final hasName = name.trim().isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 54,
          height: 54,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _card(context),
            border: Border.all(color: tint.withValues(alpha: 0.4), width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(16, 27, 61, 0.08),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: ClipOval(
            child: SmartImage.asset(
              imageAsset,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) =>
                  Icon(Icons.person_rounded, size: 26, color: tint),
            ),
          ),
        ),
        if (hasName) ...[
          const SizedBox(height: 7),
          Text(
            name.trim(),
            style: _ts(context, 12.5, FontWeight.w700, _navy(context)),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}

class _MatchRing extends StatelessWidget {
  final double? matchPercent;
  const _MatchRing({this.matchPercent});

  @override
  Widget build(BuildContext context) {
    final p = matchPercent ?? 86;
    final color = _percentColor(context, p);
    return Container(
      width: 72,
      height: 72,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.alphaBlend(color.withValues(alpha: 0.10), _card(context)),
        border: Border.all(color: color, width: 3),
      ),
      child: Center(
        child: Text(
          '${p.round()}٪',
          style: _ts(context, 17, FontWeight.w800, color),
        ),
      ),
    );
  }
}

// ============================================================
// 📑 TAB BAR — مشخصات / اولویت‌ها / آمار و نتیجه
// ============================================================

class _TabBarSection extends StatelessWidget {
  const _TabBarSection({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const _tabs = ['مشخصات', 'اولویت\u200cها', 'آمار و نتیجه'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _card(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border(context)),
      ),
      child: Row(
        children: [
          for (int i = 0; i < _tabs.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: _TabBtn(
                label: _tabs[i],
                active: index == i,
                onTap: () => onChanged(i),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TabBtn extends StatelessWidget {
  const _TabBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? _primaryLight(context) : _card(context),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 40,
          child: Center(
            child: Text(
              label,
              style: _ts(
                context,
                12,
                active ? FontWeight.w700 : FontWeight.w600,
                active ? _primary(context) : _muted(context),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 📦 بدنه تب‌ها — Column ساده؛ اسکرول کل صفحه را MobilePageScaffold
// (SingleChildScrollView) تأمین می‌کند تا Layout با ارتفاع نامحدود نشکند
// ============================================================

class _TabContent extends StatelessWidget {
  const _TabContent({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

// ============================================================
// 🧩 کامپوننت‌های مشترک
// ============================================================

class _IconCircle extends StatelessWidget {
  const _IconCircle({required this.icon, required this.bg, required this.fg});

  final IconData icon;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, size: 20, color: fg),
    );
  }
}

class _ImportanceChip extends StatelessWidget {
  const _ImportanceChip({
    required this.label,
    required this.color,
    required this.bg,
  });

  final String label;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: _ts(context, 10, FontWeight.w600, color)),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: _ts(context, 17, FontWeight.w800, _navy(context))),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: _ts(context, 13, FontWeight.w500, _softMuted(context)),
          ),
        ],
      ],
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _primaryLight(context).withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border(context)),
      ),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, size: 34, color: _primary(context)),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: _ts(context, 13, FontWeight.w600, _navy(context)),
          ),
        ],
      ),
    );
  }
}

class _PhotoRequiredGate extends StatelessWidget {
  const _PhotoRequiredGate({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _card(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border(context)),
          boxShadow: _softShadow,
        ),
        child: Column(
          children: [
            Icon(Icons.photo_camera_outlined, size: 36, color: _primary(context)),
            const SizedBox(height: 12),
            Text(
              'برای مشاهده پروفایل طرف مقابل، ابتدا عکس پروفایل خود را ثبت کنید.',
              textAlign: TextAlign.center,
              style: _ts(context, 13.5, FontWeight.w700, _navy(context)),
            ),
            const SizedBox(height: 8),
            Text(
              'پس از بارگذاری عکس، مشخصات و اولویت‌های گزینه برای شما نمایش داده می‌شود.',
              textAlign: TextAlign.center,
              style: _ts(context, 12, FontWeight.w500, _muted(context)),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 🗂️ TAB مشخصات — فقط مشخصات گزینه (بدون درصد)
// ============================================================

class _RowSpec {
  const _RowSpec({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;
}

class _SpecsTab extends StatelessWidget {
  const _SpecsTab({super.key, this.detail});

  final Map<String, dynamic>? detail;

  /// مشخصات گزینه فقط از داده‌های واقعی مدل candidate
  List<_RowSpec> _specsOf() {
    final cand = (detail?['candidate'] as Map?)?.cast<String, dynamic>();
    if (cand == null) return const [];

    String kv(String key) => _faValue(() {
      final v = cand[key];
      if (v is Map) return (v['label'] ?? '').toString();
      if (v is String) return v;
      return '';
    }());

    final specs = <_RowSpec>[];

    final age = cand['age'];
    if (age is num) {
      specs.add(
        _RowSpec(
          icon: Icons.cake_outlined,
          title: 'سن',
          value: '${_faNum(age)} ساله',
        ),
      );
    }

    final city = _faValue((cand['city'] ?? '').toString());
    if (city.isNotEmpty) {
      specs.add(
        _RowSpec(
          icon: Icons.location_on_outlined,
          title: 'محل سکونت',
          value: city,
        ),
      );
    }

    final province = _faValue((cand['province'] ?? '').toString());
    if (province.isNotEmpty && province != city) {
      specs.add(
        _RowSpec(icon: Icons.map_outlined, title: 'استان', value: province),
      );
    }

    final edu = kv('education');
    final eduField = (cand['education_field'] ?? '').toString().trim();
    if (edu.isNotEmpty || eduField.isNotEmpty) {
      specs.add(
        _RowSpec(
          icon: Icons.school_outlined,
          title: 'تحصیلات',
          value: [edu, eduField].where((s) => s.isNotEmpty).join(' - '),
        ),
      );
    }

    final job = kv('job');
    final jobTitle = _faValue((cand['job_title'] ?? '').toString());
    if (job.isNotEmpty || jobTitle.isNotEmpty) {
      specs.add(
        _RowSpec(
          icon: Icons.work_outline_rounded,
          title: 'شغل',
          value: [jobTitle, job].where((s) => s.isNotEmpty).join(' - '),
        ),
      );
    }

    final employment = kv('employment');
    if (employment.isNotEmpty) {
      specs.add(
        _RowSpec(
          icon: Icons.business_center_outlined,
          title: 'وضعیت اشتغال',
          value: employment,
        ),
      );
    }

    final income = kv('income');
    if (income.isNotEmpty) {
      specs.add(
        _RowSpec(
          icon: Icons.account_balance_wallet_outlined,
          title: 'درآمد',
          value: income,
        ),
      );
    }

    final marital = kv('marital_status');
    if (marital.isNotEmpty) {
      specs.add(
        _RowSpec(
          icon: Icons.favorite_border_rounded,
          title: 'وضعیت تأهل',
          value: marital,
        ),
      );
    }

    final religiosity = kv('religiosity');
    if (religiosity.isNotEmpty) {
      specs.add(
        _RowSpec(
          icon: Icons.mosque_outlined,
          title: 'دین و دینداری',
          value: religiosity,
        ),
      );
    }

    final gender = cand['gender']?.toString();
    if (gender == 'female') {
      final hijab = kv('hijab');
      if (hijab.isNotEmpty) {
        specs.add(
          _RowSpec(icon: Icons.checkroom_outlined, title: 'پوشش', value: hijab),
        );
      }
      final makeup = kv('makeup');
      if (makeup.isNotEmpty) {
        specs.add(
          _RowSpec(
            icon: Icons.face_retouching_natural_outlined,
            title: 'آرایش',
            value: makeup,
          ),
        );
      }
    }

    final height = cand['height'];
    if (height is num) {
      specs.add(
        _RowSpec(
          icon: Icons.height_rounded,
          title: 'قد',
          value: '${_faNum(height)} سانتی\u200cمتر',
        ),
      );
    }

    final weight = cand['weight'];
    if (weight is num) {
      specs.add(
        _RowSpec(
          icon: Icons.monitor_weight_outlined,
          title: 'وزن',
          value: '${_faNum(weight)} کیلوگرم',
        ),
      );
    }

    final hobbies = cand['hobbies'];
    if (hobbies is List && hobbies.isNotEmpty) {
      final labels = hobbies
          .map((e) => _faValue(e.toString()))
          .where((s) => s.isNotEmpty)
          .toList();
      if (labels.isNotEmpty) {
        specs.add(
          _RowSpec(
            icon: Icons.interests_outlined,
            title: 'سرگرمی\u200cها',
            value: labels.join('، '),
          ),
        );
      }
    }

    return specs;
  }

  @override
  Widget build(BuildContext context) {
    final specs = _specsOf();
    if (specs.isEmpty) {
      return _TabContent(
        key: key,
        children: [
          const _SectionHeader(title: 'مشخصات گزینه'),
          const SizedBox(height: 12),
          const _EmptyMessage(message: 'اطلاعات مشخصات برای نمایش وجود ندارد'),
        ],
      );
    }

    return _TabContent(
      key: key,
      children: [
        const _SectionHeader(title: 'مشخصات گزینه'),
        const SizedBox(height: 12),
        for (final s in specs) ...[
          _SpecCard(icon: s.icon, title: s.title, value: s.value),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _SpecCard extends StatelessWidget {
  const _SpecCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border(context)),
        boxShadow: _softShadow,
      ),
      child: Row(
        children: [
          _IconCircle(
            icon: icon,
            bg: _primaryLight(context),
            fg: _primary(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: _ts(context, 13.5, FontWeight.w700, _navy(context)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: _ts(context, 12, FontWeight.w600, _muted(context)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
// 🗂️ TAB اولویت‌ها — فقط اولویت مهم + اهمیت آن (بدون موارد اضافه)
// ============================================================

class _PrioritiesTab extends StatelessWidget {
  const _PrioritiesTab({super.key, this.detail});

  final Map<String, dynamic>? detail;

  @override
  Widget build(BuildContext context) {
    final allRows = _priorityRowsOf(detail);
    final rows = allRows
        .where((r) => _isImportant(r['importance'] as String?))
        .toList();

    if (rows.isEmpty) {
      return _TabContent(
        key: key,
        children: [
          const _SectionHeader(
            title: 'اولویت\u200cها',
            subtitle: 'اولویت\u200cهای مهم شما برای همسر آینده',
          ),
          const SizedBox(height: 12),
          _EmptyMessage(
            message: allRows.isEmpty
                ? 'اولویتی برای نمایش وجود ندارد'
                : 'اولویت مهمی ثبت نشده است',
          ),
        ],
      );
    }

    return _TabContent(
      key: key,
      children: [
        const _SectionHeader(
          title: 'اولویت\u200cها',
          subtitle: 'اولویت\u200cهای مهم شما برای همسر آینده',
        ),
        const SizedBox(height: 12),
        for (final r in rows) ...[
          _PriorityCard(
            title: (r['title'] as String?) ?? '—',
            value: _faValue((r['boy_value'] as String?) ?? ''),
            importance: (r['importance'] as String?) ?? '—',
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _PriorityCard extends StatelessWidget {
  const _PriorityCard({
    required this.title,
    required this.value,
    required this.importance,
  });

  final String title;
  final String value;
  final String importance;

  @override
  Widget build(BuildContext context) {
    final impColor = _importanceColor(context, importance);
    final hasValue =
        value.trim().isNotEmpty && value.trim() != '—' && value != 'null';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border(context)),
        boxShadow: _softShadow,
      ),
      child: Row(
        children: [
          _IconCircle(
            icon: _specIcon(title),
            bg: _primaryLight(context),
            fg: _primary(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: _ts(context, 13.5, FontWeight.w700, _navy(context)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (hasValue) ...[
                  const SizedBox(height: 3),
                  Text(
                    value.trim(),
                    style: _ts(context, 12, FontWeight.w500, _muted(context)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          _ImportanceChip(
            label: importance,
            color: impColor,
            bg: Color.alphaBlend(
              impColor.withValues(alpha: 0.10),
              _card(context),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 🗂️ TAB آمار و نتیجه
// ============================================================

class _StatsTab extends StatelessWidget {
  const _StatsTab({
    super.key,
    required this.sent,
    required this.rejected,
    required this.onSend,
    required this.onReject,
    this.detail,
    this.matchPercent,
    this.showIntroduceActions = true,
  });

  final bool sent;
  final bool rejected;
  final VoidCallback onSend;
  final VoidCallback onReject;
  final Map<String, dynamic>? detail;
  final double? matchPercent;
  final bool showIntroduceActions;

  double get _combined => _detailScores?['combined'] ?? matchPercent ?? 86;
  double get _mutual => _detailScores?['mutual'] ?? 0;
  double get _compatibility => _detailScores?['compatibility'] ?? 0;
  double get _aToB => _detailScores?['a_to_b'] ?? 0;
  double get _bToA => _detailScores?['b_to_a'] ?? 0;

  Map<String, dynamic>? get _detailScores {
    if (detail?['scores'] is Map) {
      return detail!['scores'] as Map<String, dynamic>;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return _TabContent(
      key: key,
      children: [
        const _SectionHeader(
          title: 'آمار و نتیجه',
          subtitle: 'جمع\u200cبندی میزان تطابق',
        ),
        const SizedBox(height: 12),
        _SummaryCard(percent: _combined),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MiniStat(
                value: '${_aToB.round()}٪',
                label: 'تطابق مشخصات',
                valueColor: _percentColor(context, _aToB),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniStat(
                value: '${_compatibility.round()}٪',
                label: 'تطابق اولویت\u200cها',
                valueColor: _percentColor(context, _compatibility),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MiniStat(
                value: '${_mutual.round()}٪',
                label: 'سازگاری کلی',
                valueColor: _percentColor(context, _mutual),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniStat(
                value: '${_bToA.round()}٪',
                label: 'تطابق از نگاه گزینه',
                valueColor: _percentColor(context, _bToA),
              ),
            ),
          ],
        ),
        if (showIntroduceActions) ...[
          const SizedBox(height: 16),
          Text(
            'تصمیم درباره این معرفی',
            style: _ts(context, 13.5, FontWeight.w700, _navy(context)),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _SendButton(
                  label: 'ارسال درخواست',
                  selected: sent,
                  dimmed: rejected,
                  onTap: onSend,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionButton(
                  label: 'رد معرفی',
                  icon: Icons.close_rounded,
                  selected: rejected,
                  dimmed: sent,
                  onTap: onReject,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({this.percent = 86});

  final double percent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border(context)),
        boxShadow: _softShadow,
      ),
      child: Column(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color.alphaBlend(
                _percentColor(context, percent).withValues(alpha: 0.10),
                _card(context),
              ),
              border: Border.all(
                color: _percentColor(context, percent),
                width: 4,
              ),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${percent.round()}٪',
                    style: _ts(
                      context,
                      22,
                      FontWeight.w800,
                      _percentColor(context, percent),
                    ),
                  ),
                  Text(
                    'تطابق',
                    style: _ts(context, 10, FontWeight.w600, _muted(context)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'تطابق کلی',
            style: _ts(context, 13, FontWeight.w700, _navy(context)),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: _card(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border(context)),
        boxShadow: _softShadow,
      ),
      child: Column(
        children: [
          Text(value, style: _ts(context, 17, FontWeight.w800, valueColor)),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            style: _ts(context, 10.5, FontWeight.w600, _muted(context)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// دکمه اصلی — رنگ Primary با متن «ارسال درخواست»
class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.label,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: dimmed ? 0.45 : 1,
      child: Material(
        color: _primary(context),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: dimmed ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 46,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected
                      ? Icons.check_circle_outline_rounded
                      : Icons.send_outlined,
                  size: 18,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: _ts(context, 12.5, FontWeight.w700, Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: dimmed ? 0.45 : 1,
      child: Material(
        color: selected ? _pinkLight(context) : _card(context),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: dimmed ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _pink(context).withValues(alpha: 0.55)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: _pink(context)),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: _ts(context, 12.5, FontWeight.w700, _pink(context)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
