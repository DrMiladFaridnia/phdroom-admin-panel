// lib/app/pages/customer/support_common.dart
//
// اشتراک منطق و دیالوگ «ثبت تیکت» بین نمای اپ و دسکتاپ پشتیبانی.

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http_parser/http_parser.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static_content.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/support/support_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/static_content_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart'
    show CommerceApiException;
import 'package:smart_admin_app/shared/_host/app/services/services/support/support_service.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

const String kSupportFont = 'Vazirmatn';

TextStyle supportTs(
  double size,
  FontWeight w,
  Color c, {
  double? height,
}) =>
    TextStyle(
      fontFamily: kSupportFont,
      fontSize: size,
      fontWeight: w,
      color: c,
      height: height,
    );

/// رقم فارسی صریح (۰–۹) برای بج‌ها و فیلترها — بدون وابستگی به رندر فونت.
String supportFaNum(num value) {
  const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  final raw = NumberHelper.toPersian(value);
  final buf = StringBuffer();
  for (final ch in raw.split('')) {
    final d = int.tryParse(ch);
    if (d != null && d >= 0 && d <= 9) {
      buf.write(fa[d]);
      continue;
    }
    // اگر از قبل فارسی بود
    final already = '۰۱۲۳۴۵۶۷۸۹'.indexOf(ch);
    buf.write(already >= 0 ? fa[already] : ch);
  }
  return buf.toString();
}

String supportRelFa(DateTime? dt) {
  if (dt == null) return '';
  final diff = DateTime.now().toUtc().difference(dt.toUtc());
  if (diff.inMinutes < 1) return 'همین الان';
  if (diff.inMinutes < 60) return '${supportFaNum(diff.inMinutes)} دقیقه پیش';
  if (diff.inHours < 24) return '${supportFaNum(diff.inHours)} ساعت پیش';
  if (diff.inDays < 7) return '${supportFaNum(diff.inDays)} روز پیش';
  return '${supportFaNum(diff.inDays ~/ 7)} هفته پیش';
}

List<BoxShadow> supportSoftShadow(
  BuildContext context, {
  double blur = 24,
  double y = 8,
}) =>
    [
      BoxShadow(
        color: context.cardShadowColor,
        blurRadius: blur,
        offset: Offset(0, y),
      ),
    ];

// ── Quick access ────────────────────────────────────────────

