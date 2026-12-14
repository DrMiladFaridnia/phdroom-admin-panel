// lib/app/pages/matchmaking/widgets/mobile_filter_sheet.dart
//
// فیلتر تمام‌صفحه موبایل برای «لیست پرونده‌ها»
// - با زدن «فیلترها» یک صفحه کامل با بک‌گراند سفید از پایین به بالا اسلاید می‌شود
// - صفحه اول: عنوان دسته‌های فیلتر (مشکی) + گزینه‌های انتخاب‌شده زیر آن (خاکستری، ریز)
//   ردیف‌ها با خط نازک و کم‌رنگ از محل عنوان جدا می‌شوند (بدون باکس و فاصله زیاد)
// - صفحه دوم: گزینه‌های همان دسته با چک‌باکس سمت راست — چندانتخابی
// - بعد از هر تغییر، تعداد پرونده‌های منطبق از سرور محاسبه می‌شود
// - نوار پایین ثابت: «حذف فیلتر» (سفید، متن و بردر قرمز) + «مشاهده N متقاضی» (پرایمری)

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/matchmaking/models/constants.dart';
import 'package:smart_admin_app/shared/matchmaking/services/case_service.dart';

// ============================================================
// 🎨 رنگ‌های ثابت (صفحه سفید)
// ============================================================

const Color _kPageBackground = Colors.white;
const Color _kTitle = Colors.black;
const Color _kSubtle = Color(0xFF9E9E9E);
const Color _kLine = Color(0xFFECECEC);

// ============================================================
// 📦 نتیجه برگشتی از شیت فیلتر (چندانتخابی)
// ============================================================

class MobileFilterResult {
  const MobileFilterResult({
    this.steps = const [],
    this.genders = const [],
    this.states = const [],
  });

  final List<String> steps;
  final List<String> genders;
  final List<String> states;

  bool get hasAnyFilter =>
      steps.isNotEmpty || genders.isNotEmpty || states.isNotEmpty;
}

// ============================================================
// 🚀 باز کردن شیت (اسلاید از پایین، تمام‌صفحه)
// ============================================================

Future<MobileFilterResult?> showMobileFilterSheet(
  BuildContext context, {
  required int centerId,
  required int regionId,
  String? search,
  List<String> initialSteps = const [],
  List<String> initialGenders = const [],
  List<String> initialStates = const [],
}) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, _, _) => MobileFilterSheet(
        centerId: centerId,
        regionId: regionId,
        search: search,
        initialSteps: initialSteps,
        initialGenders: initialGenders,
        initialStates: initialStates,
      ),
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween(begin: const Offset(0, 1), end: Offset.zero)
              .animate(curved),
          child: child,
        );
      },
    ),
  );
}

// ============================================================
// 🎯 دسته‌های فیلتر
// ============================================================

enum _FilterCategory { step, gender, state }

extension _FilterCategoryX on _FilterCategory {
  String get label => switch (this) {
    _FilterCategory.step => 'مرحله پرونده',
    _FilterCategory.gender => 'جنسیت',
    _FilterCategory.state => 'وضعیت',
  };

  Map<String, String> get options => switch (this) {
    _FilterCategory.step => MatchmakingConstants.stepLabels,
    _FilterCategory.gender => const {'male': 'پسر', 'female': 'دختر'},
    _FilterCategory.state => const {
      'active': 'فعال',
      'inactive': 'غیرفعال',
      'finished': 'تمام شده',
      'archived': 'بایگانی',
    },
  };
}

// ============================================================
// 📄 شیت فیلتر
// ============================================================

class MobileFilterSheet extends StatefulWidget {
  const MobileFilterSheet({
    super.key,
    required this.centerId,
    required this.regionId,
    this.search,
    this.initialSteps = const [],
    this.initialGenders = const [],
    this.initialStates = const [],
  });

  final int centerId;
  final int regionId;
  final String? search;
  final List<String> initialSteps;
  final List<String> initialGenders;
  final List<String> initialStates;

  @override
  State<MobileFilterSheet> createState() => _MobileFilterSheetState();
}

class _MobileFilterSheetState extends State<MobileFilterSheet> {
  final CaseService _caseService = CaseService();

  late final Set<String> _steps;
  late final Set<String> _genders;
  late final Set<String> _states;
  _FilterCategory? _openCategory;

