// lib/app/pages/story_admin/story_admin_dialogs.dart
//
// دیالوگ‌های فهرست ادمین استوری: جزئیات فقط‌خواندنی، تحلیل یک استوری و فهرست
// بینندگان. هر سه روی `showAdminDialog` و کیت‌های موجود (Admin UI Kit +
// DialogKit) سوار شده‌اند — هیچ ویجت پایهٔ تازه‌ای این‌جا ساخته نمی‌شود.
//
// قرارداد واژگان: برچسب وضعیت، نوع مخاطب، نوع اسلاید، گذار، قلمرو و نوع
// بیننده همه از سرور خوانده می‌شوند (`meta/` و خودِ ردیف‌ها)؛ فلاتر هیچ کد
// انگلیسی را به فارسی ترجمه نمی‌کند.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/comments/models/comment/comment_models.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/comments/widgets/comment_section.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

// ---------------------------------------------------------------------------
//  جزئیات
// ---------------------------------------------------------------------------

/// جزئیات + آمار خلاصه + اکشن‌های پایین (بدون منوی سه‌نقطه).
/// بدنه روی کارت‌های Admin UI Kit / DialogKit سوار است (KPI + KitSectionCard).
Future<void> showStoryDetailsDialog(
  BuildContext context, {
  required StoryApiService api,
  required StoryScope scope,
  required StoryMeta meta,
  required int storyId,
  String title = '',
  required VoidCallback onAddSlide,
  VoidCallback? onPublish,
  VoidCallback? onRepublish,
  VoidCallback? onDelete,
  bool canEdit = false,
  bool canPublish = false,
  bool canRepublish = false,
  bool canDelete = false,
}) {
  final heading = title.trim().isEmpty ? 'جزئیات استوری' : title.trim();
  return showAdminDialog<void>(
    context,
    title: heading,
    subtitle: 'آمار، مخاطب و اسلایدها',
    icon: Icons.article_outlined,
    width: 880,
    height: 720,
    body: _StoryDetailsBody(
      api: api,
      scope: scope,
      meta: meta,
      storyId: storyId,
    ),
    actions: [
      if (canEdit)
        KitSecondaryButton(
          label: 'افزودن اسلاید',
          icon: Icons.add_circle_outline_rounded,
          onPressed: () {
            Navigator.of(context, rootNavigator: true).pop();
            onAddSlide();
          },
        ),
      if (canPublish && onPublish != null)
        KitSecondaryButton(
          label: 'انتشار',
          icon: Icons.cloud_upload_outlined,
          onPressed: () {
            Navigator.of(context, rootNavigator: true).pop();
            onPublish();
          },
        ),
      if (canRepublish && onRepublish != null)
        KitSecondaryButton(
          label: 'بازنشر',
          icon: Icons.replay_rounded,
          onPressed: () {
            Navigator.of(context, rootNavigator: true).pop();
            onRepublish();
          },
        ),
      if (canDelete && onDelete != null)
        KitSecondaryButton(
          label: 'حذف',
          icon: Icons.delete_outline_rounded,
          onPressed: () {
            Navigator.of(context, rootNavigator: true).pop();
            onDelete();
          },
        ),
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class _StoryDetailsBody extends StatefulWidget {
  const _StoryDetailsBody({
    required this.api,
    required this.scope,
    required this.meta,
    required this.storyId,
  });

  final StoryApiService api;
  final StoryScope scope;
  final StoryMeta meta;
  final int storyId;

  @override
  State<_StoryDetailsBody> createState() => _StoryDetailsBodyState();
}

class _StoryDetailsBodyState extends State<_StoryDetailsBody> {
  StoryAdminRow? _row;
  StoryAnalyticsDetail? _analytics;
  Map<int, String> _roles = const {};
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final row = await widget.api.storyDetail(widget.storyId, widget.scope);
      StoryAnalyticsDetail? analytics;
      try {
        analytics = await widget.api.storyAnalytics(
          widget.storyId,
          scope: widget.scope,
          days: 30,
        );
      } on Object {
        analytics = null;
      }
      final roles = await _roleNames(row);
      if (!mounted) return;
      setState(() {
        _row = row;
        _analytics = analytics;
        _roles = roles;
        _loading = false;
      });
    } on CommerceApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  Future<Map<int, String>> _roleNames(StoryAdminRow row) async {
    if (row.roleTargetIds.isEmpty) return const {};
    final response = await RoleService().getRoles(
      centerId: row.centerId,
      regionId: row.regionId,
    );
    if (response['success'] != true) return const {};
    return {
      for (final role in (response['results'] as List).cast<RoleModel>())
        role.id: role.name,
    };
  }

  @override
  Widget build(BuildContext context) {
    final row = _row;
    final a = _analytics;
    return CommerceFeedbackBody(
      loading: _loading,
      error: _error,
      onRetry: _load,
      child: row == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.all(6),
              children: [
                _topBar(row),
                const SizedBox(height: 14),
                AdminKpiRow(
                  cards: [
                    _kpi(
                      'بازدید',
                      a?.views ?? 0,
                      Icons.remove_red_eye_outlined,
                      KpiTone.teal,
                    ),
                    _kpi(
                      'پسندیدن',
                      a?.reactions ?? 0,
                      Icons.favorite_outline,
                      KpiTone.pink,
                    ),
                    _kpi(
                      'تکمیل',
                      a?.completions ?? 0,
                      Icons.task_alt_outlined,
                      KpiTone.green,
                    ),
                    _kpi(
                      'اسلاید',
                      row.slideCount,
                      Icons.slideshow_outlined,
                      KpiTone.blue,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _infoCards(row),
                const SizedBox(height: 16),
                KitSectionCard(
                  icon: Icons.slideshow_outlined,
                  title: 'اسلایدها (${CommerceFormat.qty(row.slideCount)})',
                  child: row.items.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: Text('هنوز اسلایدی ثبت نشده است.'),
                        )
                      : SizedBox(height: 240, child: _itemsTable(row)),
                ),
                const SizedBox(height: 16),
                CommentSection(
                  moduleName: CommentModules.story,
                  targetId: widget.storyId,
                  title: 'نظرات',
                  compact: true,
                ),
              ],
            ),
    );
  }

  /// دکمهٔ بینندگان بالای بدنه — دیالوگ فهرست بینندگان را باز می‌کند.
  Widget _topBar(StoryAdminRow row) {
    return Row(
      children: [
        AdminButton(
          label: 'بینندگان',
          icon: Icons.people_outline,
          kind: AdminButtonKind.ghost,
          onPressed: () => showStoryViewersDialog(
            context,
            api: widget.api,
            scope: widget.scope,
            storyId: widget.storyId,
            title: row.title,
          ),
        ),
        const Spacer(),
        CommerceStatusBadge(
          status: row.effectiveStatus,
          label: row.effectiveStatusLabel,
        ),
      ],
    );
  }

  /// دو کارت اطلاعات کنار هم (اصلی + زمان‌بندی/مخاطب).
  Widget _infoCards(StoryAdminRow row) {
    final main = KitSectionCard(
      icon: Icons.description_outlined,
      title: 'اطلاعات استوری',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitDetailRow(
            label: 'عنوان',
            value: KitValueText(row.title),
          ),
          KitDetailRow(
            label: 'منتشرکننده',
            value: KitValueText(
              row.authorName.trim().isEmpty ? '—' : row.authorName.trim(),
            ),
          ),
          KitDetailRow(
            label: 'وضعیت',
            value: CommerceStatusBadge(
              status: row.effectiveStatus,
              label: row.effectiveStatusLabel,
            ),
          ),
          KitDetailRow(
            label: 'مخاطب',
            value: KitValueText(row.audienceLabel),
          ),
          KitDetailRow(
            label: 'نقش‌ها',
            value: KitValueText(_rolesSummary(row)),
          ),
          KitDetailRow(
            label: 'توضیح',
            value: KitValueText(
              row.description.trim().isEmpty ? '—' : row.description.trim(),
              maxLines: 4,
            ),
            last: true,
          ),
        ],
      ),
    );
    final place = row.placeName.trim().isNotEmpty
        ? row.placeName.trim()
        : widget.meta.labelFor(widget.meta.scopes, row.scope);
    final supp = KitSectionCard(
      icon: Icons.event_outlined,
      title: 'زمان‌بندی و قلمرو',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitDetailRow(
            label: 'قلمرو',
            value: KitValueText(place.isEmpty ? '—' : place),
          ),
          KitDetailRow(
            label: 'شروع نمایش',
            value: KitValueText(
              row.startsAt == null ? '—' : CommerceFormat.date(row.startsAt),
            ),
          ),
          KitDetailRow(
            label: 'پایان نمایش',
            value: KitValueText(
              row.endsAt == null ? '—' : CommerceFormat.date(row.endsAt),
            ),
          ),
          KitDetailRow(
            label: 'ایجاد',
            value: KitValueText(CommerceFormat.dateTime(row.createdAt)),
          ),
          KitDetailRow(
            label: 'قوانین مخاطب',
            value: KitValueText(_audienceSummary(widget.meta, row)),
            last: true,
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 700) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: main),
              const SizedBox(width: 16),
              Expanded(child: supp),
            ],
          );
        }
        return Column(
          children: [
            main,
            const SizedBox(height: 16),
            supp,
          ],
        );
      },
    );
  }

  Widget _itemsTable(StoryAdminRow row) {
    final meta = widget.meta;
    return AdminTableBox(
      minRowWidth: 420,
      columns: const [
        AdminColumn('ردیف', flex: 1, alignment: AlignmentDirectional.center),
        AdminColumn('نوع', flex: 3),
        AdminColumn('مدت', flex: 2, alignment: AlignmentDirectional.centerEnd),
      ],
      rows: [
        for (final item in row.items)
          AdminRowData(
            mobile: [
              AdminMobileField(
                'نوع',
                meta.labelFor(meta.itemTypes, item.itemType),
              ),
              AdminMobileField('مدت', _duration(item.durationMs)),
            ],
            cells: [
              Text(CommerceFormat.qty(item.order), style: adminCellStyle()),
              Text(
                meta.labelFor(meta.itemTypes, item.itemType),
                style: adminCellStyle(bold: true),
              ),
              Text(_duration(item.durationMs), style: adminCellStyle()),
            ],
          ),
      ],
    );
  }

  String _duration(int milliseconds) =>
      '${CommerceFormat.qty(milliseconds / 1000)} ثانیه';

  String _rolesSummary(StoryAdminRow row) {
    if (row.roleTargetIds.isEmpty) return 'همهٔ نقش‌های دامنه';
    return [
      for (final id in row.roleTargetIds)
        _roles[id] ?? 'نقش ${CommerceFormat.qty(id)}',
    ].join('، ');
  }
}

