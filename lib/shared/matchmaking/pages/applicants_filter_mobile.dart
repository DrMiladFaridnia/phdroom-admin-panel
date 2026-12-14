// lib/app/pages/customer/applicants_filter_mobile.dart
//
// فیلتر تمام‌صفحهٔ موبایل «مرور متقاضیان» — همان الگوی
// pages/matchmaking/widgets/mobile_filter_sheet.dart (صفحهٔ لیست پرونده‌ها):
//  - با زدن «فیلترها» صفحهٔ سفیدِ تمام‌صفحه از پایین به بالا اسلاید می‌شود
//  - صفحهٔ اول: دسته‌ها (بخش‌های اسکیما) + خلاصهٔ انتخاب‌شده زیر هر عنوان
//  - صفحهٔ دوم: فیلدهای همان بخش — گزینه‌دارها با چک‌باکس چندانتخابی،
//    عددی‌ها با دو کادر حداقل/حداکثر، متنی‌ها با ورودی متن
//  - بعد از هر تغییر، تعداد متقاضیانِ منطبق از سرور شمارش می‌شود
//  - نوار پایین ثابت: «حذف فیلتر» (قرمز) + «مشاهده N متقاضی» (پرایمری)

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/applicants_browse_models.dart';

// ============================================================
// 🎨 رنگ‌های ثابت (صفحهٔ سفید — مثل شیت پرونده‌ها)
// ============================================================

const Color _kPageBackground = Colors.white;
const Color _kTitle = Colors.black;
const Color _kSubtle = Color(0xFF9E9E9E);
const Color _kLine = Color(0xFFECECEC);
const Color _kDanger = Color(0xFFDC2626);
const String _kFont = 'Vazirmatn';

const _faDigits = '۰۱۲۳۴۵۶۷۸۹';

String _fa(String input) {
  final buf = StringBuffer();
  for (final ch in input.runes) {
    final code = ch - 0x30;
    buf.write(
      (code >= 0 && code <= 9) ? _faDigits[code] : String.fromCharCode(ch),
    );
  }
  return buf.toString();
}

/// فیلتر مجازی «سن» — در ranges بک‌اند هست ولی در filters خیر
/// (همان ترفند پنل دسکتاپ).
final ApplicantFilterDef _ageFilter = ApplicantFilterDef(
  field: 'age',
  label: 'سن (سال)',
  kind: 'number',
  section: 'مشخصات فردی',
);

// ============================================================
// 🚀 باز کردن صفحه (اسلاید از پایین، تمام‌صفحه، روی ناوبر ریشه)
// ============================================================

/// مقادیر در [current] اعمال می‌شود ولی reload با فراخوان می‌ماند.
/// نتیجهٔ true یعنی کاربر «اعمال» زده؛ در غیر این صورت false/null.
Future<bool?> showApplicantsFilterPage(
  BuildContext context, {
  required ApplicantsSchema schema,
  required ApplicantsFilterValues current,
  required Future<int?> Function(ApplicantsFilterValues draft) countFn,
}) {
  final draft = ApplicantsFilterValues(current.raw);
  return Navigator.of(context, rootNavigator: true).push<bool>(
    PageRouteBuilder(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, _, _) => _ApplicantsFilterPage(
        schema: schema,
        draft: draft,
        countFn: countFn,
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
          child: Directionality(textDirection: TextDirection.rtl, child: child),
        );
      },
    ),
  ).then((applied) {
    if (applied == true) {
      current.raw
        ..clear()
        ..addAll(draft.raw);
    }
    return applied;
  });
}

// ============================================================
// 📄 صفحهٔ فیلتر
// ============================================================

class _ApplicantsFilterPage extends StatefulWidget {
  const _ApplicantsFilterPage({
    required this.schema,
    required this.draft,
    required this.countFn,
  });

  final ApplicantsSchema schema;
  final ApplicantsFilterValues draft;
  final Future<int?> Function(ApplicantsFilterValues draft) countFn;

  @override
  State<_ApplicantsFilterPage> createState() => _ApplicantsFilterPageState();
}

class _ApplicantsFilterPageState extends State<_ApplicantsFilterPage> {
  /// بخشی که باز شده (null = صفحهٔ دسته‌ها).
  String? _openSection;

  int? _count;
  bool _isCounting = false;
  int _countToken = 0;
  Timer? _countDebounce;

  /// کنترلرهای متن — نگه‌داشته می‌شوند تا با عوض‌شدن صفحه مقدار گم نشود.
  final Map<String, TextEditingController> _textCtrls = {};

  List<ApplicantFilterDef> get _defs {
    final all = [
      _ageFilter,
      ...widget.schema.filters.where((f) => f.field != 'age'),
    ];
    return all;
  }

