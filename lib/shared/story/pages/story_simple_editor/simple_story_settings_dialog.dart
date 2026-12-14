// lib/app/pages/story_simple_editor/simple_story_settings_dialog.dart
//
// دیالوگ تنظیمات استوری — قبل از ورود به ادیتور (ساخت) یا از چرخ‌دنده
// (ویرایش). چیدمان شبیه حریم‌خصوصی بله است: گزینه‌های بزرگ رادیویی،
// فاصلهٔ زیاد، دکمه‌های درشت — ولی رنگ و فونت از AdminTokens می‌آید.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart'
    show CommerceFormat;
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/options_chips.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_fields.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_active_stories_dialog.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_kit.dart';

const List<int> _kDurationHours = [24, 72, 168];
const int _customHours = 0;

/// نتیجهٔ دیالوگ ساخت استوری تازه.
class SimpleStoryCreateResult {
  const SimpleStoryCreateResult({
    required this.storyId,
    this.contentKind = SimpleStoryContentKind.choose,
  });

  final int storyId;
  final SimpleStoryContentKind contentKind;
}

enum SimpleStoryContentKind {
  /// هنوز انتخاب نشده — صفحهٔ سازنده نشان داده می‌شود.
  choose,

  /// ماجرای متنی / افکار.
  text,

  /// تصویر یا ویدیو.
  media,
}

class SimpleStorySettingsDialog extends StatefulWidget {
  const SimpleStorySettingsDialog({
    super.key,
    this.busy,
    this.editor,
  });

  /// همان نوتیفیِرِ دکمهٔ فوتر (`AdminPrimaryButton.busy`).
  final ValueNotifier<bool>? busy;

  /// اگر ست باشد، دیالوگ روی استوریِ باز ویرایش می‌کند (نه ساخت تازه).
  final StoryEditorController? editor;

  @override
  State<SimpleStorySettingsDialog> createState() =>
      _SimpleStorySettingsDialogState();
}

class _SimpleStorySettingsDialogState extends State<SimpleStorySettingsDialog> {
  late final ValueNotifier<bool> _busy = widget.busy ?? ValueNotifier(false);
  late final StoryApiService _api;
  late final StoryScope _scope;
  StoryMeta? _meta;

  final TextEditingController _titleCtrl = TextEditingController();
  String _audienceType = '';
  DateTime? _startsAt;
  DateTime? _endsAt;
  int _durationHours = 24;
  bool _scheduled = false;
  bool _filtersOpen = false;
  List<int> _roleTargetIds = [];
  Map<String, dynamic> _audienceRules = {};
  SimpleStoryContentKind _contentKind = SimpleStoryContentKind.choose;

  bool get _editing => widget.editor != null;

  @override
  void initState() {
    super.initState();
    _api = StoryApiService();
    _scope = widget.editor?.scope ?? simpleStoryScope(context);
    final existing = widget.editor;
    if (existing != null) {
      _titleCtrl.text = existing.title;
      _audienceType = canonicalStoryAudience(existing.audienceType);
      _startsAt = existing.startsAt;
      _endsAt = existing.endsAt;
      _roleTargetIds = List.of(existing.roleTargetIds);
      _audienceRules = Map<String, dynamic>.from(existing.audienceRules);
      _scheduled = existing.startsAt != null;
      if (existing.startsAt != null && existing.endsAt != null) {
        final hours = existing.endsAt!
            .difference(existing.startsAt!)
            .inHours;
        _durationHours = _kDurationHours.contains(hours) ? hours : _customHours;
      }
    }
    _loadMeta();
  }

