// lib/app/pages/customer/applicants_browse_shared.dart
//
// اجزای مشترک مرورگر متقاضیان بین طرح دسکتاپ و موبایل:
//  - سرستون یک متقاضی (آیکن جنسیت + کد + محل + سن)
//  - چیپ‌های «برچسب: مقدار» (بدون هیچ اطلاعات هویتی)
//  - کارت یک متقاضی (طرح موبایل) و ردیف جدول (طرح دسکتاپ)
//  - دیالوگ «همهٔ مشخصات»
//  - چیپ‌های فیلترهای فعال با حذف تکی
//  - باز کردن دیالوگ فیلتر (دسکتاپ: دیالوگ — موبایل: شیت خودکار)
//  - نوار ابزار مشترک (فیلتر + جستجو + پاک کردن)، نوار تازه‌سازی و
//    یادداشت سطح اشتراک
//  - کمک‌تابع‌های برچسب فیلتر و ارقام فارسی

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/applicants_browse_controller.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/applicants_browse_metrics.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/applicants_browse_models.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/applicants_filter_mobile.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/applicants_filter_panel.dart';

const String _kFont = 'Vazirmatn';
const _faDigits = '۰۱۲۳۴۵۶۷۸۹';

String fa(String input) {
  final buf = StringBuffer();
  for (final ch in input.runes) {
    final code = ch - 0x30;
    buf.write(
      (code >= 0 && code <= 9) ? _faDigits[code] : String.fromCharCode(ch),
    );
  }
  return buf.toString();
}

/// نگاشت نام فیلتر → برچسب فارسی (برای چیپ‌های «فیلترهای فعال»).
/// فیلتر مجازی «سن» در پنل اضافه می‌شود؛ اینجا هم دستی افزوده است.
Map<String, String> filterLabels(ApplicantsSchema? schema) {
  final map = <String, String>{'age': 'سن (سال)'};
  if (schema == null) return map;
  for (final f in schema.filters) {
    map[f.field] = f.label;
  }
  return map;
}

/// نمایش برچسب یک مقدار فیلتر (تک‌مقداری یا چندتایی) به‌جای خامِ camelCase.
String _filterValueLabel(ApplicantsSchema? schema, String field, dynamic v) {
  String one(String value) {
    if (schema != null) {
      for (final f in schema.filters) {
        if (f.field != field) continue;
        for (final o in f.options) {
          if (o.value == value) return o.label;
        }
      }
    }
    return value;
  }

  if (v is List) return v.cast<String>().map(one).join('، ');
  if (v is Map) {
    final min = '${v['min'] ?? ''}';
    final max = '${v['max'] ?? ''}';
    if (min.isNotEmpty && max.isNotEmpty) return '${fa(min)} تا ${fa(max)}';
    if (min.isNotEmpty) return 'از ${fa(min)}';
    return 'تا ${fa(max)}';
  }
  return one('$v');
}

// ============================================================
// چیپ‌های فیلترهای فعال (قابل حذف تک‌تک)
// ============================================================

class ActiveFilterChips extends StatelessWidget {
  const ActiveFilterChips({
    super.key,
    required this.schema,
    required this.values,
    required this.onRemoved,
  });

  final ApplicantsSchema? schema;
  final ApplicantsFilterValues values;
  final VoidCallback onRemoved;