/// خلاصهٔ فارسی قوانین مخاطب — برچسب قانون و گزینه‌ها از رجیستری سرور می‌آیند.
String _audienceSummary(StoryMeta meta, StoryAdminRow row) {
  if (row.audienceRules.isEmpty) return '—';
  final parts = [
    for (final field in meta.audienceRules)
      if (row.audienceRules.containsKey(field.key))
        '${field.label}: ${_ruleValue(field, row.audienceRules[field.key])}',
  ];
  return parts.isEmpty ? '—' : parts.join(' • ');
}

String _ruleValue(StoryAudienceRuleField field, Object? value) {
  final values = value is List ? value : [value];
  final parts = <String>[];
  for (final item in values) {
    final raw = item.toString();
    var label = raw;
    for (final option in field.options) {
      if (option.value == raw) {
        label = option.label;
        break;
      }
    }
    parts.add(label);
  }
  return parts.join('، ');
}

// ---------------------------------------------------------------------------
//  تحلیل یک استوری
// ---------------------------------------------------------------------------

/// پنجرهٔ زمانی تحلیل — `days` یک عدد است، نه شناسهٔ رجیستری.
const List<int> kStoryAnalyticsWindows = [7, 30, 90];

Future<void> showStoryAnalyticsDialog(
  BuildContext context, {
  required StoryApiService api,
  required StoryScope scope,
  required StoryMeta meta,
  required int storyId,
  required String title,
}) {
  return showAdminDialog<void>(
    context,
    title: 'تحلیل «$title»',
    subtitle: 'آمار از رویدادهای واقعی خوانده می‌شود، نه شمارشِ کلیکی.',
    icon: Icons.insights_outlined,
    width: 980,
    height: 800,
    body: _StoryAnalyticsBody(
      api: api,
      scope: scope,
      meta: meta,
      storyId: storyId,
    ),
  );
}