  @override
  void dispose() {
    if (widget.busy == null) _busy.dispose();
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMeta() async {
    try {
      final meta = await _api.meta(_scope);
      if (!mounted) return;
      setState(() {
        _meta = meta;
        if (_audienceType.isEmpty) {
          _audienceType = meta.audienceTypes.isNotEmpty
              ? canonicalStoryAudience(meta.audienceTypes.first.value)
              : 'ALL';
          if (_audienceType.isEmpty) _audienceType = 'ALL';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (_audienceType.isEmpty) _audienceType = 'ALL';
      });
    }
  }

  void _notice(String message) => ToastService().showInfo(context, message);

  Future<void> submit() => _save();

  void dismiss() {
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
  }

  void _setDuration(int hours) {
    setState(() => _durationHours = hours);
    if (hours == _customHours) return;
    final base = _startsAt ?? DateTime.now().toUtc();
    setState(() => _endsAt = base.add(Duration(hours: hours)));
  }

  void _setScheduled(bool scheduled) {
    setState(() => _scheduled = scheduled);
    if (scheduled) return;
    setState(() {
      _startsAt = null;
      _endsAt = null;
    });
    if (_durationHours != _customHours) _setDuration(_durationHours);
  }

  Future<void> _pickActiveStory() async {
    final storyId = await showSimpleStoryActiveStoriesDialog(context);
    if (storyId == null || !mounted) return;
    Navigator.of(context, rootNavigator: true).pop(
      SimpleStoryCreateResult(
        storyId: storyId,
        contentKind: SimpleStoryContentKind.choose,
      ),
    );
  }

  Widget _contentKindSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'نوع محتوا',
          style: AdminText.ts(
            AdminText.sectionTitle,
            FontWeight.w800,
            AdminTokens.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'می‌خواهی متن بگذاری یا چیز تصویری (عکس/ویدیو)؟',
          style: AdminText.ts(
            AdminText.sectionHelp,
            FontWeight.w500,
            AdminTokens.muted,
          ),
        ),
        const SizedBox(height: 12),
        _ContentKindTile(
          selected: _contentKind == SimpleStoryContentKind.text,
          icon: Icons.text_fields_rounded,
          title: 'متنی',
          subtitle: 'پس‌زمینهٔ رنگی + نوشتن متن، لینک و قالب‌بندی.',
          onTap: () => setState(
            () => _contentKind = SimpleStoryContentKind.text,
          ),
        ),
        const SizedBox(height: 10),
        _ContentKindTile(
          selected: _contentKind == SimpleStoryContentKind.media,
          icon: Icons.photo_library_outlined,
          title: 'تصویری / ویدیویی',
          subtitle: 'عکس یا ویدیو انتخاب کن؛ بعد می‌توانی متن و لینک اضافه کنی.',
          onTap: () => setState(
            () => _contentKind = SimpleStoryContentKind.media,
          ),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (_busy.value) return;
    _busy.value = true;
    try {
      final title = _titleCtrl.text.trim();
      if (title.isEmpty) {
        _notice('عنوان استوری را بنویس.');
        return;
      }

      if (_editing) {
        final editor = widget.editor!;
        editor.setTitle(title);
        final audience = canonicalStoryAudience(_audienceType);
        if (audience.isNotEmpty) editor.setAudienceType(audience);
        // بعد از setAudienceType — آن متد نقش‌ها و قوانین را خالی می‌کند.
        editor.setRoleTargetIds(_roleTargetIds);
        for (final entry in _audienceRules.entries) {
          editor.setAudienceRule(entry.key, entry.value);
        }
        if (_scheduled) {
          editor.setWindow(starts: _startsAt, ends: _endsAt);
        } else if (_endsAt != null) {
          editor.setWindow(starts: DateTime.now().toUtc(), ends: _endsAt);
        }
        // فقط حافظهٔ موقت — ذخیرهٔ شبکه فقط با انتشار.
        editor.markDirty();
        if (mounted) Navigator.of(context, rootNavigator: true).pop(true);
        return;
      }

      final audience = canonicalStoryAudience(
        _audienceType.isEmpty ? 'ALL' : _audienceType,
      );
      final payload = <String, dynamic>{
        'title': title,
        if (audience.isNotEmpty) 'audience_type': audience,
        if (_startsAt != null) 'starts_at': _startsAt!.toIso8601String(),
        if (_endsAt != null) 'ends_at': _endsAt!.toIso8601String(),
        if (_roleTargetIds.isNotEmpty) 'role_target_ids': _roleTargetIds,
        if (_audienceRules.isNotEmpty) 'audience_rules': _audienceRules,
      };

      if (_contentKind == SimpleStoryContentKind.choose) {
        _notice('نوع محتوا را انتخاب کن: متنی یا تصویری/ویدیویی.');
        return;
      }
      final story = await _api.createStory(payload, _scope);
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(
          SimpleStoryCreateResult(
            storyId: story.id,
            contentKind: _contentKind,
          ),
        );
      }
    } on CommerceApiException catch (error) {
      _notice(
        userFacingApiMessage(error.message, statusCode: error.statusCode),
      );
    } catch (_) {
      _notice(_editing ? 'تنظیمات ذخیره نشد.' : 'استوری ساخته نشد.');
    } finally {
      _busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _busy,
      builder: (context, _) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
            children: [
              _BigField(
                label: 'عنوان استوری',
                help: 'همان چیزی که بیننده در نوار استوری می‌بیند.',
                child: TextField(
                  controller: _titleCtrl,
                  style: AdminText.ts(
                    AdminText.field,
                    FontWeight.w600,
                    AdminTokens.ink,
                  ),
                  decoration: InputDecoration(
                    hintText: 'مثلاً تخفیف نوروز',
                    hintStyle: AdminText.ts(
                      AdminText.field,
                      FontWeight.w500,
                      AdminTokens.muted,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AdminTokens.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AdminTokens.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AdminTokens.blue,
                        width: 1.6,
                      ),
                    ),
                  ),
                ),
              ),
              if (!_editing) ...[
                const SizedBox(height: 22),
                _contentKindSection(),
              ],
              const SizedBox(height: 22),
              _audienceSection(),
              const SizedBox(height: 22),
              _timingSection(),
              const SizedBox(height: 22),
              _windowSection(),
              const SizedBox(height: 18),
              _scopeNote(),
              if (!_editing) ...[
                const SizedBox(height: 18),
                SizedBox(
                  height: 52,
                  child: KitSecondaryButton(
                    label: 'استوری‌های فعال من',
                    icon: Icons.auto_awesome_outlined,
                    onPressed: _pickActiveStory,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'تغییر تنظیمات روی ماجراهای قبلی اثر نمی‌گذارد.',
                textAlign: TextAlign.center,
                style: AdminText.ts(
                  AdminText.sectionHelp,
                  FontWeight.w500,
                  AdminTokens.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _audienceSection() {
    final types = storyAudienceChoices(_meta?.audienceTypes);
    final rules = _meta?.audienceRules ?? const <StoryAudienceRuleField>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'مخاطب',
          style: AdminText.ts(
            AdminText.sectionTitle,
            FontWeight.w800,
            AdminTokens.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'چه کسانی ببینند؟',
          style: AdminText.ts(
            AdminText.sectionHelp,
            FontWeight.w500,
            AdminTokens.muted,
          ),
        ),
        const SizedBox(height: 12),
        for (final choice in types) ...[
            _AudienceRadioCard(
              title: choice.label,
              description: _audienceHint(choice.value),
              selected: _audienceType == choice.value,
              onTap: () => setState(() => _audienceType = choice.value),
              trailing: _audienceTrailing(choice.value),
            ),
            const SizedBox(height: 10),
          ],
        if (_audienceType == 'STAFF')
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: _RoleField(
              scope: _scope,
              selected: _roleTargetIds,
              onChanged: (ids) => setState(() => _roleTargetIds = ids),
            ),
          ),
        if (_audienceType == 'CUSTOMERS' && rules.isNotEmpty) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => setState(() => _filtersOpen = !_filtersOpen),
              icon: Icon(
                _filtersOpen
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: 22,
              ),
              label: Text(
                _filtersOpen ? 'بستن فیلترها' : 'فیلتر بیشتر',
                style: AdminText.ts(
                  AdminText.field,
                  FontWeight.w700,
                  AdminTokens.blue,
                ),
              ),
            ),
          ),
          if (_filtersOpen)
            for (final field in rules)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _AudienceRuleField(
                  field: field,
                  value: _audienceRules[field.key],
                  onChanged: (value) => setState(() {
                    _audienceRules = {..._audienceRules, field.key: value};
                  }),
                ),
              ),
        ],
      ],
    );
  }