  @override
  Widget build(BuildContext context) {
    final labels = filterLabels(schema);
    final entries = values.raw.entries
        .where((e) => _hasValue(e.value))
        .toList();
    if (entries.isEmpty) return const SizedBox();
    final tones = _filterChipTones(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < entries.length; i++)
          InputChip(
            label: Text(
              '${labels[entries[i].key] ?? entries[i].key}: '
              '${_filterValueLabel(schema, entries[i].key, entries[i].value)}',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: tones[i % tones.length].$2,
              ),
              textDirection: TextDirection.rtl,
            ),
            labelStyle: TextStyle(
              fontFamily: _kFont,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: tones[i % tones.length].$2,
            ),
            backgroundColor: tones[i % tones.length].$1,
            side: BorderSide(
              color: tones[i % tones.length].$2.withValues(alpha: 0.28),
            ),
            deleteIcon: Icon(
              Icons.close,
              size: 16,
              color: tones[i % tones.length].$2,
            ),
            deleteIconColor: tones[i % tones.length].$2,
            onDeleted: () {
              values.raw.remove(entries[i].key);
              onRemoved();
            },
          ),
      ],
    );
  }

  static bool _hasValue(dynamic v) {
    if (v is String) return v.isNotEmpty;
    if (v is List) return v.isNotEmpty;
    if (v is Map) {
      return '${v['min'] ?? ''}'.isNotEmpty || '${v['max'] ?? ''}'.isNotEmpty;
    }
    return false;
  }

  static List<(Color, Color)> _filterChipTones(BuildContext context) => [
        (context.infoContainer, context.info),
        (context.warningContainer, context.warning),
        (context.successContainer, context.success),
        (context.accentContainer, context.primary),
        (context.waitingContainer, context.waiting),
        (context.featContainer, context.feat),
        (context.errorContainer, context.error),
      ];
}

/// پالت رنگ لیبل‌ها بر اساس متن برچسب (تحصیلات/شغل/رشته و …).
(Color bg, Color fg) applicantLabelTone(
  BuildContext context,
  String label, [
  int index = 0,
]) {
  final l = label.trim();
  // «رشته تحصیلی» قبل از «تحصیل» تا رنگ جدا بگیرد.
  if (l.contains('رشته') || l.contains('تخصص')) {
    return (context.successContainer, context.success);
  }
  if (l.contains('تحصیل') || l.contains('آموزش')) {
    return (context.infoContainer, context.info);
  }
  if (l.contains('شغل') || l.contains('کار') || l.contains('درآمد')) {
    return (context.warningContainer, context.warning);
  }
  if (l == 'سن' || l.startsWith('سن ')) {
    return (context.accentContainer, context.primary);
  }
  if (l.contains('محل') || l.contains('شهر') || l.contains('استان')) {
    return (context.waitingContainer, context.waiting);
  }
  final tones = <(Color, Color)>[
    (context.infoContainer, context.info),
    (context.warningContainer, context.warning),
    (context.successContainer, context.success),
    (context.accentContainer, context.primary),
    (context.waitingContainer, context.waiting),
    (context.featContainer, context.feat),
    (context.errorContainer, context.error),
  ];
  return tones[index % tones.length];
}

/// چیپ لیبل رنگی + مقدار — الگوی مشترک مشخصات و سن/محل.
class ApplicantColoredLabel extends StatelessWidget {
  const ApplicantColoredLabel({
    super.key,
    required this.label,
    required this.value,
    this.tone,
    this.fontSize = 13,
  });

  final String label;
  final String value;
  final (Color, Color)? tone;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = tone ?? applicantLabelTone(context, label);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 5, 5),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: fg.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: fontSize - 0.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: context.onSurface,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// سرستون یک متقاضی — جنسیت + کد + محل + سن (هیچ نامی نیست)
// ============================================================

class ApplicantHeaderLine extends StatelessWidget {
  const ApplicantHeaderLine({super.key, required this.row, this.size = 34});

  final ApplicantRow row;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ageTone = applicantLabelTone(context, 'سن');
    final whereTone = applicantLabelTone(context, 'محل');
    return Row(
      children: [
        ApplicantAvatar(row: row, size: size),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.code != null ? 'کد ${fa(row.code!)}' : 'متقاضی',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: context.onSurface,
                ),
              ),
              if (row.where.isNotEmpty) ...[
                const SizedBox(height: 6),
                ApplicantColoredLabel(
                  label: 'محل',
                  value: row.where,
                  tone: whereTone,
                  fontSize: 12.5,
                ),
              ],
            ],
          ),
        ),
        if (row.age != null) ...[
          const SizedBox(width: 8),
          ApplicantColoredLabel(
            label: 'سن',
            value: '${fa(row.age.toString())} ساله',
            tone: ageTone,
            fontSize: 13,
          ),
        ],
      ],
    );
  }
}