class _StoryAnalyticsBody extends StatefulWidget {
  const _StoryAnalyticsBody({
    required this.api,
    required this.scope,
    required this.meta,
    required this.storyId,
  });

  final StoryApiService api;
  final StoryScope scope;
  final StoryMeta meta;
  final int storyId;

  @override
  State<_StoryAnalyticsBody> createState() => _StoryAnalyticsBodyState();
}

class _StoryAnalyticsBodyState extends State<_StoryAnalyticsBody> {
  int _days = 30;
  StoryAnalyticsDetail? _detail;
  Map<String, Map<String, String>> _optionLabels = const {};
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final detail = await widget.api.storyAnalytics(
        widget.storyId,
        scope: widget.scope,
        days: _days,
      );
      final labels = await _loadOptionLabels();
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _optionLabels = labels;
        _loading = false;
      });
    } on CommerceApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  /// برچسب گزینه‌های نظرسنجی/آزمون از سند اسلایدها خوانده می‌شود؛ اگر مسیر
  /// اسلایدها در دسترس نبود، فقط شناسهٔ گزینه نمایش داده می‌شود.
  Future<Map<String, Map<String, String>>> _loadOptionLabels() async {
    try {
      final items = await widget.api.listItems(widget.storyId, widget.scope);
      return {
        for (final item in items)
          for (final layer in item.doc.layers)
            if (layer.options.isNotEmpty)
              layer.id: {
                for (final option in layer.options) option.id: option.label,
              },
      };
    } on CommerceApiException {
      return const {};
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    return CommerceFeedbackBody(
      loading: _loading,
      error: _error,
      onRetry: _load,
      child: detail == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.all(6),
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 170,
                      child: AdminDropdown<String>(
                        value: '$_days',
                        items: [
                          for (final days in kStoryAnalyticsWindows)
                            ('$days', '${CommerceFormat.qty(days)} روز'),
                        ],
                        onChanged: (value) {
                          final days = int.tryParse(value ?? '');
                          if (days == null) return;
                          setState(() => _days = days);
                          _load();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    AdminButton(
                      label: 'بینندگان',
                      icon: Icons.people_outline,
                      kind: AdminButtonKind.ghost,
                      onPressed: () => showStoryViewersDialog(
                        context,
                        api: widget.api,
                        scope: widget.scope,
                        storyId: widget.storyId,
                        title: detail.title,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'پنجرهٔ ${CommerceFormat.qty(detail.windowDays)} روز',
                      style: AdminText.soft,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                AdminKpiRow(
                  compact: true,
                  cards: [
                    _kpi(
                      'رسش (مخاطب دیده‌بان)',
                      detail.reach,
                      Icons.groups_outlined,
                      KpiTone.blue,
                    ),
                    _kpi(
                      'مشاهدهٔ اسلاید',
                      detail.views,
                      Icons.visibility_outlined,
                      KpiTone.teal,
                    ),
                    _kpi(
                      'تکمیل استوری',
                      detail.completions,
                      Icons.task_alt_outlined,
                      KpiTone.green,
                    ),
                    _kpi(
                      'نرخ تکمیل',
                      _pct(detail.completionRate),
                      Icons.trending_up_rounded,
                      KpiTone.purple,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AdminKpiRow(
                  compact: true,
                  cards: [
                    _kpi(
                      'کلیک فراخوان',
                      detail.ctaClicks,
                      Icons.smartphone_rounded,
                      KpiTone.orange,
                    ),
                    _kpi(
                      'واکنش‌ها',
                      detail.reactions,
                      Icons.favorite_outline,
                      KpiTone.pink,
                    ),
                    _kpi(
                      'پاسخ‌دهندگان',
                      detail.respondents,
                      Icons.how_to_vote_outlined,
                      KpiTone.blue,
                    ),
                    _kpi(
                      'ریزش',
                      detail.dropOff,
                      Icons.south_west_rounded,
                      KpiTone.red,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                KitSectionCard(
                  icon: Icons.filter_alt_outlined,
                  title: 'قیف اسلایدها',
                  child: SizedBox(height: 280, child: _funnelTable(detail)),
                ),
                const SizedBox(height: 12),
                KitSectionCard(
                  icon: Icons.quiz_outlined,
                  title: 'تعامل‌ها',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final stat in detail.interactions)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: _interactionRow(stat),
                        ),
                      if (detail.interactions.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(14),
                          child: Text(
                            'تعاملی در این استوری پاسخ داده نشده است.',
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                KitSectionCard(
                  icon: Icons.emoji_emotions_outlined,
                  title: 'واکنش‌ها به تفکیک',
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in detail.reactionsByType.entries)
                          _chip(
                            '${widget.meta.labelFor(widget.meta.reactions, entry.key)}: '
                            '${CommerceFormat.qty(entry.value)}',
                          ),
                        if (detail.reactionsByType.isEmpty)
                          _chip('واکنشی ثبت نشده.'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                KitSectionCard(
                  icon: Icons.timelapse_outlined,
                  title: 'جمع‌بندی',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      KitDetailRow(
                        label: 'زمان تماشا',
                        value: KitValueText(
                          '${CommerceFormat.qty(detail.watchSeconds)} ثانیه',
                        ),
                      ),
                      KitDetailRow(
                        label: 'نرخ فراخوان',
                        value: KitValueText(_pct(detail.ctaRate)),
                      ),
                      KitDetailRow(
                        label: 'مخاطب',
                        value: KitValueText(
                          widget.meta.labelFor(
                            widget.meta.audienceTypes,
                            detail.audienceType,
                          ),
                        ),
                      ),
                      KitDetailRow(
                        label: 'قلمرو',
                        value: KitValueText(
                          widget.meta.labelFor(
                            widget.meta.scopes,
                            detail.scope,
                          ),
                        ),
                        last: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _funnelTable(StoryAnalyticsDetail detail) {
    final peak = detail.items.fold<int>(
      1,
      (best, row) => row.viewers > best ? row.viewers : best,
    );
    return AdminTableBox(
      minRowWidth: 860,
      columns: const [
        AdminColumn('ردیف', flex: 1, alignment: AlignmentDirectional.center),
        AdminColumn('نوع', flex: 2),
        AdminColumn('بیننده', flex: 3),
        AdminColumn(
          'تکمیل',
          flex: 2,
          alignment: AlignmentDirectional.centerEnd,
        ),
        AdminColumn('نرخ', flex: 2, alignment: AlignmentDirectional.centerEnd),
        AdminColumn('ریزش', flex: 2, alignment: AlignmentDirectional.centerEnd),
        AdminColumn(
          'فراخوان',
          flex: 2,
          alignment: AlignmentDirectional.centerEnd,
        ),
      ],
      rows: [
        for (final row in detail.items)
          AdminRowData(
            mobile: [
              // نوع عنوان کارت است (ردیفِ تکراری با مربعِ شماره حذف شد)؛
              // بیننده و نرخ در سطرهای سر، بقیه در نوارِ اطلاعات.
              AdminMobileField(
                'نوع',
                widget.meta.labelFor(widget.meta.itemTypes, row.itemType),
              ),
              AdminMobileField('بیننده', CommerceFormat.qty(row.viewers)),
              AdminMobileField('نرخ تکمیل', _pct(row.completionRate)),
              AdminMobileField('تکمیل', CommerceFormat.qty(row.completed)),
              AdminMobileField('ریزش', CommerceFormat.qty(row.dropOff)),
              AdminMobileField(
                'کلیک فراخوان',
                CommerceFormat.qty(row.ctaClicks),
              ),
            ],
            cells: [
              Text(CommerceFormat.qty(row.order), style: adminCellStyle()),
              Text(
                widget.meta.labelFor(widget.meta.itemTypes, row.itemType),
                style: adminCellStyle(),
              ),
              Row(
                children: [
                  SizedBox(
                    width: 90,
                    child: _bar(row.viewers / peak, AdminTokens.blue),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    CommerceFormat.qty(row.viewers),
                    style: adminCellStyle(),
                  ),
                ],
              ),
              Text(CommerceFormat.qty(row.completed), style: adminCellStyle()),
              Text(_pct(row.completionRate), style: adminCellStyle(bold: true)),
              Text(
                CommerceFormat.qty(row.dropOff),
                style: adminCellStyle(
                  color: row.dropOff > 0 ? AdminTokens.red : null,
                ),
              ),
              Text(CommerceFormat.qty(row.ctaClicks), style: adminCellStyle()),
            ],
          ),
      ],
    );
  }

  Widget _interactionRow(StoryInteractionStat stat) {
    final labels = _optionLabels[stat.elementId] ?? const <String, String>{};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '${widget.meta.labelFor(widget.meta.interactionKinds, stat.kind)} • '
              'اسلاید ${CommerceFormat.qty(stat.itemId)}',
              style: AdminText.body,
            ),
            const SizedBox(width: 10),
            if (stat.correct != null)
              _chip('${CommerceFormat.qty(stat.correct)} درست'),
            const Spacer(),
            Text(
              '${CommerceFormat.qty(stat.total)} پاسخ',
              style: AdminText.soft,
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final option in stat.options)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 120,
                  child: _bar(option.percent / 100, AdminTokens.purple),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    labels[option.id] ?? option.id,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _captionStyle,
                  ),
                ),
                Text(
                  '${_pct(option.percent)} (${CommerceFormat.qty(option.count)})',
                  style: _captionStyle,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _bar(double fraction, Color color) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: LayoutBuilder(
      builder: (context, box) => Stack(
        children: [
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: AdminTokens.hoverPale,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              height: 8,
              width: (box.maxWidth * fraction.clamp(0, 1)).roundToDouble(),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _chip(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: AdminTokens.headerBg,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: AdminTokens.border),
    ),
    child: Text(text, style: _captionStyle),
  );
}

/// زیرمتنِ کوچکِ کیت (سایز `AdminText.caption` با رنگ بی‌رنگ).
final TextStyle _captionStyle = AdminText.ts(
  AdminText.caption,
  FontWeight.w500,
  AdminTokens.muted,
);

AdminKpiData _kpi(String label, Object value, IconData icon, KpiTone tone) =>
    AdminKpiData(
      label: label,
      value: value is num ? CommerceFormat.qty(value) : '$value',
      icon: icon,
      tone: tone,
    );

String _pct(double value) => '${CommerceFormat.qty(value)}٪';

// ---------------------------------------------------------------------------
//  بینندگان
// ---------------------------------------------------------------------------

Future<void> showStoryViewersDialog(
  BuildContext context, {
  required StoryApiService api,
  required StoryScope scope,
  required int storyId,
  required String title,
}) {
  return showAdminDialog<void>(
    context,
    title: 'بینندگان «$title»',
    icon: Icons.people_alt_outlined,
    width: 880,
    height: 700,
    body: _StoryViewersBody(api: api, scope: scope, storyId: storyId),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class _StoryViewersBody extends StatefulWidget {
  const _StoryViewersBody({
    required this.api,
    required this.scope,
    required this.storyId,
  });

  final StoryApiService api;
  final StoryScope scope;
  final int storyId;

  @override
  State<_StoryViewersBody> createState() => _StoryViewersBodyState();
}

class _StoryViewersBodyState extends State<_StoryViewersBody> {
  StoryViewerList? _list;
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final list = await widget.api.storyViewers(
        widget.storyId,
        scope: widget.scope,
      );
      if (!mounted) return;
      setState(() {
        _list = list;
        _loading = false;
      });
    } on CommerceApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return CommerceFeedbackBody(
      loading: _loading,
      error: _error,
      onRetry: _load,
      isEmpty: list != null && list.results.isEmpty,
      emptyText: 'هنوز کسی این استوری را ندیده است.',
      child: list == null
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${CommerceFormat.qty(list.total)} بیننده '
                  '(از ${CommerceFormat.qty(list.audienceSize)} مخاطب) — '
                  '${CommerceFormat.qty(list.completedCount)} تکمیل کرده‌اند',
                  style: AdminText.soft,
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: AdminTableBox(
                    minRowWidth: 720,
                    columns: const [
                      AdminColumn('بیننده', flex: 4),
                      AdminColumn('نوع', flex: 2),
                      AdminColumn('آخرین مشاهده', flex: 3),
                    ],
                    rows: [
                      for (final row in list.results)
                        AdminRowData(
                          image: _viewerAvatar(row),
                          mobile: [
                            AdminMobileField('بیننده', row.name),
                            AdminMobileField('نوع کاربر', row.viewerTypeLabel),
                            AdminMobileField(
                              'آخرین مشاهده',
                              CommerceFormat.dateTime(row.lastViewedAt),
                            ),
                          ],
                          cells: [
                            Row(
                              children: [
                                _viewerAvatar(row, size: 36),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    row.name,
                                    style: adminCellStyle(bold: true),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            Text(row.viewerTypeLabel, style: adminCellStyle()),
                            Text(
                              CommerceFormat.dateTime(row.lastViewedAt),
                              style: adminCellStyle(),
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

Widget _viewerAvatar(StoryViewerRow row, {double size = 48}) {
  final url = MediaUrl.resolve(row.avatar);
  final name = row.name.trim();
  final initial = name.isEmpty ? '?' : String.fromCharCode(name.runes.first);
  return ClipOval(
    child: SizedBox(
      width: size,
      height: size,
      child: url == null
          ? ColoredBox(
              color: AdminTokens.headerBg,
              child: Center(
                child: Text(
                  initial,
                  style: AdminText.ts(
                    size * 0.38,
                    FontWeight.w700,
                    AdminTokens.muted,
                  ),
                ),
              ),
            )
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => ColoredBox(
                color: AdminTokens.headerBg,
                child: Center(
                  child: Text(
                    initial,
                    style: AdminText.ts(
                      size * 0.38,
                      FontWeight.w700,
                      AdminTokens.muted,
                    ),
                  ),
                ),
              ),
            ),
    ),
  );
}
