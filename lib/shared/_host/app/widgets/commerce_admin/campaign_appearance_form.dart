// lib/app/widgets/commerce_admin/campaign_appearance_form.dart
// فرم‌های مشترک «ظاهر» و «ویترین» کمپین و گردونه + انتخاب‌گر بنر.
//
// قوانین این فایل آینهٔ `campaigns/display.py` است تا پیام خطا قبل از
// رفتن به سرور معلوم شود؛ مرجع نهایی همان‌جاست.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/wheel/pages/wheel_appearance.dart';

/// سقف‌های متن — همان TEXT_LIMITS بک‌اند.
const Map<String, int> kDisplayTextLimits = {
  'hero_heading': 60,
  'hero_caption': 140,
  'cta_note': 80,
  'share_text': 200,
};
const int kBadgeTextLimit = 40;
const int kCtaLabelLimit = 30;

/// قوانین بنر — همان clean_banner_image بک‌اند.
const int kBannersMaxBytes = 3 * 1024 * 1024;
const int kBannerMinWidth = 750;
const double kBannerMinRatio = 1.6;
const double kBannerMaxRatio = 4.2;
const List<String> kBannerExtensions = ['jpg', 'jpeg', 'png', 'webp'];

String faDigits(num value) => value.toString().replaceAllMapped(
  RegExp(r'\d'),
  (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)],
);

/// اعتبارسنجی کامل display_config؛ پیام خطا یا null.
String? validateDisplayConfig(CampaignDisplayConfig cfg) {
  if (cfg.color.isNotEmpty &&
      !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(cfg.color)) {
    return 'رنگ باید به قالب ‎#RRGGBB باشد.';
  }
  if (cfg.badgeIcon.isNotEmpty && !kSegmentIcons.containsKey(cfg.badgeIcon)) {
    return 'آیکن برچسب شناخته‌شده نیست.';
  }
  for (final (label, text, limit) in [
    ('عنوان قهرمان', cfg.heroHeading, kDisplayTextLimits['hero_heading']!),
    ('زیرعنوان قهرمان', cfg.heroCaption, kDisplayTextLimits['hero_caption']!),
    ('یادداشت دکمه', cfg.ctaNote, kDisplayTextLimits['cta_note']!),
    ('متن اشتراک', cfg.shareText, kDisplayTextLimits['share_text']!),
    ('متن برچسب', cfg.badgeText, kBadgeTextLimit),
    ('برچسب دکمه', cfg.ctaLabel, kCtaLabelLimit),
  ]) {
    if (text.trim().length > limit) {
      return '$label حداکثر ${faDigits(limit)} کاراکتر.';
    }
  }

  const targets = [
    CampaignDisplayConfig.ctaTargetCampaign,
    CampaignDisplayConfig.ctaTargetWheel,
    CampaignDisplayConfig.ctaTargetExternal,
  ];
  if (!targets.contains(cfg.ctaTarget)) return 'مقصد دکمه نامعتبر است.';
  if (cfg.ctaTarget == CampaignDisplayConfig.ctaTargetExternal &&
      !cfg.ctaUrl.startsWith('http')) {
    return 'برای مقصد خارجی لینک https لازم است.';
  }
  if (cfg.shareEnabled && cfg.shareText.trim().isEmpty) {
    return 'برای فعال‌سازی اشتراک، متن آن الزامی است.';
  }
  return null;
}

/// سربرگ ویزارد گام‌به‌گام ادمین.
class AdminWizardSteps extends StatelessWidget {
  const AdminWizardSteps({
    super.key,
    required this.labels,
    required this.current,
    this.onTap,
  });

  final List<String> labels;
  final int current;