  Widget? _audienceTrailing(String value) {
    if (value == 'CUSTOMERS') {
      return Text(
        'افزودن',
        style: AdminText.ts(
          AdminText.sectionHelp,
          FontWeight.w700,
          AdminTokens.blue,
        ),
      );
    }
    if (value == 'STAFF') {
      return Text(
        'افزودن استثنا',
        style: AdminText.ts(
          AdminText.sectionHelp,
          FontWeight.w700,
          AdminTokens.blue,
        ),
      );
    }
    return null;
  }

  String _audienceHint(String value) => switch (value) {
    'ALL' => 'همهٔ کسانی که به پروفایل شما دسترسی دارند ماجرا را می‌بینند.',
    'CUSTOMERS' || 'APPLICANTS' =>
      'فقط مخاطبین انتخاب‌شده ماجرای شما را می‌بینند.',
    'STAFF' => 'فقط کادر سازمان (یا نقش‌های خاص) ماجرا را می‌بینند.',
    _ => 'این گروه می‌تواند ماجرای شما را ببیند.',
  };

  Widget _timingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'زمان انتشار',
          style: AdminText.ts(
            AdminText.sectionTitle,
            FontWeight.w800,
            AdminTokens.ink,
          ),
        ),
        const SizedBox(height: 12),
        SingleSelectChips(
          options: const [
            OptionItem(value: 'now', label: 'همین حالا'),
            OptionItem(value: 'later', label: 'زمان‌بندی'),
          ],
          selected: _scheduled ? 'later' : 'now',
          onSelect: (value) => _setScheduled(value == 'later'),
        ),
        if (_scheduled) ...[
          const SizedBox(height: 14),
          _JalaliField(
            label: 'ساعت انتشار',
            value: _startsAt,
            onChanged: (value) {
              setState(() => _startsAt = value);
              if (_durationHours != _customHours) {
                setState(
                  () => _endsAt = value.add(Duration(hours: _durationHours)),
                );
              }
            },
          ),
        ],
      ],
    );
  }

  Widget _windowSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'مدت نمایش',
          style: AdminText.ts(
            AdminText.sectionTitle,
            FontWeight.w800,
            AdminTokens.ink,
          ),
        ),
        const SizedBox(height: 12),
        SingleSelectChips(
          options: [
            for (final hours in _kDurationHours)
              OptionItem(
                value: '$hours',
                label: hours == 24
                    ? '۲۴ ساعت'
                    : '${NumberHelper.toPersian(hours ~/ 24)} روز',
              ),
            const OptionItem(value: '0', label: 'سفارشی'),
          ],
          selected: '$_durationHours',
          onSelect: (value) => _setDuration(int.tryParse(value ?? '') ?? 24),
        ),
        if (_durationHours == _customHours) ...[
          const SizedBox(height: 14),
          _JalaliField(
            label: 'پایان نمایش',
            value: _endsAt,
            onChanged: (value) => setState(() => _endsAt = value),
            help: 'پایان باید بعد از شروع باشد؛ سرور همان‌جا رد می‌کند.',
          ),
        ],
      ],
    );
  }

  Widget _scopeNote() {
    final scopes = _meta?.scopes ?? const <StoryChoice>[];
    final label = scopes.length == 1
        ? scopes.single.label
        : simpleStoryScopeLabel(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AdminTokens.headerBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.hub_outlined, size: 22, color: AdminTokens.rowIcon),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'قلمرو: $label',
              style: AdminText.ts(
                AdminText.field,
                FontWeight.w700,
                AdminTokens.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BigField extends StatelessWidget {
  const _BigField({
    required this.label,
    required this.child,
    this.help,
  });

  final String label;
  final String? help;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminFieldHeader(label, help: help, padding: EdgeInsets.zero),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}

class _AudienceRadioCard extends StatelessWidget {
  const _AudienceRadioCard({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Material(
      color: selected ? primary.withValues(alpha: 0.06) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? primary : AdminTokens.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AdminText.choiceTitle),
                    const SizedBox(height: 6),
                    Text(description, style: AdminText.choiceDesc),
                    if (trailing != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          trailing!,
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_left_rounded,
                            size: 18,
                            color: primary,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? primary : AdminTokens.muted,
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AudienceRuleField extends StatelessWidget {
  const _AudienceRuleField({
    required this.field,
    required this.value,
    required this.onChanged,
  });

  final StoryAudienceRuleField field;
  final dynamic value;
  final ValueChanged<dynamic> onChanged;

  @override
  Widget build(BuildContext context) {
    if (field.isMultiSelect) {
      final values = [
        for (final row in value is List ? value : const []) '$row',
      ];
      return EditorMultiChoiceField(
        label: field.label,
        help: field.helpText,
        options: [
          for (final choice in field.options) (choice.value, choice.label),
        ],
        selected: {for (final row in value is List ? value : const []) '$row'},
        onToggle: (val, on) {
          final next = <String>{...values};
          if (on) {
            next.add(val);
          } else {
            next.remove(val);
          }
          onChanged(next.toList()..sort());
        },
      );
    }
    if (field.isNumber) {
      return EditorNumberField(
        label: field.label,
        help: field.helpText,
        initial: value is num ? value : 0,
        min: 0,
        max: 120,
        onChanged: (val) => onChanged(val.toInt()),
      );
    }
    if (field.options.isNotEmpty) {
      return EditorChoiceField(
        label: field.label,
        help: field.helpText,
        choices: field.options,
        value: '$value',
        onSelected: onChanged,
      );
    }
    return EditorTextField(
      label: field.label,
      help: field.helpText,
      initial: '$value',
      onChanged: onChanged,
    );
  }
}

class _RoleField extends StatefulWidget {
  const _RoleField({
    required this.scope,
    required this.selected,
    required this.onChanged,
  });

  final StoryScope scope;
  final List<int> selected;
  final ValueChanged<List<int>> onChanged;

  @override
  State<_RoleField> createState() => _RoleFieldState();
}

class _RoleFieldState extends State<_RoleField> {
  late final Future<List<(String, String)>> _roles = _load();

  Future<List<(String, String)>> _load() async {
    final response = await RoleService().getRoles(
      centerId: widget.scope.centerId ?? -1,
      regionId: widget.scope.regionId ?? -1,
    );
    if (response['success'] != true) return const [];
    return [
      for (final role in (response['results'] as List).cast<RoleModel>())
        ('${role.id}', role.name),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<(String, String)>>(
      future: _roles,
      builder: (context, snapshot) {
        final options = snapshot.data ?? const <(String, String)>[];
        return EditorMultiChoiceField(
          label: 'نقش‌های خاص',
          help: snapshot.connectionState == ConnectionState.waiting
              ? 'در حال خواندن نقش‌ها…'
              : 'بی‌انتخاب: همهٔ کادرِ همین قلمرو؛ با انتخاب: فقط همین نقش‌ها.',
          options: options,
          emptyLabel: options.isEmpty ? 'نقشی در این قلمرو نیست.' : '—',
          selected: {for (final id in widget.selected) '$id'},
          onToggle: (value, on) {
            final next = <int>{...widget.selected};
            final parsed = int.tryParse(value);
            if (parsed == null) return;
            if (on) {
              next.add(parsed);
            } else {
              next.remove(parsed);
            }
            widget.onChanged(next.toList()..sort());
          },
        );
      },
    );
  }
}

class _ContentKindTile extends StatelessWidget {
  const _ContentKindTile({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Material(
      color: selected
          ? primary.withValues(alpha: 0.1)
          : AdminTokens.headerBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Row(
            children: [
              Icon(icon, size: 28, color: selected ? primary : AdminTokens.muted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AdminText.choiceTitle),
                    const SizedBox(height: 4),
                    Text(subtitle, style: AdminText.choiceDesc),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? primary : AdminTokens.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JalaliField extends StatelessWidget {
  const _JalaliField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.help,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final String? help;

  Future<void> _pick(BuildContext context) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) =>
          JalaliDateTimePickerDialog(initial: value, includeTime: true),
    );
    if (picked == null || !context.mounted) return;
    onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: AdminText.ts(
            AdminText.field,
            FontWeight.w700,
            AdminTokens.ink,
          ),
        ),
        if (help != null) ...[
          const SizedBox(height: 4),
          Text(
            help!,
            style: AdminText.ts(
              AdminText.sectionHelp,
              FontWeight.w500,
              AdminTokens.muted,
            ),
          ),
        ],
        const SizedBox(height: 8),
        InkWell(
          onTap: () => _pick(context),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 52,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AdminTokens.border),
              color: Colors.white,
            ),
            child: Text(
              value == null
                  ? 'انتخاب تاریخ و ساعت'
                  : CommerceFormat.dateTime(value!),
              textAlign: TextAlign.center,
              style: AdminText.ts(
                AdminText.field,
                FontWeight.w600,
                value == null ? AdminTokens.muted : AdminTokens.ink,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Future<SimpleStoryCreateResult?> showSimpleStorySettingsDialog(
  BuildContext context,
) {
  final busy = ValueNotifier<bool>(false);
  final dialogKey = GlobalKey<_SimpleStorySettingsDialogState>();
  return showAdminDialog<SimpleStoryCreateResult>(
    context,
    title: 'تنظیمات استوری',
    subtitle: 'نوع محتوا، مخاطب و زمان را مشخص کن؛ بعد به ادیتور می‌روی.',
    icon: Icons.settings_outlined,
    width: 720,
    height: 760,
    body: SimpleStorySettingsDialog(key: dialogKey, busy: busy),
    actions: [
      KitSecondaryButton(
        label: 'بازگشت',
        onPressed: () => dialogKey.currentState?.dismiss(),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        label: 'ساخت و ادامه',
        icon: Icons.arrow_back_rounded,
        trailingIcon: true,
        busy: busy,
        onPressed: () => dialogKey.currentState?.submit(),
      ),
    ],
  ).whenComplete(busy.dispose);
}

/// ویرایش تنظیماتِ استوریِ باز از چرخ‌دندهٔ ادیتور/صفحهٔ نخست.
Future<bool?> showSimpleStorySettingsEditor(
  BuildContext context,
  StoryEditorController editor,
) {
  final busy = ValueNotifier<bool>(false);
  final dialogKey = GlobalKey<_SimpleStorySettingsDialogState>();
  return showAdminDialog<bool>(
    context,
    title: 'تنظیمات استوری',
    subtitle: 'مخاطب و زمان نمایش همین ماجرا.',
    icon: Icons.settings_outlined,
    width: 720,
    height: 720,
    body: SimpleStorySettingsDialog(
      key: dialogKey,
      busy: busy,
      editor: editor,
    ),
    actions: [
      KitSecondaryButton(
        label: 'بازگشت',
        onPressed: () => dialogKey.currentState?.dismiss(),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        label: 'ذخیره',
        icon: Icons.check_rounded,
        busy: busy,
        onPressed: () => dialogKey.currentState?.submit(),
      ),
    ],
  ).whenComplete(busy.dispose);
}