  /// فقط بخش‌هایی که حداقل یک فیلتر دارند.
  List<String> get _sections {
    final out = <String>[];
    for (final s in widget.schema.sections) {
      if (_defs.any((f) => f.section == s)) out.add(s);
    }
    // فیلدهایی که بخششان در اسکیما نیست → «سایر» (حداقل گم نشوند).
    final leftovers = _defs.where(
      (f) => !widget.schema.sections.contains(f.section),
    );
    if (leftovers.isNotEmpty && !out.contains('سایر')) out.add('سایر');
    return out;
  }

  List<ApplicantFilterDef> _forSection(String section) {
    final inSection = _defs.where((f) => f.section == section).toList();
    if (section != 'سایر') return inSection;
    // «سایر» شامل فیلدهای بی‌بخش هم می‌شود.
    return [
      ...inSection,
      ..._defs.where((f) => !widget.schema.sections.contains(f.section)),
    ];
  }

  bool get _hasSelection => widget.draft.raw.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_hasSelection) _refreshCount();
  }

  @override
  void dispose() {
    _countDebounce?.cancel();
    for (final c in _textCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  // ------------------------------------------------------------
  // شمارش زنده (دب + توکنِ کنسلسازی) — مثل شیت پرونده‌ها
  // ------------------------------------------------------------

  void _scheduleCount() {
    _countDebounce?.cancel();
    _countDebounce = Timer(const Duration(milliseconds: 400), _refreshCount);
  }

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
    final token = ++_countToken;
    setState(() => _isCounting = true);
    final newCount = await widget.countFn(widget.draft);
    if (!mounted || token != _countToken) return;
    setState(() {
      _isCounting = false;
      _count = newCount;
    });
  }

  void _onValueChanged() {
    setState(() {});
    _scheduleCount();
  }

  void _clearAll() {
    _countDebounce?.cancel();
    _countToken++;
    widget.draft.clear();
    for (final c in _textCtrls.values) {
      c.clear();
    }
    setState(() {
      _count = null;
      _isCounting = false;
    });
  }

  void _apply() => Navigator.of(context).pop(true);

  // ------------------------------------------------------------
  // خلاصهٔ انتخاب‌های یک بخش (زیر عنوان دسته)
  // ------------------------------------------------------------

  String _sectionSummary(String section) {
    final parts = <String>[];
    for (final f in _forSection(section)) {
      if (f.isRange) {
        final r = widget.draft.range(f.field);
        final min = r['min']!, max = r['max']!;
        if (min.isNotEmpty || max.isNotEmpty) {
          final seg = [
            if (min.isNotEmpty) 'از ${_fa(min)}',
            if (max.isNotEmpty) 'تا ${_fa(max)}',
          ].join(' ');
          parts.add('${f.label} $seg');
        }
      } else if (f.isMulti) {
        final sel = widget.draft.multi(f.field);
        if (sel.isNotEmpty) {
          final labels = sel.map((v) {
            for (final o in f.options) {
              if (o.value == v) return o.label;
            }
            return v;
          }).join('، ');
          parts.add('${f.label}: $labels');
        }
      } else {
        final v = widget.draft.single(f.field);
        if (v.isNotEmpty) parts.add('${f.label}: $v');
      }
    }
    return parts.join(' • ');
  }

  // ------------------------------------------------------------
  // Build
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBackground,
      body: PopScope(
        canPop: _openSection == null,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && _openSection != null) {
            setState(() => _openSection = null);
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
                    position: Tween(
                      begin: const Offset(-1, 0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                  child: _openSection == null
                      ? _buildCategoriesPage()
                      : _buildSectionPage(_openSection!),
                ),
              ),
              _buildBottomBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider() => Container(
    height: 1,
    margin: const EdgeInsetsDirectional.only(start: 16, end: 16),
    color: _kLine,
  );

  Widget _header({
    required String title,
    required Widget? leading,
    required Widget? trailing,
  }) {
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
                  fontFamily: _kFont,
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

  // ------------------------------------------------
  // 🗂 صفحهٔ دسته‌ها (بخش‌های اسکیما)
  // ------------------------------------------------

  Widget _buildCategoriesPage() {
    final sections = _sections;
    return Column(
      key: const ValueKey('categories'),
      children: [
        _header(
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
              for (final (i, section) in sections.indexed) ...[
                _CategoryTile(
                  label: section,
                  selectedSummary: _sectionSummary(section),
                  onTap: () => setState(() => _openSection = section),
                ),
                if (i != sections.length - 1) _divider(),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------
  // 📋 صفحهٔ فیلدهای یک بخش
  // ------------------------------------------------

  Widget _buildSectionPage(String section) {
    final defs = _forSection(section);
    return Column(
      key: ValueKey('section-$section'),
      children: [
        _header(
          title: section,
          leading: IconButton(
            onPressed: () => setState(() => _openSection = null),
            icon: const Icon(
              IconsaxPlusLinear.arrow_right_2,
              size: 24,
              color: _kTitle,
            ),
          ),
          trailing: _sectionSummary(section).isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    for (final f in defs) {
                      widget.draft.raw.remove(f.field);
                    }
                    for (final f in defs) {
                      _textCtrls['${f.field}_min']?.clear();
                      _textCtrls['${f.field}_max']?.clear();
                      _textCtrls[f.field]?.clear();
                    }
                    _onValueChanged();
                  },
                  child: const Text(
                    'پاک کردن',
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _kDanger,
                    ),
                  ),
                )
              : const SizedBox(width: 44),
        ),
        _divider(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              for (final def in defs) _fieldBlock(def),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fieldBlock(ApplicantFilterDef def) {
    if (def.isRange) return _rangeBlock(def);
    if (def.isMulti) return _multiBlock(def);
    return _textBlock(def);
  }

  // چندانتخابی — چک‌باکس مثل شیت پرونده‌ها
  Widget _multiBlock(ApplicantFilterDef def) {
    final selected = widget.draft.multi(def.field);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Text(
            def.label,
            style: const TextStyle(
              fontFamily: _kFont,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _kTitle,
            ),
          ),
        ),
        for (final (i, o) in def.options.indexed) ...[
          _OptionTile(
            label: o.label,
            checked: selected.contains(o.value),
            onTap: () {
              widget.draft.toggleMulti(def.field, o.value);
              _onValueChanged();
            },
          ),
          if (i != def.options.length - 1) _divider(),
        ],
      ],
    );
  }

  Widget _rangeBlock(ApplicantFilterDef def) {
    final range = widget.schema.rangeFor(def.field);
    final current = widget.draft.range(def.field);
    final minCtrl = _ctrl(def.field, current['min']!);
    final maxCtrl = _ctrl('${def.field}_max', current['max']!);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            def.label,
            style: const TextStyle(
              fontFamily: _kFont,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _kTitle,
            ),
          ),
          if (range != null) ...[
            const SizedBox(height: 2),
            Text(
              'بازهٔ مجاز: ${_fa('${range.min}')} تا ${_fa('${range.max}')}',
              style: const TextStyle(
                fontFamily: _kFont,
                fontSize: 11,
                color: _kSubtle,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  'حداقل',
                  minCtrl,
                  () => widget.draft.setRange(
                    def.field,
                    minCtrl.text.trim(),
                    maxCtrl.text.trim(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _numberField(
                  'حداکثر',
                  maxCtrl,
                  () => widget.draft.setRange(
                    def.field,
                    minCtrl.text.trim(),
                    maxCtrl.text.trim(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _textBlock(ApplicantFilterDef def) {
    final ctrl = _ctrl(def.field, widget.draft.single(def.field));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            def.label,
            style: const TextStyle(
              fontFamily: _kFont,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _kTitle,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: ctrl,
            style: const TextStyle(fontFamily: _kFont, fontSize: 14),
            decoration: _mobileInput(hint: '—'),
            onChanged: (v) {
              widget.draft.setSingle(def.field, v.trim());
              _scheduleCount();
            },
          ),
        ],
      ),
    );
  }

  Widget _numberField(String hint, TextEditingController ctrl, VoidCallback commit) {
    return TextField(
      controller: ctrl,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(fontFamily: _kFont, fontSize: 14),
      decoration: _mobileInput(hint: hint),
      onChanged: (_) {
        commit();
        _scheduleCount();
      },
    );
  }

  TextEditingController _ctrl(String key, String initial) {
    return _textCtrls.putIfAbsent(
      key,
      () => TextEditingController(text: initial),
    );
  }

  InputDecoration _mobileInput({String? hint}) {
    OutlineInputBorder b([Color c = _kLine, double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w),
    );
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFF8F9FB),
      hintText: hint,
      hintStyle: const TextStyle(
        fontFamily: _kFont,
        fontSize: 13,
        color: _kSubtle,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: b(),
      focusedBorder: b(Theme.of(context).colorScheme.primary, 1.4),
      border: b(),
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
      primaryLabel = 'مشاهده ${_fa('$_count')} متقاضی';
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
                foreground: _kDanger,
                borderColor: _kDanger,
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

/// ردیف دسته — عنوان مشکی + خلاصهٔ انتخاب‌شده (خاکستری، ریز) زیر آن
class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.label,
    required this.selectedSummary,
    required this.onTap,
  });

  final String label;
  final String selectedSummary;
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
                      fontFamily: _kFont,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _kTitle,
                    ),
                  ),
                  if (selectedSummary.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      selectedSummary,
                      style: const TextStyle(
                        fontFamily: _kFont,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: _kSubtle,
                        height: 1.6,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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

/// ردیف گزینه — چک‌باکس سمت راست، چندانتخابی (کپی طرح شیت پرونده‌ها)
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
                return Colors.white;
              }),
              side: const BorderSide(color: Color(0xFF6B6B6B), width: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: _kFont,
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
                    fontFamily: _kFont,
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