  /// اگر داده شود، گام‌های پیش‌تر قابل بازگشت‌اند.
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DialogKit.gap),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < labels.length; i++)
            GestureDetector(
              onTap: onTap == null || i == current ? null : () => onTap!(i),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: i == current ? DialogKit.cancelBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: i == current
                        ? DialogKit.cancelText
                        : DialogKit.inputBorder,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      faDigits(i + 1),
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: i == current
                            ? DialogKit.cancelText
                            : DialogKit.muted,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      labels[i],
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: i == current
                            ? DialogKit.cancelText
                            : DialogKit.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// ویرایشگر ظاهر (رنگ/برچسب/دکمه/متن‌های قهرمان/اشتراک).
class CampaignAppearanceEditor extends StatefulWidget {
  const CampaignAppearanceEditor({
    super.key,
    required this.initial,
    required this.onChanged,
    this.inheritsFromCampaign = false,
  });

  final CampaignDisplayConfig initial;
  final ValueChanged<CampaignDisplayConfig> onChanged;

  /// گردونهٔ وابسته به کمپین: مقدار خالی یعنی «از کمپین ارث ببر».
  final bool inheritsFromCampaign;

  @override
  State<CampaignAppearanceEditor> createState() =>
      CampaignAppearanceEditorState();
}

class CampaignAppearanceEditorState extends State<CampaignAppearanceEditor> {
  late final TextEditingController _heroHeading;
  late final TextEditingController _heroCaption;
  late final TextEditingController _badgeText;
  late final TextEditingController _ctaLabel;
  late final TextEditingController _ctaNote;
  late final TextEditingController _ctaUrl;
  late final TextEditingController _shareText;
  late String _color;
  late String _badgeIcon;
  late String _ctaTarget;
  late bool _shareEnabled;

  String? _error;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    _heroHeading = TextEditingController(text: i.heroHeading);
    _heroCaption = TextEditingController(text: i.heroCaption);
    _badgeText = TextEditingController(text: i.badgeText);
    _ctaLabel = TextEditingController(text: i.ctaLabel);
    _ctaNote = TextEditingController(text: i.ctaNote);
    _ctaUrl = TextEditingController(text: i.ctaUrl);
    _shareText = TextEditingController(text: i.shareText);
    _color = i.color;
    _badgeIcon = i.badgeIcon;
    _ctaTarget = i.ctaTarget;
    _shareEnabled = i.shareEnabled;
  }

  @override
  void dispose() {
    _heroHeading.dispose();
    _heroCaption.dispose();
    _badgeText.dispose();
    _ctaLabel.dispose();
    _ctaNote.dispose();
    _ctaUrl.dispose();
    _shareText.dispose();
    super.dispose();
  }

  CampaignDisplayConfig get value => CampaignDisplayConfig(
    color: _color,
    badgeText: _badgeText.text.trim(),
    badgeIcon: _badgeIcon,
    ctaLabel: _ctaLabel.text.trim(),
    ctaTarget: _ctaTarget,
    ctaUrl: _ctaTarget == CampaignDisplayConfig.ctaTargetExternal
        ? _ctaUrl.text.trim()
        : '',
    heroHeading: _heroHeading.text.trim(),
    heroCaption: _heroCaption.text.trim(),
    ctaNote: _ctaNote.text.trim(),
    shareText: _shareText.text.trim(),
    shareEnabled: _shareEnabled,
  );

  /// اعتبارسنجی + پیام خطا (null یعنی سالم).
  String? validate() {
    final err = validateDisplayConfig(value);
    setState(() => _error = err);
    return err;
  }

  void _notify() {
    setState(() => _error = null);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.inheritsFromCampaign)
          _notice('فیلد خالی = همان مقدار کمپین مادر؛ مقدار گردونه مقدم است.'),
        const SizedBox(height: 10),
        KitFieldLabel('رنگ اصلی'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _colorDot(context, '', 'بدون'),
            for (final entry in kSegmentPalette.entries)
              _colorDot(context, entry.value, entry.key),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: KitTextField(
                controller: _badgeText,
                label: 'متن برچسب',
                icon: Icons.local_offer_outlined,
                onChanged: (_) => _notify(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: _iconPicker(context)),
          ],
        ),
        const SizedBox(height: 10),
        KitTextField(
          controller: _heroHeading,
          label: 'عنوان قهرمان',
          icon: Icons.title_rounded,
          onChanged: (_) => _notify(),
        ),
        const SizedBox(height: 10),
        KitTextField(
          controller: _heroCaption,
          label: 'زیرعنوان قهرمان',
          icon: Icons.notes_rounded,
          onChanged: (_) => _notify(),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: KitTextField(
                controller: _ctaLabel,
                label: 'برچسب دکمه',
                icon: Icons.smart_button_outlined,
                onChanged: (_) => _notify(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: _ctaTargetPicker(context)),
          ],
        ),
        if (_ctaTarget == CampaignDisplayConfig.ctaTargetExternal) ...[
          const SizedBox(height: 10),
          KitTextField(
            controller: _ctaUrl,
            label: 'لینک مقصد (https)',
            icon: Icons.link_rounded,
            ltr: true,
            onChanged: (_) => _notify(),
          ),
        ],
        const SizedBox(height: 10),
        KitTextField(
          controller: _ctaNote,
          label: 'یادداشت کنار دکمه',
          icon: Icons.subtitles_outlined,
          onChanged: (_) => _notify(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            KitToggle(
              value: _shareEnabled,
              onChanged: (v) {
                _shareEnabled = v;
                _notify();
              },
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'امکان اشتراک‌گذاری در شبکه‌های اجتماعی',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        if (_shareEnabled) ...[
          const SizedBox(height: 10),
          KitTextField(
            controller: _shareText,
            label: 'متن اشتراک',
            icon: Icons.share_outlined,
            maxLines: 2,
            onChanged: (_) => _notify(),
          ),
        ],
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _error!,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: DialogKit.required,
              ),
            ),
          ),
      ],
    );
  }

  Widget _colorDot(BuildContext context, String hex, String label) {
    final selected = _color.toUpperCase() == hex.toUpperCase();
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: () {
          _color = hex;
          _notify();
        },
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: hex.isEmpty
                ? const Color(0xFFF2F5FA)
                : (segmentColorOrNull(hex) ?? Colors.grey),
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? DialogKit.cancelText : DialogKit.inputBorder,
              width: selected ? 2.4 : 1,
            ),
          ),
          child: hex.isEmpty
              ? Icon(Icons.block_rounded, size: 15, color: DialogKit.muted)
              : null,
        ),
      ),
    );
  }

  Widget _iconPicker(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel('آیکن برچسب'),
        Container(
          height: DialogKit.inputHeight,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
            border: Border.all(color: DialogKit.inputBorder),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: kSegmentIcons.containsKey(_badgeIcon) ? _badgeIcon : '',
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text(
                    '—',
                    style: TextStyle(fontFamily: DialogKit.font),
                  ),
                ),
                for (final name in kSegmentIcons.keys)
                  DropdownMenuItem(
                    value: name,
                    child: Row(
                      children: [
                        Icon(
                          kSegmentIcons[name],
                          size: 18,
                          color: DialogKit.labelMuted,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          name,
                          style: const TextStyle(fontFamily: DialogKit.font),
                        ),
                      ],
                    ),
                  ),
              ],
              onChanged: (v) {
                _badgeIcon = v ?? '';
                _notify();
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _ctaTargetPicker(BuildContext context) {
    const labels = {
      CampaignDisplayConfig.ctaTargetCampaign: 'خود کمپین',
      CampaignDisplayConfig.ctaTargetWheel: 'گردونهٔ کمپین',
      CampaignDisplayConfig.ctaTargetExternal: 'لینک خارجی',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel('مقصد دکمه'),
        Container(
          height: DialogKit.inputHeight,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
            border: Border.all(color: DialogKit.inputBorder),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _ctaTarget,
              items: [
                for (final e in labels.entries)
                  DropdownMenuItem(
                    value: e.key,
                    child: Text(
                      e.value,
                      style: const TextStyle(fontFamily: DialogKit.font),
                    ),
                  ),
              ],
              onChanged: (v) {
                _ctaTarget = v ?? CampaignDisplayConfig.ctaTargetCampaign;
                _notify();
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// ویترین کمپین/گردونه: نمایش در لیست، ویژه، ترتیب + پیش‌نمایش قوانین سرور.
class CampaignShowcaseEditor extends StatefulWidget {
  const CampaignShowcaseEditor({
    super.key,
    required this.showInList,
    required this.isFeatured,
    required this.showcaseOrder,
    required this.onChanged,
    this.rules = const [],
    this.rulesTitle = 'قوانین واقعی این کمپین (از پیکربندی ساخته می‌شود)',
  });

  final bool showInList;
  final bool isFeatured;
  final int showcaseOrder;
  final List<String> rules;
  final String rulesTitle;
  final void Function({
    required bool showInList,
    required bool isFeatured,
    required int showcaseOrder,
  })
  onChanged;

  @override
  State<CampaignShowcaseEditor> createState() => CampaignShowcaseEditorState();
}

class CampaignShowcaseEditorState extends State<CampaignShowcaseEditor> {
  late final TextEditingController _order;
  late bool _showInList;
  late bool _isFeatured;
  String? _error;

  @override
  void initState() {
    super.initState();
    _order = TextEditingController(text: '${widget.showcaseOrder}');
    _showInList = widget.showInList;
    _isFeatured = widget.isFeatured;
  }

  @override
  void dispose() {
    _order.dispose();
    super.dispose();
  }

  void _emit() {
    setState(() => _error = null);
    widget.onChanged(
      showInList: _showInList,
      isFeatured: _isFeatured,
      showcaseOrder: int.tryParse(_order.text.trim()) ?? 0,
    );
  }

  String? validate() {
    if (_isFeatured && !_showInList) {
      setState(
        () => _error = 'برچسب «ویژه» فقط وقتی که در لیست نمایش داده شود.',
      );
      return _error;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _switchTile(
          'نمایش در فهرست کمپین‌ها',
          'کمپین در صفحهٔ «کمپین‌ها»ی مشتری دیده می‌شود.',
          _showInList,
          (v) {
            _showInList = v;
            if (!v) _isFeatured = false;
            _emit();
          },
        ),
        _switchTile(
          'ویژه (بنر صفحه)',
          'به‌عنوان بنر ویژهٔ بالای صفحهٔ کمپین‌ها انتخاب شود.',
          _isFeatured,
          _showInList
              ? (v) {
                  _isFeatured = v;
                  _emit();
                }
              : null,
        ),
        const SizedBox(height: 10),
        KitTextField(
          controller: _order,
          label: 'ترتیب نمایش (بزرگ‌تر = بالاتر)',
          icon: Icons.format_list_numbered_rounded,
          keyboardType: TextInputType.number,
          onChanged: (_) => _emit(),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              _error!,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: DialogKit.required,
              ),
            ),
          ),
        const SizedBox(height: 14),
        Text(
          widget.rulesTitle,
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: palette.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        if (widget.rules.isEmpty)
          _notice('برای دیدن قوانین، ابتدا این کمپین را ذخیره کنید.')
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: DialogKit.noticeBg,
              borderRadius: BorderRadius.circular(DialogKit.cardRadius),
              border: Border.all(color: DialogKit.noticeBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final r in widget.rules)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• $r',
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12.5,
                        height: 1.7,
                        color: DialogKit.noticeText,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _switchTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool>? onChanged,
  ) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Opacity(
        opacity: onChanged == null ? 0.45 : 1,
        child: Row(
          children: [
            KitToggle(value: value, onChanged: onChanged ?? (_) {}),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: DialogKit.labelDark,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 12,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _notice(String text) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(10),
  decoration: BoxDecoration(
    color: DialogKit.noticeBg,
    borderRadius: BorderRadius.circular(DialogKit.cardRadius),
    border: Border.all(color: DialogKit.noticeBorder),
  ),
  child: Text(
    text,
    style: const TextStyle(
      fontFamily: DialogKit.font,
      fontSize: 12,
      color: DialogKit.noticeText,
    ),
  ),
);

/// نتیجهٔ انتخاب بنر توسط ادمین.
class BannerPick {
  const BannerPick({
    required this.bytes,
    required this.filename,
    required this.width,
    required this.height,
  });

  final List<int> bytes;
  final String filename;
  final int width;
  final int height;

  double get ratio => height == 0 ? 0 : width / height;
}

/// انتخاب‌گر بنر با اعتبارسنجی سایز سمت کلاینت (تا صفحه نشکند).
class BannerPickerField extends StatefulWidget {
  const BannerPickerField({
    super.key,
    required this.currentUrl,
    required this.onPicked,
    this.label = 'تصویر بنر',
    this.initialPick,
  });

  final String? currentUrl;
  final ValueChanged<BannerPick?> onPicked;
  final String label;

  /// انتخابی که والد نگه داشته — ویزارد با عوض شدن گام این ویجت را دور می‌ریزد،
  /// پس بدون بازگرداندنش، بنر بی‌صدا گم می‌شود.
  final BannerPick? initialPick;

  @override
  State<BannerPickerField> createState() => BannerPickerFieldState();
}

class BannerPickerFieldState extends State<BannerPickerField> {
  final ImagePicker _picker = ImagePicker();

  BannerPick? _pick;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _pick = widget.initialPick;
  }

  /// وضعیت فعلی برای والد (آپلود انجام‌شده یا در انتظار).
  BannerPick? get picked => _pick;

  Future<String?> _validate(String name, int bytes, ui.Size size) async {
    final ext = name.split('.').last.toLowerCase();
    if (!kBannerExtensions.contains(ext)) {
      return 'فرمت مجاز: ${kBannerExtensions.join('، ')}';
    }
    if (bytes > kBannersMaxBytes) {
      return 'حجم تصویر باید کمتر از ${faDigits(3)} مگابایت باشد.';
    }
    if (size.width < kBannerMinWidth) {
      return 'عرض تصویر باید حداقل ${faDigits(kBannerMinWidth)} پیکسل باشد.';
    }
    final ratio = size.height == 0 ? 0 : size.width / size.height;
    if (ratio < kBannerMinRatio || ratio > kBannerMaxRatio) {
      return 'نسبت تصویر باید بنری باشد (بین ${faDigits(kBannerMinRatio)} تا ${faDigits(kBannerMaxRatio)}).';
    }
    return null;
  }

  Future<void> _choose() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery);
      if (file == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final bytes = await file.readAsBytes();
      final size = await _imageSize(bytes);
      final error = await _validate(file.name, bytes.length, size);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error;
        _pick = error == null
            ? BannerPick(
                bytes: bytes,
                filename: file.name,
                width: size.width.round(),
                height: size.height.round(),
              )
            : null;
      });
      widget.onPicked(_pick);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'انتخاب تصویر در این پلتفرم پشتیبانی نمی‌شود.';
      });
    }
  }

  Future<ui.Size> _imageSize(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final size = Size(
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      );
      frame.image.dispose();
      codec.dispose();
      return ui.Size(size.width, size.height);
    } catch (_) {
      return ui.Size(0, 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _pick;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel(widget.label),
        const SizedBox(height: 6),
        InkWell(
          onTap: _busy ? null : _choose,
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          child: Container(
            height: 108,
            decoration: BoxDecoration(
              color: DialogKit.cancelBg,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(color: DialogKit.inputBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: preview != null
                ? Image.memory(
                    Uint8List.fromList(preview.bytes),
                    fit: BoxFit.cover,
                  )
                : _placeholder(context),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'پیشنهاد: عرض حداقل ${faDigits(kBannerMinWidth)} پیکسل، نسبت بنر '
          '${faDigits(kBannerMinRatio)} تا ${faDigits(kBannerMaxRatio)}، کمتر از ${faDigits(3)} مگابایت.',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 11.5,
            color: DialogKit.muted,
          ),
        ),
        if (preview != null)
          Row(
            children: [
              const SizedBox(height: 6),
              Text(
                '${faDigits(preview.width)}×${faDigits(preview.height)} پیکسل',
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: DialogKit.labelMuted,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  setState(() => _pick = null);
                  widget.onPicked(null);
                },
                child: const Text(
                  'حذف انتخاب',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12.5,
                    color: DialogKit.required,
                  ),
                ),
              ),
            ],
          ),
        if (_error != null)
          Text(
            _error!,
            style: const TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12.5,
              color: DialogKit.required,
            ),
          ),
      ],
    );
  }

  Widget _placeholder(BuildContext context) {
    final existing = MediaUrl.resolve(widget.currentUrl);
    return existing != null
        ? Image.network(
            existing,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _emptyBox(context),
          )
        : _emptyBox(context);
  }

  Widget _emptyBox(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(
        _busy
            ? Icons.hourglass_top_rounded
            : Icons.add_photo_alternate_outlined,
        size: 22,
        color: DialogKit.muted,
      ),
      const SizedBox(height: 6),
      Text(
        _busy ? 'در حال خواندن فایل…' : 'انتخاب تصویر از گالری',
        style: const TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 12.5,
          color: DialogKit.labelMuted,
        ),
      ),
    ],
  );
}