/// پنل میانی کارت — عین مدیریت متقاضیان:
/// اولویت‌های برچسب‌دار + درصد اهمیت + حلقهٔ سخت‌گیری.
class ApplicantMetricsBlock extends StatelessWidget {
  const ApplicantMetricsBlock({
    super.key,
    required this.row,
    this.ringSize = 54,
  });

  final ApplicantRow row;
  final double ringSize;

  @override
  Widget build(BuildContext context) {
    final cats = applicantPriorityCategoriesOf(row);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.primary.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'اولویت‌های مهم',
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                if (cats.isEmpty)
                  Text(
                    'اولویتی ثبت نشده',
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: context.outline,
                    ),
                  )
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final c in cats.take(5))
                        _PriorityChip(
                          category: c,
                          percent: row.strictnessSections[c.key],
                        ),
                    ],
                  ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 64,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            color: context.divider,
          ),
          Column(
            children: [
              Text(
                'سخت‌گیری',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: context.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              row.strictness != null
                  ? ApplicantStrictnessRing(
                      value: row.strictness!.toDouble(),
                      size: ringSize,
                    )
                  : Text(
                      '—',
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: context.outline,
                      ),
                    ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PriorityChip extends StatelessWidget {
  const _PriorityChip({required this.category, this.percent});

  final ApplicantPriorityCategory category;
  final double? percent;

  @override
  Widget build(BuildContext context) {
    final pct = percent?.round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: category.bg(context),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, size: 14, color: category.fg(context)),
          const SizedBox(width: 5),
          Text(
            category.label,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: category.fg(context),
            ),
          ),
          if (pct != null) ...[
            const SizedBox(width: 4),
            Text(
              '${fa('$pct')}٪',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: category.fg(context),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// ردیف‌های قابل‌نمایش در مرور — بدون وضعیت تأهل و تعداد فرزندان.
List<MapEntry<String, String>> applicantBrowseVisibleRows(ApplicantRow row) {
  bool hidden(String label) {
    final l = label.trim();
    return l.contains('تاهل') ||
        l.contains('تأهل') ||
        l.contains('فرزند');
  }

  return [
    for (final e in row.rows)
      if (!hidden(e.key)) e,
  ];
}

// ============================================================
// چیپ‌های «برچسب: مقدار» — تا [maxRows] ردیف
// ============================================================

class ApplicantSpecChips extends StatelessWidget {
  const ApplicantSpecChips({
    super.key,
    required this.row,
    this.maxRows = 8,
    this.fontSize = 13,
    this.align = WrapAlignment.start,
  });

  final ApplicantRow row;
  final int maxRows;
  final double fontSize;
  final WrapAlignment align;

  @override
  Widget build(BuildContext context) {
    final facts = applicantBrowseVisibleRows(row);
    if (facts.isEmpty) {
      return Text(
        'اطلاعاتی برای نمایش موجود نیست.',
        style: TextStyle(
          fontFamily: _kFont,
          fontSize: 13,
          color: context.onSurfaceVariant,
        ),
      );
    }
    final visible = facts.length > maxRows ? facts.sublist(0, maxRows) : facts;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: align,
      children: [
        for (var i = 0; i < visible.length; i++)
          ApplicantColoredLabel(
            label: visible[i].key,
            value: visible[i].value,
            tone: applicantLabelTone(context, visible[i].key, i),
            fontSize: fontSize,
          ),
      ],
    );
  }
}

// دیالوگ «همهٔ مشخصات» حذف شد: متقاضی حق دیدن جزئیات کاملِ طرف مقابل را
// ندارد؛ فقط همان سه فیلد (تحصیلات/شغل/رشتهٔ تحصیلی) در ستون «مشخصات فردی»
// جدول (دسکتاپ) و کارت (موبایل) نمایش داده می‌شود.

// ============================================================
// کارت موبایل — فشرده مثل مدیریت متقاضی؛ جزئیات در شیت پایین.
// هویت (نام/تلفن) عمداً نیست؛ تاهل/فرزند هم نشان داده نمی‌شود.
// ============================================================

class ApplicantCard extends StatelessWidget {
  const ApplicantCard({super.key, required this.row, this.width});

  final ApplicantRow row;
  final double? width;

  Future<void> _openDetails(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final accent = row.isMale ? sheetContext.primary : sheetContext.error;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              16 + MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: sheetContext.outlineVariant,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      ApplicantAvatar(row: row, size: 56),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              row.age != null
                                  ? '${fa('${row.age}')} ساله'
                                  : 'سن نامشخص',
                              style: TextStyle(
                                fontFamily: _kFont,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: sheetContext.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (row.code != null) 'کد ${fa(row.code!)}',
                                if (row.where.isNotEmpty) row.where,
                              ].join(' · '),
                              style: TextStyle(
                                fontFamily: _kFont,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: sheetContext.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          row.isMale ? 'آقا' : 'خانم',
                          style: TextStyle(
                            fontFamily: _kFont,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ApplicantMetricsBlock(row: row),
                  const SizedBox(height: 12),
                  Text(
                    'مشخصات',
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: sheetContext.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _ApplicantFactsGrid(row: row),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = row.isMale ? context.primary : context.error;
    final genderLabel = row.isMale ? 'آقا' : 'خانم';
    final cats = applicantPriorityCategoriesOf(row).take(4).toList();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openDetails(context),
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: width,
          decoration: BoxDecoration(
            color: context.cardBackground,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: context.outlineVariant.withValues(alpha: 0.85),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [accent, accent.withValues(alpha: 0.35)],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        ApplicantAvatar(row: row, size: 48),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                row.age != null
                                    ? '${fa('${row.age}')} ساله'
                                    : 'سن نامشخص',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: _kFont,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: context.onSurface,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                [
                                  if (row.code != null) 'کد ${fa(row.code!)}',
                                  if (row.where.isNotEmpty) row.where,
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: _kFont,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: context.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            genderLabel,
                            style: TextStyle(
                              fontFamily: _kFont,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ApplicantPriorityTiles(
                            categories: cats,
                            tileSize: 30,
                            onEmptyLabel: 'اولویتی ثبت نشده',
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (row.strictness != null)
                          ApplicantStrictnessRing(
                            value: row.strictness!.toDouble(),
                            size: 46,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 42,
                      child: OutlinedButton(
                        onPressed: () => _openDetails(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.primary,
                          side: BorderSide(color: context.outlineVariant),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'مشاهده جزئیات',
                          style: TextStyle(
                            fontFamily: _kFont,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: context.primary,
                          ),
                        ),
                      ),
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

/// شبکهٔ مشخصات مفید (برچسب + مقدار) — نه آیکن خالی؛ بدون تاهل/فرزند.
class _ApplicantFactsGrid extends StatelessWidget {
  const _ApplicantFactsGrid({required this.row});

  final ApplicantRow row;

  @override
  Widget build(BuildContext context) {
    final facts = applicantBrowseVisibleRows(row);
    if (facts.isEmpty) {
      return Text(
        'مشخصات بیشتری برای این سطح اشتراک موجود نیست.',
        style: TextStyle(
          fontFamily: _kFont,
          fontSize: 12.5,
          color: context.onSurfaceVariant,
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < facts.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _FactCell(entry: facts[i])),
              const SizedBox(width: 8),
              Expanded(
                child: i + 1 < facts.length
                    ? _FactCell(entry: facts[i + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _FactCell extends StatelessWidget {
  const _FactCell({required this.entry});

  final MapEntry<String, String> entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: context.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            entry.key,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: context.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            entry.value.isEmpty ? '—' : entry.value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: context.onSurface,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// دیالوگ فیلتر — کپی پیش‌نویس؛ فقط با «اعمال فیلترها» اعمال می‌شود
// ============================================================

Future<void> openApplicantsFilterDialog(
  BuildContext context, {
  required ApplicantsSchema schema,
  required ApplicantsFilterValues current,
}) async {
  final draft = ApplicantsFilterValues(current.raw);
  await showAdminDialog(
    context,
    title: 'فیلتر روی مشخصات فردی',
    subtitle:
        'فیلترها فقط برای ${schema.rangeLabel} است — فیلدهای هم‌جنس نمایش داده نمی‌شود',
    icon: Icons.tune,
    width: 780,
    height: 640,
    body: SingleChildScrollView(
      child: ApplicantsFilterPanel(schema: schema, values: draft),
    ),
    actions: [
      TextButton(
        onPressed: () {
          draft.raw.clear();
          current.raw
            ..clear()
            ..addAll(draft.raw);
          Navigator.of(context, rootNavigator: true).pop();
        },
        style: TextButton.styleFrom(
          foregroundColor: context.error,
          textStyle: TextStyle(fontFamily: _kFont, fontSize: 13),
        ),
        child: const Text('پاک کردن همه'),
      ),
      ElevatedButton(
        onPressed: () {
          current.raw
            ..clear()
            ..addAll(draft.raw);
          Navigator.of(context, rootNavigator: true).pop();
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: context.primary,
          foregroundColor: Colors.white,
          textStyle: TextStyle(
            fontFamily: _kFont,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        child: const Text('اعمال فیلترها'),
      ),
    ],
  );
}

// ============================================================
// نوار ابزار مشترک: دکمهٔ فیلتر + جستجوی متنی + پاک کردن
// ============================================================

class ApplicantsToolbar extends StatefulWidget {
  const ApplicantsToolbar({
    super.key,
    required this.controller,
    this.compact = false,
  });

  final ApplicantsBrowseController controller;

  /// طرح موبایل: دکمهٔ فیلتر تمام‌عرض، جستجو زیر آن.
  final bool compact;

  @override
  State<ApplicantsToolbar> createState() => _ApplicantsToolbarState();
}

class _ApplicantsToolbarState extends State<ApplicantsToolbar> {
  late final TextEditingController _search;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: widget.controller.keyword);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      widget.controller.setSearch(value);
    });
  }

  Future<void> _openFilters() async {
    final c = widget.controller;
    if (c.schema == null) return;
    if (widget.compact) {
      // موبایل: صفحهٔ تمام‌صفحهٔ اسلایدی مثل «لیست پرونده‌ها» — نه دیالوگ
      final applied = await showApplicantsFilterPage(
        context,
        schema: c.schema!,
        current: c.values,
        countFn: (draft) => c.countWith(draft),
      );
      if (!mounted || applied != true) return;
      c.applyFilters();
      return;
    }
    await openApplicantsFilterDialog(
      context,
      schema: c.schema!,
      current: c.values,
    );
    if (!mounted) return;
    c.applyFilters();
  }

  void _reset() {
    _debounce?.cancel();
    _search.clear();
    widget.controller.clearAll();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final hasAnything = c.activeFilterCount > 0 || c.keyword.isNotEmpty;
    final filterBtn = _filterButton(c);
    final search = _searchField(c);
    final resetBtn = hasAnything ? _resetButton(_reset) : null;

    if (widget.compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          search,
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: filterBtn),
              if (resetBtn != null) ...[const SizedBox(width: 8), resetBtn],
            ],
          ),
        ],
      );
    }
    // دسکتاپ: عین نوار ابزار کارت‌محور «مدیریت متقاضی»
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        filterBtn,
        const SizedBox(width: 10),
        Expanded(child: search),
        const SizedBox(width: 10),
        if (resetBtn != null) resetBtn else const SizedBox(width: 110),
      ],
    );
  }

  Widget _filterButton(ApplicantsBrowseController c) {
    final count = c.activeFilterCount;
    final active = !widget.compact && count > 0;
    if (widget.compact) {
      // موبایل: همان دکمهٔ ارتفاقی قبلی
      return ElevatedButton.icon(
        onPressed: c.schema == null ? null : _openFilters,
        icon: Icon(Icons.tune, size: 18, color: count > 0 ? Colors.white : null),
        label: Text(
          count > 0 ? 'فیلترها (${fa(count.toString())})' : 'فیلترها',
          style: const TextStyle(
            fontFamily: _kFont,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: count > 0 ? context.primary : context.cardBackground,
          foregroundColor: count > 0 ? Colors.white : context.onSurface,
          side: BorderSide(color: count > 0 ? context.primary : context.divider),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      );
    }
    // دسکتاپ: عین دکمهٔ فیلتر کارت‌محور مدیریت متقاضی
    return GestureDetector(
      onTap: c.schema == null ? null : _openFilters,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: active ? context.primaryContainer : context.cardBackground,
          border: Border.all(
            color: active ? context.primary : context.outlineVariant,
            width: active ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.tune,
              size: 17,
              color: active ? context.primary : context.onSurfaceVariant,
            ),
            const SizedBox(width: 7),
            Text(
              count > 0 ? 'فیلترها (${fa(count.toString())})' : 'فیلترها',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: active ? context.primary : context.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchField(ApplicantsBrowseController c) {
    final fontSize = widget.compact ? 13.0 : 14.0;
    return TextField(
      controller: _search,
      onChanged: _onSearchChanged,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.right,
      style: TextStyle(
        fontFamily: _kFont,
        fontSize: fontSize,
        color: context.onSurface,
      ),
      decoration: InputDecoration(
        hintText: 'جستجوی کد، شهر، استان، شغل، رشتهٔ تحصیلی، علایق…',
        hintStyle: TextStyle(
          fontFamily: _kFont,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: context.onSurfaceVariant,
        ),
        prefixIcon: Icon(
          Icons.search,
          size: 20,
          color: context.onSurfaceVariant,
        ),
        filled: true,
        fillColor: context.cardBackground.withValues(alpha: 0.95),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.primary, width: 1.5),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Widget _resetButton(VoidCallback onTap) {
    if (!widget.compact) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: context.error.withValues(alpha: 0.08),
            border: Border.all(color: context.error, width: 1.5),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.refresh, size: 17, color: context.error),
              const SizedBox(width: 7),
              Text(
                'بازنشانی',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: context.error,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(Icons.refresh, size: 16, color: context.error),
      label: Text(
        'پاک کردن',
        style: TextStyle(
          fontFamily: _kFont,
          fontSize: 13,
          color: context.error,
          fontWeight: FontWeight.w600,
        ),
      ),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: context.divider),
        ),
      ),
    );
  }
}

// ============================================================
// نوار «در حال تازه‌سازی» — وقتی دادهٔ قبلی روی صفحه است و صفحهٔ تازه‌ای
// بارگذاری می‌شود (فیلتر/صفحه‌بندی) تا حالتِ «کند شده» مبهم نباشد.
// ============================================================

Widget applicantsRefreshBar(
  BuildContext context,
  ApplicantsBrowseController c,
) {
  if (!c.loading || c.items.isEmpty) return const SizedBox();
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        minHeight: 3,
        backgroundColor: context.divider,
        color: context.primary,
      ),
    ),
  );
}

// ============================================================
// یادداشت سطح اشتراک (essential / summary) — در full چیزی نمایش داده
// نمی‌شود؛ بک‌اند ستون‌ها را خودش کم کرده است.
// ============================================================

Widget applicantsLevelNote(BuildContext context, String level) {
  final (String text, Color bg, Color fg) = switch (level) {
    'essential' => (
      'بر اساس سطح اشتراک مرکز، فقط «اطلاعات مهم» هر متقاضی نمایش داده می‌شود.',
      context.waitingContainer,
      context.waiting,
    ),
    'summary' => (
      'بر اساس سطح اشتراک مرکز، خلاصه‌ای از مشخصات نمایش داده می‌شود.',
      context.errorContainer,
      context.error,
    ),
    _ => ('', Colors.transparent, Colors.transparent),
  };
  if (text.isEmpty) return const SizedBox();
  return Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: bg.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: fg.withValues(alpha: 0.35)),
    ),
    child: Row(
      children: [
        Icon(Icons.info_outline, size: 16, color: fg),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ),
      ],
    ),
  );
}