class SupportQuickItem {
  const SupportQuickItem({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.bg,
    required this.border,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final Color bg;
  final Color border;
  final VoidCallback onTap;
}

List<SupportQuickItem> buildSupportQuickAccess({
  required BuildContext context,
  required Set<String> caseRecipients,
  required VoidCallback onNewTicket,
  required VoidCallback onGuide,
  required VoidCallback onFaq,
  required ValueChanged<String> onCaseRecipient,
}) {
  final items = <SupportQuickItem>[
    SupportQuickItem(
      icon: IconsaxPlusLinear.ticket_2,
      label: 'ثبت تیکت جدید',
      subtitle: 'ارسال درخواست و دریافت پاسخ',
      color: context.info,
      bg: context.infoContainer,
      border: context.info.withValues(alpha: 0.3),
      onTap: onNewTicket,
    ),
  ];
  if (caseRecipients.contains(TicketRecipients.mediator)) {
    items.add(
      SupportQuickItem(
        icon: IconsaxPlusLinear.profile_2user,
        label: 'گفتگو با واسط',
        subtitle: 'گفت‌وگوی مستقیم با واسط پرونده',
        color: context.teal,
        bg: context.tealContainer,
        border: context.teal.withValues(alpha: 0.3),
        onTap: () => onCaseRecipient(TicketRecipients.mediator),
      ),
    );
  }
  if (caseRecipients.contains(TicketRecipients.counselor)) {
    items.add(
      SupportQuickItem(
        icon: IconsaxPlusLinear.message_question,
        label: 'گفتگو با مشاور',
        subtitle: 'گفت‌وگوی مستقیم با مشاور پرونده',
        color: context.feat,
        bg: context.featContainer,
        border: context.feat.withValues(alpha: 0.3),
        onTap: () => onCaseRecipient(TicketRecipients.counselor),
      ),
    );
  }
  items.addAll([
    SupportQuickItem(
      icon: IconsaxPlusLinear.document_text,
      label: 'راهنمای کاربر',
      subtitle: 'آموزش گام‌به‌گام استفاده از سامانه',
      color: context.warning,
      bg: context.warningContainer,
      border: context.warning.withValues(alpha: 0.3),
      onTap: onGuide,
    ),
    SupportQuickItem(
      icon: IconsaxPlusLinear.book_1,
      label: 'سؤالات متداول',
      subtitle: 'پاسخ پرتکرارترین سوالات',
      color: context.waiting,
      bg: context.waitingContainer,
      border: context.waiting.withValues(alpha: 0.3),
      onTap: onFaq,
    ),
  ]);
  return items;
}

// ── Ticket status / list helpers ────────────────────────────

class SupportStatusChip {
  const SupportStatusChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color bg;
}

class SupportTicketsVm {
  const SupportTicketsVm({
    required this.tickets,
    required this.total,
    required this.loading,
    required this.error,
    required this.showAll,
    required this.onRetry,
    required this.onOpen,
    required this.onToggleAll,
  });

  final List<TicketModel> tickets;
  final int total;
  final bool loading;
  final String? error;
  final bool showAll;
  final VoidCallback onRetry;
  final ValueChanged<TicketModel> onOpen;
  final VoidCallback onToggleAll;

  int countBy(String status) =>
      tickets.where((t) => t.status == status).length;

  List<SupportStatusChip> statuses(BuildContext context) => [
        SupportStatusChip(
          icon: Icons.confirmation_number_outlined,
          label: 'همه تیکت‌ها',
          value: loading ? '—' : supportFaNum(total),
          color: context.primary,
          bg: context.accentContainer,
        ),
        SupportStatusChip(
          icon: Icons.visibility_outlined,
          label: 'در حال بررسی',
          value: loading
              ? '—'
              : supportFaNum(countBy(TicketStatuses.inProgress)),
          color: context.info,
          bg: context.infoContainer,
        ),
        SupportStatusChip(
          icon: Icons.schedule_rounded,
          label: 'در انتظار پاسخ',
          value:
              loading ? '—' : supportFaNum(countBy(TicketStatuses.waiting)),
          color: context.warning,
          bg: context.warningContainer,
        ),
        SupportStatusChip(
          icon: Icons.check_circle_outline_rounded,
          label: 'تکمیل شده',
          value: loading
              ? '—'
              : supportFaNum(
                  countBy(TicketStatuses.resolved) +
                      countBy(TicketStatuses.closed),
                ),
          color: context.onSurfaceVariant,
          bg: context.surfaceContainerLow,
        ),
      ];
}

class SupportTicketBadge {
  const SupportTicketBadge(this.label, this.bg, this.fg);
  final String label;
  final Color bg;
  final Color fg;
}

SupportTicketBadge supportBadgeFor(BuildContext context, TicketModel t) =>
    switch (t.status) {
      TicketStatuses.waiting => SupportTicketBadge(
          t.statusLabel,
          context.warningContainer,
          context.warning,
        ),
      TicketStatuses.resolved => SupportTicketBadge(
          t.statusLabel,
          context.accentContainer,
          context.primary,
        ),
      TicketStatuses.closed => SupportTicketBadge(
          t.statusLabel,
          context.surfaceContainerLow,
          context.onSurfaceVariant,
        ),
      _ => SupportTicketBadge(
          t.statusLabel,
          context.infoContainer,
          context.info,
        ),
    };

// ── Contact channels ────────────────────────────────────────

class SupportContactItem {
  const SupportContactItem({
    required this.icon,
    required this.title,
    required this.value,
    required this.note,
    required this.color,
    required this.bg,
    this.customGlyph = false,
  });

  final IconData icon;
  final String title;
  final String value;
  final String note;
  final Color color;
  final Color bg;
  final bool customGlyph;
}

const List<IconData> _extraChannelIcons = [
  IconsaxPlusLinear.sms,
  IconsaxPlusLinear.global,
  Icons.mail_outline_rounded,
  Icons.location_on_outlined,
  Icons.schedule_outlined,
];

({Color color, Color bg}) _extraChannelColors(BuildContext context, int i) =>
    switch (i % 3) {
      0 => (color: context.info, bg: context.infoContainer),
      1 => (color: context.waiting, bg: context.waitingContainer),
      _ => (color: context.warning, bg: context.warningContainer),
    };

SupportContactItem _overrideContact(
  SupportContactItem it,
  List<String>? row,
) {
  if (row == null) return it;
  return SupportContactItem(
    icon: it.icon,
    title: it.title,
    value: row.length > 1 && row[1].isNotEmpty ? row[1] : it.value,
    note: row.length > 2 && row[2].isNotEmpty ? row[2] : it.note,
    color: it.color,
    bg: it.bg,
    customGlyph: it.customGlyph,
  );
}

List<SupportContactItem> supportContactItems(BuildContext context) {
  final items = <SupportContactItem>[
    SupportContactItem(
      icon: Icons.telegram,
      title: 'تلگرام',
      value: '@matching_support',
      note: 'پاسخگویی در ۲۴ ساعت',
      color: context.error,
      bg: context.errorContainer,
    ),
    SupportContactItem(
      icon: Icons.message_outlined,
      title: 'واتساپ',
      value: '۰۹۱۷ ۱۲۳ ۴۵۶۷',
      note: 'پاسخگویی در ۲۴ ساعت',
      color: context.info,
      bg: context.infoContainer,
      customGlyph: true,
    ),
    SupportContactItem(
      icon: IconsaxPlusLinear.call,
      title: 'تماس تلفنی',
      value: '۰۷۱-۳۶۲۸۹۰۰۰',
      note: '۸ تا ۲۰',
      color: context.waiting,
      bg: context.waitingContainer,
    ),
  ];

  final post = Provider.of<StaticContentProvider>(
    context,
  ).content(StaticContentKeys.contactInfo);
  final rows = staticPipeRows(post?.body);
  if (rows.isEmpty) return items;

  final byLabel = <String, List<String>>{
    for (final r in rows)
      if (r.isNotEmpty) r.first: r,
  };
  final merged = <SupportContactItem>[
    for (final it in items) _overrideContact(it, byLabel[it.title]),
  ];

  var extraIndex = 0;
  for (final r in rows) {
    final title = r.isNotEmpty ? r.first.trim() : '';
    if (title.isEmpty) continue;
    if (items.any((it) => it.title.trim() == title)) continue;
    final colors = _extraChannelColors(context, extraIndex);
    merged.add(
      SupportContactItem(
        icon: _extraChannelIcons[extraIndex % _extraChannelIcons.length],
        title: title,
        value: r.length > 1 ? r[1] : '',
        note: r.length > 2 ? r[2] : '',
        color: colors.color,
        bg: colors.bg,
      ),
    );
    extraIndex++;
  }
  return merged;
}

Widget supportChannelGlyph(SupportContactItem item, {double size = 22}) {
  if (item.customGlyph) {
    return Icon(Icons.chat, size: size, color: item.color);
  }
  return Icon(item.icon, size: size, color: item.color);
}

// ── FAQ ─────────────────────────────────────────────────────

class SupportFaqItem {
  const SupportFaqItem(this.question, this.answer);
  final String question;
  final String answer;
}

const List<SupportFaqItem> kSupportFaqFallback = [
  SupportFaqItem(
    'چگونه می‌توانم یک جلسه مشاوره جدید ثبت کنم؟',
    'برای ثبت جلسه مشاوره، از مسیر «داشبورد» وارد بخش جلسات شوید و روی گزینه «ثبت جلسه جدید» بزنید. سپس تاریخ و ساعت موردنظر خود را انتخاب کنید.',
  ),
  SupportFaqItem(
    'چگونه گزارش عملکرد مرکز را دریافت کنم؟',
    'برای دریافت گزارش عملکرد، از منوی «گزارش‌ها» گزینه «گزارش عملکرد مرکز» را انتخاب کنید. خروجی به‌صورت آنی و قابل دانلود تهیه می‌شود.',
  ),
  SupportFaqItem(
    'روش‌های پرداخت اشتراک چگونه است؟',
    'پرداخت اشتراک از طریق درگاه‌های امن بانکی، کیف پول داخلی و کارت‌های عضو شتاب امکان‌پذیر است. فاکتور به‌صورت خودکار صادر می‌شود.',
  ),
];

List<SupportFaqItem> supportFaqItems(BuildContext context) {
  final cmsFaqs = Provider.of<StaticContentProvider>(context)
      .categoryContentByPath(const [
    StaticContentCategories.root,
    StaticContentCategories.faq,
    StaticContentCategories.faqGeneral,
  ]);
  if (cmsFaqs.isEmpty) return kSupportFaqFallback;
  return [
    for (final p in cmsFaqs)
      SupportFaqItem(
        p.title.trim(),
        staticPlainText(p.body, fallback: p.summary ?? ''),
      ),
  ];
}

String supportIntroText(BuildContext context) {
  try {
    final provider = Provider.of<StaticContentProvider>(context);
    return staticPlainText(
      provider.content(StaticContentKeys.supportIntro)?.body,
    );
  } catch (_) {
    return '';
  }
}

// ── New ticket dialog ───────────────────────────────────────

class _RecipientOption {
  const _RecipientOption(this.value, this.label, this.icon, this.hint);

  final String value;
  final String label;
  final IconData icon;
  final String hint;
}

const List<_RecipientOption> _kRecipientOptions = <_RecipientOption>[
  _RecipientOption(
    TicketRecipients.support,
    'پشتیبانی',
    IconsaxPlusLinear.headphones,
    'درخواست عمومی همان مرکز؛ با دسته‌بندی ارسال می‌شود.',
  ),
  _RecipientOption(
    TicketRecipients.mediator,
    'واسط',
    IconsaxPlusLinear.profile_2user,
    'گفتگوی خصوصی و محرمانه با واسط پرونده؛ فقط شما و واسط می‌بینید.',
  ),
  _RecipientOption(
    TicketRecipients.counselor,
    'مشاور',
    IconsaxPlusLinear.message_question,
    'گفتگوی خصوصی و محرمانه با مشاور پرونده؛ فقط شما و مشاور می‌بینید.',
  ),
  _RecipientOption(
    TicketRecipients.developer,
    'توسعه‌دهنده',
    IconsaxPlusLinear.code,
    'گزارش باگ یا درخواست فنی؛ فقط تیم ارشد آن را می‌خواند.',
  ),
];

class SupportNewTicketDialog extends StatefulWidget {
  const SupportNewTicketDialog({
    super.key,
    required this.service,
    required this.categories,
    this.initialRecipient = TicketRecipients.support,
    this.availableRecipients = const {},
    this.isStaff = false,
    this.developerOnly = false,
    this.centerId,
    this.regionId,
  });

  final SupportService service;
  final List<TicketCategoryModel> categories;
  final String initialRecipient;
  final Set<String> availableRecipients;

  /// کارمند/ادمین در مسیر معمولی؛ متقاضی: دسته+توضیح.
  final bool isStaff;

  /// ادمین از صفحهٔ چت: فقط فرم توسعه‌دهنده (عنوان+توضیح+تصویر اجباری).
  final bool developerOnly;

  /// دامنهٔ ایجاد برای مسیرهای غیرتوسعه‌دهنده (توسعه‌دهنده همیشه -1/0 سمت سرور).
  final int? centerId;
  final int? regionId;

  @override
  State<SupportNewTicketDialog> createState() => _SupportNewTicketDialogState();
}

class _SupportNewTicketDialogState extends State<SupportNewTicketDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _subject = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  late String _recipient = _resolveInitialRecipient();
  int? _categoryId;
  XFile? _image;
  bool _busy = false;
  String? _error;

  String _resolveInitialRecipient() {
    if (widget.developerOnly) return TicketRecipients.developer;
    final initial = widget.initialRecipient;
    if (initial == TicketRecipients.support ||
        initial == TicketRecipients.developer) {
      return initial;
    }
    if (widget.availableRecipients.contains(initial)) return initial;
    return TicketRecipients.support;
  }

  @override
  void dispose() {
    _subject.dispose();
    _description.dispose();
    super.dispose();
  }

  bool get _isStaff {
    if (widget.isStaff) return true;
    try {
      return context.read<AuthProvider>().isStaff;
    } catch (_) {
      return false;
    }
  }

  List<_RecipientOption> get _options {
    if (widget.developerOnly) {
      return [
        _kRecipientOptions
            .firstWhere((o) => o.value == TicketRecipients.developer),
      ];
    }
    final out = <_RecipientOption>[
      _kRecipientOptions.firstWhere((o) => o.value == TicketRecipients.support),
      _kRecipientOptions
          .firstWhere((o) => o.value == TicketRecipients.developer),
    ];
    // چت خصوصی فقط برای متقاضیِ دارای پرونده (واسط/مشاور ارجاع‌شده).
    if (!_isStaff) {
      for (final o in _kRecipientOptions) {
        if (widget.availableRecipients.contains(o.value)) out.add(o);
      }
    }
    return out;
  }

  _RecipientOption get _option =>
      _options.firstWhere((o) => o.value == _recipient, orElse: () => _options.first);

  bool get _isSupport => _recipient == TicketRecipients.support;
  bool get _isDeveloper => _recipient == TicketRecipients.developer;
  bool get _isPrivate =>
      _recipient == TicketRecipients.mediator ||
      _recipient == TicketRecipients.counselor;

  Future<void> _pick(String value) async {
    if (_busy) return;
    if (value == TicketRecipients.mediator ||
        value == TicketRecipients.counselor) {
      await _openPrivate(value);
      return;
    }
    setState(() {
      _recipient = value;
      _error = null;
      if (!_isDeveloper) _image = null;
    });
  }

  Future<void> _openPrivate(String recipient) async {
    setState(() {
      _busy = true;
      _error = null;
      _recipient = recipient;
    });
    try {
      final label = TicketRecipients.fa(recipient);
      final ticket = await widget.service.createTicket(
        subject: 'گفتگو با $label',
        description: '',
        recipient: recipient,
        centerId: widget.centerId,
        regionId: widget.regionId,
      );
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(ticket);
      }
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'ورود به گفتگو انجام نشد؛ اتصال را بررسی کنید.';
      });
    }
  }

  bool get _hasCategories => widget.categories.isNotEmpty;

  String _buildSubject() {
    if (_isSupport && !_isStaff) {
      if (_hasCategories) {
        final cat =
            widget.categories.where((c) => c.id == _categoryId).toList();
        if (cat.isNotEmpty) return 'درخواست ${cat.first.name}';
      }
      final manual = _subject.text.trim();
      if (manual.length >= 3) return manual;
      final desc = _description.text.trim();
      if (desc.length >= 3) {
        return desc.length > 40 ? '${desc.substring(0, 40)}…' : desc;
      }
      return 'درخواست پشتیبانی';
    }
    return _subject.text.trim();
  }

  Future<MultipartFile?> _imageMultipart() async {
    final x = _image;
    if (x == null) return null;
    final name = x.name.isNotEmpty ? x.name : 'ticket.jpg';
    final mime = lookupMimeType(name) ?? 'image/jpeg';
    final parts = mime.split('/');
    final mediaType = MediaType(parts.first, parts.length > 1 ? parts[1] : 'jpeg');
    if (kIsWeb) {
      return MultipartFile.fromBytes(
        await x.readAsBytes(),
        filename: name,
        contentType: mediaType,
      );
    }
    final path = x.path;
    if (path.isNotEmpty) {
      return MultipartFile.fromFile(path, filename: name, contentType: mediaType);
    }
    return MultipartFile.fromBytes(
      await x.readAsBytes(),
      filename: name,
      contentType: mediaType,
    );
  }

  Future<void> _pickImage() async {
    try {
      final x = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1920,
      );
      if (x == null || !mounted) return;
      setState(() => _image = x);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'انتخاب تصویر انجام نشد.');
    }
  }

  Future<void> _submit() async {
    if (_isPrivate) {
      await _openPrivate(_recipient);
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_isDeveloper && _image == null) {
      setState(() => _error = 'تصویر الزامی است.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // توسعه‌دهنده: دامنه سمت سرور همیشه (-1, 0)؛ بقیه از مرکز/منطقهٔ فعلی.
      final ticket = await widget.service.createTicket(
        subject: _buildSubject(),
        description: _description.text.trim(),
        // دسته فقط وقتی لیست دسته موجود و انتخاب شده؛ وگرنه null و بدون ارور.
        categoryId: _isSupport && !_isStaff && _hasCategories
            ? _categoryId
            : null,
        recipient: _recipient,
        centerId: _isDeveloper ? null : widget.centerId,
        regionId: _isDeveloper ? null : widget.regionId,
      );
      if (_isDeveloper) {
        final file = await _imageMultipart();
        if (file == null) {
          throw StateError('image required');
        }
        await widget.service.sendMediaMessage(
          ticket.id,
          file: file,
          mediaType: 'image',
          body: '',
        );
      }
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(ticket);
      }
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'ارسال تیکت انجام نشد؛ اتصال اینترنت را بررسی کنید.';
      });
    }
  }

  OutlineInputBorder _outline(BuildContext context, {bool focused = false}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(MDialogs.tileRadius),
        borderSide: BorderSide(
          color: focused ? context.primary : context.outlineVariant,
          width: focused ? 1.4 : 1,
        ),
      );

  InputDecoration _dec(BuildContext context, String hint) => InputDecoration(
        hintText: hint,
        hintStyle: MDialogs.text(
          MDialogs.labelSize,
          FontWeight.w400,
          context.onSurfaceVariant,
        ),
        filled: true,
        fillColor: context.inputBackground,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: _outline(context),
        enabledBorder: _outline(context),
        focusedBorder: _outline(context, focused: true),
      );

  @override
  Widget build(BuildContext context) {
    final options = _options;
    final privateHint = _isPrivate
        ? 'با انتخاب واسط یا مشاور مستقیم وارد گفتگو می‌شوید.'
        : _option.hint;
    final hidePicker = widget.developerOnly;
    return MobileDialogSheet(
      headerIcon: hidePicker
          ? IconsaxPlusLinear.code
          : IconsaxPlusLinear.ticket_2,
      title: hidePicker ? 'ارسال به توسعه‌دهنده' : 'ثبت تیکت جدید',
      subtitle: hidePicker
          ? 'عنوان، توضیحات و تصویر الزامی است؛ فقط تیم ارشد می‌بیند.'
          : 'گیرنده را انتخاب کنید؛ فرم بر اساس همان مسیر پر می‌شود.',
      onClose: _busy
          ? null
          : () => Navigator.of(context, rootNavigator: true).pop(),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!hidePicker) ...[
                Text('گیرندهٔ پیام', style: MDialogs.sectionTitle),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (int i = 0; i < options.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _RecipientTile(
                          option: options[i],
                          selected: _recipient == options[i].value,
                          onTap: _busy
                              ? null
                              : () => _pick(options[i].value),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  privateHint,
                  style: MDialogs.text(
                    MDialogs.microSize,
                    FontWeight.w400,
                    context.onSurfaceVariant,
                    height: 1.7,
                  ),
                ),
              ],
              if (!_isPrivate) ...[
                if (!hidePicker) const SizedBox(height: MDialogs.blockGap),
                // عنوان: مسیر توسعه‌دهنده (و ادمینِ developerOnly)
                if (_isDeveloper) ...[
                  TextFormField(
                    controller: _subject,
                    maxLength: 150,
                    style: MDialogs.text(
                      MDialogs.bodySize,
                      FontWeight.w500,
                      context.onSurface,
                      height: 1.6,
                    ),
                    decoration: _dec(context, 'عنوان *'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'عنوان را وارد کنید.'
                        : null,
                  ),
                  const SizedBox(height: 10),
                ],
                if (_isSupport && !_isStaff) ...[
                  if (_hasCategories) ...[
                    DropdownButtonFormField<int?>(
                      initialValue: _categoryId,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(MDialogs.tileRadius),
                      style: MDialogs.text(
                        MDialogs.bodySize,
                        FontWeight.w500,
                        context.onSurface,
                        height: 1.6,
                      ),
                      dropdownColor: context.dialogBackground,
                      decoration: _dec(context, 'دسته‌بندی *'),
                      hint: Text(
                        'دسته‌بندی *',
                        style: MDialogs.text(
                          13.5,
                          FontWeight.w400,
                          context.onSurfaceVariant,
                        ),
                      ),
                      items: [
                        for (final c in widget.categories)
                          DropdownMenuItem<int?>(
                            value: c.id,
                            child: Text(
                              c.name,
                              style: MDialogs.text(
                                MDialogs.bodySize,
                                FontWeight.w500,
                                context.onSurface,
                              ),
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => _categoryId = v),
                      validator: (v) =>
                          v == null ? 'دسته‌بندی را انتخاب کنید.' : null,
                    ),
                    const SizedBox(height: 10),
                  ] else ...[
                    TextFormField(
                      controller: _subject,
                      maxLength: 150,
                      style: MDialogs.text(
                        MDialogs.bodySize,
                        FontWeight.w500,
                        context.onSurface,
                        height: 1.6,
                      ),
                      decoration: _dec(context, 'عنوان *'),
                      validator: (v) {
                        final t = (v ?? '').trim();
                        if (t.isEmpty) return 'عنوان را وارد کنید.';
                        if (t.length < 3) return 'عنوان حداقل ۳ کاراکتر.';
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
                TextFormField(
                  controller: _description,
                  maxLines: 4,
                  style: MDialogs.text(
                    MDialogs.bodySize,
                    FontWeight.w500,
                    context.onSurface,
                    height: 1.6,
                  ),
                  decoration: _dec(
                    context,
                    _isDeveloper ? 'متن توضیحات *' : 'توضیحات *',
                  ),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return 'توضیحات را وارد کنید.';
                    if (t.length < 10) return 'حداقل ۱۰ کاراکتر.';
                    return null;
                  },
                ),
                if (_isDeveloper) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _pickImage,
                    icon: Icon(
                      _image == null
                          ? IconsaxPlusLinear.gallery
                          : IconsaxPlusLinear.tick_circle,
                      size: 18,
                    ),
                    label: Text(
                      _image == null
                          ? 'افزودن تصویر *'
                          : 'تصویر انتخاب شد — تعویض',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.primary,
                      side: BorderSide(
                        color: _image == null
                            ? context.error.withValues(alpha: 0.55)
                            : context.outlineVariant,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(MDialogs.tileRadius),
                      ),
                    ),
                  ),
                ],
              ],
              if (_error != null) ...[
                const SizedBox(height: MDialogs.innerGap),
                MDialogAlert(
                  text: _error!,
                  icon: Icons.error_outline_rounded,
                  background: context.errorContainer,
                  borderColor: context.error.withValues(alpha: 0.3),
                  textColor: context.error,
                  iconColor: context.error,
                ),
              ],
              if (!_isPrivate) ...[
                const SizedBox(height: MDialogs.blockGap),
                MDialogPrimaryButton(
                  label: _busy
                      ? 'در حال ارسال…'
                      : (hidePicker || _isDeveloper
                          ? 'ارسال به توسعه‌دهنده'
                          : 'ارسال تیکت'),
                  icon: hidePicker || _isDeveloper
                      ? IconsaxPlusLinear.code
                      : IconsaxPlusLinear.ticket_2,
                  onPressed: _busy ? null : _submit,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RecipientTile extends StatelessWidget {
  const _RecipientTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _RecipientOption option;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? context.primaryContainer : context.inputBackground,
          borderRadius: BorderRadius.circular(MDialogs.tileRadius),
          border: Border.all(
            color: selected
                ? context.primary.withValues(alpha: 0.45)
                : context.outlineVariant,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              option.icon,
              size: 20,
              color: selected ? context.primary : context.onSurfaceVariant,
            ),
            const SizedBox(height: 6),
            Text(
              option.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MDialogs.text(
                MDialogs.microSize,
                selected ? FontWeight.w700 : FontWeight.w500,
                selected ? context.onSurface : context.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// دیالوگ ایجاد تیکت برای بیرون از صفحه پشتیبانی (داشبورد، پرونده و …).
Future<TicketModel?> showSupportTicketDialog(
  BuildContext context, {
  String recipient = TicketRecipients.support,
}) async {
  final service = SupportService();
  var available = const <String>{};
  final categories = <TicketCategoryModel>[];
  var isStaff = false;
  try {
    isStaff = context.read<AuthProvider>().isStaff;
  } catch (_) {}
  if (!isStaff) {
    try {
      available = await service.caseRecipientOptions();
    } catch (_) {}
  }
  if (recipient == TicketRecipients.support && !isStaff) {
    try {
      categories.addAll((await service.listCategories()).results);
    } catch (_) {}
  } else if (recipient == TicketRecipients.support) {
    try {
      categories.addAll((await service.listCategories()).results);
    } catch (_) {}
  }
  if (!context.mounted) return null;
  // چت خصوصی: مستقیم بدون فرم فیلد
  if (recipient == TicketRecipients.mediator ||
      recipient == TicketRecipients.counselor) {
    try {
      final label = TicketRecipients.fa(recipient);
      return await service.createTicket(
        subject: 'گفتگو با $label',
        description: '',
        recipient: recipient,
      );
    } catch (_) {
      return null;
    }
  }
  return showMobileDialog<TicketModel>(
    context,
    SupportNewTicketDialog(
      service: service,
      categories: categories,
      initialRecipient: recipient,
      availableRecipients: available,
      isStaff: isStaff,
    ),
  );
}