  int? _count;
  bool _isCounting = false;
  int _countToken = 0;

  bool get _hasSelection =>
      _steps.isNotEmpty || _genders.isNotEmpty || _states.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _steps = {...widget.initialSteps};
    _genders = {...widget.initialGenders};
    _states = {...widget.initialStates};
    if (_hasSelection) _refreshCount();
  }

  Set<String> _setFor(_FilterCategory category) => switch (category) {
    _FilterCategory.step => _steps,
    _FilterCategory.gender => _genders,
    _FilterCategory.state => _states,
  };

  /// برچسب گزینه‌های انتخاب‌شده هر دسته (برای نمایش زیر عنوان)
  String _selectedLabelsFor(_FilterCategory category) {
    final options = category.options;
    return _setFor(category)
        .map((v) => options[v] ?? v)
        .join('، ');
  }

  void _toggleValue(_FilterCategory category, String value) {
    final set = _setFor(category);
    if (!set.add(value)) set.remove(value);
    setState(() {});
    _refreshCount();
  }

  void _clearCategory(_FilterCategory category) {
    _setFor(category).clear();
    setState(() {});
    _refreshCount();
  }

  void _clearAll() {
    _countToken++; // کنسل کردن درخواست‌های در جریان
    _steps.clear();
    _genders.clear();
    _states.clear();
    setState(() {
      _count = null;
      _isCounting = false;
    });
  }

  /// محاسبه تعداد پرونده‌های منطبق با فیلترهای فعلی (چندمقداری)
  /// - بین دسته‌ها «و» (AND) و داخل هر دسته «یا» (OR) اعمال می‌شود
  /// - اگر نتیجه صفر شد، آخرین تعداد غیرصفر حفظ می‌شود
  Future<void> _refreshCount() async {
    if (!_hasSelection) {
      if (mounted) {
        setState(() {
          _count = null;
          _isCounting = false;
        });
      }
      return;
    }
    if (widget.centerId == -1 && widget.regionId == -1) return;

    final token = ++_countToken;
    if (mounted) setState(() => _isCounting = true);

    final result = await _caseService.getCases(
      page: 1,
      pageSize: 1,
      centerId: widget.centerId,
      regionId: widget.regionId,
      step: _steps.toList(),
      gender: _genders.toList(),
      state: _states.toList(),
      search: widget.search,
    );

    if (!mounted || token != _countToken) return;
    final newCount = result['success'] ? (result['count'] ?? 0) : null;
    setState(() {
      _isCounting = false;
      if (newCount != null && newCount > 0) {
        _count = newCount;
      } else if (newCount == 0 && (_count == null || _count == 0)) {
        _count = 0;
      }
      // در حالت newCount == 0 و وجود تعداد قبلی، همان تعداد قبلی نمایش داده می‌شود
    });
  }

  void _apply() {
    Navigator.of(context).pop(
      MobileFilterResult(
        steps: _steps.toList(),
        genders: _genders.toList(),
        states: _states.toList(),
      ),
    );
  }

  // ============================================================
  // 📌 Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBackground,
      body: PopScope(
        canPop: _openCategory == null,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && _openCategory != null) {
            setState(() => _openCategory = null);
          }
        },
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => SlideTransition(
                    position: Tween(begin: const Offset(-1, 0), end: Offset.zero)
                        .animate(animation),
                    child: child,
                  ),
                  child: _openCategory == null
                      ? _buildCategoriesPage()
                      : _buildOptionsPage(_openCategory!),
                ),
              ),
              _buildBottomBar(),
            ],
          ),
        ),
      ),
    );
  }

  /// خط جداکننده نازک — از محل عنوان شروع می‌شود و به لبه چپ نمی‌چسبد
  Widget _divider() => Container(
    height: 1,
    margin: const EdgeInsetsDirectional.only(start: 16, end: 16),
    color: _kLine,
  );

  // ------------------------------------------------
  // 🗂 صفحه دسته‌های فیلتر
  // ------------------------------------------------

  Widget _buildCategoriesPage() {
    return Column(
      key: const ValueKey('categories'),
      children: [
        _SheetHeader(
          title: 'فیلترها',
          leading: const SizedBox(width: 44),
          trailing: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(
              IconsaxPlusLinear.close_circle,
              size: 22,
              color: _kSubtle,
            ),
          ),
        ),
        _divider(),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              for (final (i, category) in _FilterCategory.values.indexed) ...[
                _CategoryTile(
                  label: category.label,
                  selectedLabels: _selectedLabelsFor(category),
                  hasValue: _setFor(category).isNotEmpty,
                  onTap: () => setState(() => _openCategory = category),
                ),
                if (i != _FilterCategory.values.length - 1) _divider(),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------
  // 📋 صفحه گزینه‌های یک دسته (چندانتخابی)
  // ------------------------------------------------

  Widget _buildOptionsPage(_FilterCategory category) {
    final selected = _setFor(category);
    return Column(
      key: ValueKey('options-${category.name}'),
      children: [
        _SheetHeader(
          title: category.label,
          leading: IconButton(
            onPressed: () => setState(() => _openCategory = null),
            icon: const Icon(
              IconsaxPlusLinear.arrow_right_2,
              size: 24,
              color: _kTitle,
            ),
          ),
          trailing: selected.isNotEmpty
              ? GestureDetector(
                  onTap: () => _clearCategory(category),
                  child: const Text(
                    'پاک کردن',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                )
              : const SizedBox(width: 44),
        ),
        _divider(),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              for (final (i, entry) in category.options.entries.indexed) ...[
                _OptionTile(
                  label: entry.value,
                  checked: selected.contains(entry.key),
                  onTap: () => _toggleValue(category, entry.key),
                ),
                if (i != category.options.length - 1) _divider(),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------
  // 👣 نوار پایین ثابت (حذف فیلتر + مشاهده نتایج)
  // ------------------------------------------------

  Widget _buildBottomBar() {
    final String primaryLabel;
    if (!_hasSelection) {
      primaryLabel = 'مشاهده همه';
    } else if (_isCounting) {
      primaryLabel = 'در حال محاسبه...';
    } else if (_count == null) {
      primaryLabel = 'مشاهده نتایج';
    } else {
      primaryLabel = 'مشاهده ${NumberHelper.toPersian(_count!)} متقاضی';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: _kPageBackground,
        border: Border(top: BorderSide(color: _kLine, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: _BottomButton(
                label: 'حذف فیلتر',
                background: Colors.white,
                foreground: const Color(0xFFDC2626),
                borderColor: const Color(0xFFDC2626),
                onTap: _hasSelection ? _clearAll : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _BottomButton(
                label: primaryLabel,
                showSpinner: _isCounting,
                background: context.primary,
                foreground: Colors.white,
                onTap: _apply,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 🧩 ویجت‌های داخلی
// ============================================================

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.title,
    required this.leading,
    required this.trailing,
  });

  final String title;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            ?leading,
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _kTitle,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// ردیف دسته فیلتر — عنوان مشکی + گزینه‌های انتخاب‌شده (خاکستری، ریز) زیر آن
class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.label,
    required this.selectedLabels,
    required this.hasValue,
    required this.onTap,
  });

  final String label;
  final String selectedLabels;
  final bool hasValue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _kTitle,
                    ),
                  ),
                  if (hasValue && selectedLabels.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      selectedLabels,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: _kSubtle,
                        height: 1.6,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              IconsaxPlusLinear.arrow_left_2,
              size: 18,
              color: _kSubtle,
            ),
          ],
        ),
      ),
    );
  }
}

/// ردیف گزینه — چک‌باکس سمت راست، چندانتخابی
class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsetsDirectional.only(
          start: 8,
          end: 16,
          top: 4,
          bottom: 4,
        ),
        child: Row(
          children: [
            Checkbox(
              value: checked,
              onChanged: (_) => onTap(),
              activeColor: context.primary,
              checkColor: Colors.white,
              fillColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return context.primary;
                }
                return Colors.white; // داخل باکس انتخاب‌نشده سفید است
              }),
              side: const BorderSide(
                color: Color(0xFF6B6B6B),
                width: 2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: _kTitle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomButton extends StatelessWidget {
  const _BottomButton({
    required this.label,
    required this.background,
    required this.foreground,
    this.borderColor,
    this.onTap,
    this.showSpinner = false,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final VoidCallback? onTap;
  final bool showSpinner;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: borderColor != null
                ? Border.all(color: borderColor!, width: 1.5)
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showSpinner) ...[
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: foreground,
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
