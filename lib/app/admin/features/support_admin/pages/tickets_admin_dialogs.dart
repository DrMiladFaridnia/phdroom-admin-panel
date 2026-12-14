// lib/app/pages/customer/support_admin/tickets_admin_dialogs.dart
//
// دیالوگ‌های مدیریت تیکت — روی Shell مشترک ادمین (KitModal):
//   • جزئیات تیکت (مشاهده + تغییر وضعیت + ورود به چت برای پاسخ)
//   • مدیریت دسته‌بندی‌ها (ایجاد/ویرایش/غیرفعال‌سازی — تخت)
// هیچ دیالوگ تازه‌ای برای چت ساخته نمی‌شود؛ «پاسخ دادن» به صفحهٔ چت
// موجود (`private_chat_view.dart`) می‌رود.

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart' show Paged;
import 'package:smart_admin_app/shared/_host/app/models/support/support_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/support/support_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

/// نتیجهٔ دیالوگ جزئیات تیکت.
class TicketActionResult {
  final bool changed;
  final int? openChatTicketId;
  const TicketActionResult({this.changed = false, this.openChatTicketId});
}

// ============================================================
//  جزئیات تیکت
// ============================================================

Future<TicketActionResult?> showTicketDetailsDialog(
  BuildContext context,
  TicketModel ticket, {
  int? centerId,
  int? regionId,
}) {
  final busy = ValueNotifier<bool>(false);
  final status = ValueNotifier<String>(ticket.status);
  final mutated = ValueNotifier<bool>(false);
  final key = GlobalKey<_TicketDetailsState>();

  final customerName = ticket.personName(customerScope: false);
  final subject = ticket.displaySubject;
  return showAdminDialog<TicketActionResult>(
    context,
    title: customerName.isNotEmpty
        ? customerName
        : (subject.isNotEmpty ? subject : 'جزئیات تیکت'),
    subtitle: customerName.isNotEmpty
        ? subject
        : ticket.categoryName.trim(),
    icon: Icons.support_agent_rounded,
    width: 860,
    height: 760,
    body: _TicketDetails(
      key: key,
      ticket: ticket,
      busy: busy,
      status: status,
      mutated: mutated,
      centerId: centerId,
      regionId: regionId,
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(
          TicketActionResult(changed: mutated.value),
        ),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'پاسخ دادن',
        icon: Icons.chat_bubble_outline_rounded,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(
          TicketActionResult(
            changed: mutated.value,
            openChatTicketId: ticket.id,
          ),
        ),
      ),
    ],
  );
}

class _TicketDetails extends StatefulWidget {
  const _TicketDetails({
    super.key,
    required this.ticket,
    required this.busy,
    required this.status,
    required this.mutated,
    this.centerId,
    this.regionId,
  });

  final TicketModel ticket;
  final ValueNotifier<bool> busy;
  final ValueNotifier<String> status;
  final ValueNotifier<bool> mutated;
  final int? centerId;
  final int? regionId;

  @override
  State<_TicketDetails> createState() => _TicketDetailsState();
}

class _TicketDetailsState extends State<_TicketDetails> {
  final SupportService _service = SupportService();

  TicketModel? _detail;
  List<TicketMessageModel> _messages = const [];
  List<TicketStatusHistoryModel> _history = const [];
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
      final results = await Future.wait([
        _service.ticket(widget.ticket.id),
        _service.listMessages(widget.ticket.id),
        _service.listHistory(widget.ticket.id),
      ]);
      if (!mounted) return;
      final detail = results[0] as TicketModel;
      final msgs = (results[1] as Paged<TicketMessageModel>).results;
      final hist = (results[2] as Paged<TicketStatusHistoryModel>).results;
      setState(() {
        _detail = detail;
        _messages = msgs.where((m) => !m.isDeleted).toList();
        _history = hist;
        _loading = false;
      });
      widget.status.value = detail.status;
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _changeStatus(String newStatus) async {
    if (widget.busy.value) return;
    setState(() => widget.busy.value = true);
    try {
      final updated = await _service.changeStatus(widget.ticket.id, newStatus);
      if (!mounted) return;
      setState(() {
        _detail = updated;
        widget.busy.value = false;
        widget.mutated.value = true;
      });
      widget.status.value = updated.status;
      CommerceErrorHandler.showSuccess(context, 'وضعیت تیکت تغییر کرد.');
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() => widget.busy.value = false);
      CommerceErrorHandler.show(context, e);
    }
  }

  Future<void> _reopen() async {
    if (widget.busy.value) return;
    setState(() => widget.busy.value = true);
    try {
      final updated = await _service.reopen(widget.ticket.id);
      if (!mounted) return;
      setState(() {
        _detail = updated;
        widget.busy.value = false;
        widget.mutated.value = true;
      });
      widget.status.value = updated.status;
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() => widget.busy.value = false);
      CommerceErrorHandler.show(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            KitSecondaryButton(label: 'تلاش مجدد', onPressed: _load),
          ],
        ),
      );
    }
    final t = _detail ?? widget.ticket;
    return ListView(
      padding: const EdgeInsets.all(6),
      children: [
        _summary(t),
        const SizedBox(height: 16),
        _statusActions(t),
        const SizedBox(height: 16),
        _infoCard(t),
        const SizedBox(height: 16),
        _messagesCard(),
        const SizedBox(height: 16),
        _historyCard(),
      ],
    );
  }

  Widget _summary(TicketModel t) {
    final palette = context.palette;
    final items = <KitSummaryItem>[
      KitSummaryItem(
        label: 'وضعیت',
        value: t.statusLabel,
        icon: Icons.flag_outlined,
        tint: palette.infoContainer,
        iconBg: palette.info.withValues(alpha: 0.16),
        iconColor: palette.info,
      ),
      KitSummaryItem(
        label: 'گیرنده',
        value: t.recipientLabel,
        icon: Icons.alt_route_rounded,
        tint: palette.warningContainer,
        iconBg: palette.warning.withValues(alpha: 0.16),
        iconColor: palette.warning,
      ),
      KitSummaryItem(
        label: 'دسته‌بندی',
        value: t.categoryName.isEmpty ? '—' : t.categoryName,
        icon: Icons.category_outlined,
        tint: palette.surfaceContainerHigh,
        iconBg: palette.onSurfaceVariant.withValues(alpha: 0.14),
        iconColor: palette.onSurfaceVariant,
      ),
      KitSummaryItem(
        label: 'کاربر',
        value: t.customerLabel.isEmpty ? '—' : t.customerLabel,
        icon: Icons.person_outline_rounded,
        tint: palette.successContainer,
        iconBg: palette.success.withValues(alpha: 0.16),
        iconColor: palette.success,
      ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final int perRow = c.maxWidth >= 680 ? items.length : 2;
        final double w = (c.maxWidth - 12.0 * (perRow - 1)) / perRow;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final item in items)
              SizedBox(width: w, child: KitSummaryCard(item: item)),
          ],
        );
      },
    );
  }

  Widget _statusActions(TicketModel t) {
    final palette = context.palette;
    Widget chip(String label, String statusValue, {Color? accent}) {
      final active = t.status == statusValue;
      final color = accent ?? palette.primary500;
      return Material(
        color: active ? color.withValues(alpha: 0.16) : palette.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: active || widget.busy.value
              ? null
              : () => _changeStatus(statusValue),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 15,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                color: active ? color : palette.onSurface,
              ),
            ),
          ),
        ),
      );
    }

    final actions = <Widget>[
      chip('در حال بررسی', TicketStatuses.inProgress, accent: palette.warning),
      chip('در انتظار پاسخ', TicketStatuses.waiting, accent: palette.purple),
      chip('حل‌شده', TicketStatuses.resolved, accent: palette.success),
      if (!t.isClosed)
        chip('بستن تیکت', TicketStatuses.closed, accent: palette.error),
      if (t.isReopenable)
        Material(
          color: palette.info.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: widget.busy.value ? null : _reopen,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                'بازگشایی',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: palette.info,
                ),
              ),
            ),
          ),
        ),
    ];

    return KitSectionCard(
      icon: Icons.flag_outlined,
      title: 'وضعیت تیکت',
      child: Wrap(spacing: 10, runSpacing: 10, children: actions),
    );
  }

  Widget _infoCard(TicketModel t) {
    return KitSectionCard(
      icon: Icons.description_outlined,
      title: 'اطلاعات تیکت',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitDetailRow(label: 'عنوان', value: KitValueText(t.subject)),
          KitDetailRow(
            label: 'توضیح',
            value: KitValueText(
              t.description.isEmpty ? '—' : t.description,
              maxLines: 6,
            ),
          ),
          KitDetailRow(
            label: 'ایجاد',
            value: KitValueText(CommerceFormat.dateTime(t.createdAt)),
          ),
          KitDetailRow(
            label: 'آخرین تغییر',
            value: KitValueText(CommerceFormat.dateTime(t.updatedAt)),
          ),
          KitDetailRow(
            label: 'بسته‌شدن',
            value: KitValueText(
              t.closedAt == null ? '—' : CommerceFormat.dateTime(t.closedAt),
            ),
            last: true,
          ),
        ],
      ),
    );
  }

  Widget _messagesCard() {
    return KitSectionCard(
      icon: Icons.forum_outlined,
      title: 'گفتگو (${CommerceFormat.qty(_messages.length)})',
      child: _messages.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'هنوز پیامی ثبت نشده است.',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                  color: context.palette.onSurfaceVariant,
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final m in _messages) _messageTile(m),
              ],
            ),
    );
  }

  Widget _messageTile(TicketMessageModel m) {
    final palette = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: m.isInternal
            ? palette.warningContainer
            : palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: m.isInternal
              ? palette.warning.withValues(alpha: 0.4)
              : palette.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  m.senderName.isEmpty ? '—' : m.senderName,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: palette.onSurface,
                  ),
                ),
              ),
              if (m.isInternal)
                Text(
                  'یادداشت داخلی',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: palette.warning,
                  ),
                ),
              const SizedBox(width: 8),
              Text(
                CommerceFormat.dateTime(m.createdAt),
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 11,
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            m.body,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 13,
              height: 1.7,
              color: palette.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _historyCard() {
    final palette = context.palette;
    return KitSectionCard(
      icon: Icons.history_rounded,
      title: 'تاریخچهٔ وضعیت',
      child: _history.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'تاریخچه‌ای ثبت نشده است.',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 15,
                  color: palette.onSurfaceVariant,
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final h in _history)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: palette.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${h.oldStatusDisplay.isEmpty ? '—' : h.oldStatusDisplay}'
                          '  ←  ${h.newStatusDisplay}',
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: palette.onSurface,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          [
                            CommerceFormat.dateTime(h.createdAt),
                            if (h.changedByName.isNotEmpty) h.changedByName,
                            if (h.note.isNotEmpty) h.note,
                          ].join('  •  '),
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 13.5,
                            color: palette.onSurfaceVariant,
                            height: 1.4,
                          ),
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
//  ارسال پیام به توسعه‌دهنده (ست سراسری — فقط سوپریوزر می‌بیند)
// ============================================================

/// دیالوگ ساخت تیکتِ «توسعه‌دهنده» از سمت ادمین. تیکت در دامنهٔ
/// center=-1,region=0 ساخته می‌شود و فقط سوپریوزر آن را می‌بیند/پاسخ می‌دهد.
/// موفق → تیکت ساخته‌شده؛ لغو → null.
Future<TicketModel?> showSendToDeveloperDialog(BuildContext context) {
  final busy = ValueNotifier<bool>(false);
  final key = GlobalKey<_SendDeveloperFormState>();

  return showAdminDialog<TicketModel>(
    context,
    title: 'ارسال پیام به توسعه‌دهنده',
    subtitle: 'عنوان، توضیحات و تصویر الزامی — دامنهٔ سراسری (-1, 0)',
    icon: Icons.code_rounded,
    width: 560,
    height: 560,
    body: _SendDeveloperForm(key: key, busy: busy),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ارسال پیام',
        icon: Icons.send_rounded,
        onPressed: () => key.currentState?.submit(),
      ),
    ],
  );
}

class _SendDeveloperForm extends StatefulWidget {
  const _SendDeveloperForm({super.key, required this.busy});

  final ValueNotifier<bool> busy;

  @override
  State<_SendDeveloperForm> createState() => _SendDeveloperFormState();
}

class _SendDeveloperFormState extends State<_SendDeveloperForm> {
  final SupportService _service = SupportService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _subject = TextEditingController();
  final TextEditingController _desc = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  XFile? _image;
  String _error = '';

  @override
  void dispose() {
    _subject.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final x = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1920,
      );
      if (x == null || !mounted) return;
      setState(() {
        _image = x;
        _error = '';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'انتخاب تصویر انجام نشد.');
    }
  }

  Future<MultipartFile> _imageMultipart(XFile x) async {
    final name = x.name.isNotEmpty ? x.name : 'ticket.jpg';
    final mime = lookupMimeType(name) ?? 'image/jpeg';
    final parts = mime.split('/');
    final mediaType =
        MediaType(parts.first, parts.length > 1 ? parts[1] : 'jpeg');
    if (kIsWeb) {
      return MultipartFile.fromBytes(
        await x.readAsBytes(),
        filename: name,
        contentType: mediaType,
      );
    }
    final path = x.path;
    if (path.isNotEmpty) {
      return MultipartFile.fromFile(
        path,
        filename: name,
        contentType: mediaType,
      );
    }
    return MultipartFile.fromBytes(
      await x.readAsBytes(),
      filename: name,
      contentType: mediaType,
    );
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_image == null) {
      setState(() => _error = 'تصویر الزامی است.');
      return;
    }
    setState(() {
      widget.busy.value = true;
      _error = '';
    });
    try {
      // دامنهٔ توسعه‌دهنده سمت سرور همیشه center=-1, region=0
      final ticket = await _service.createTicket(
        subject: _subject.text.trim(),
        description: _desc.text.trim(),
        recipient: TicketRecipients.developer,
      );
      await _service.sendMediaMessage(
        ticket.id,
        file: await _imageMultipart(_image!),
        mediaType: 'image',
        body: '',
      );
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(ticket);
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        widget.busy.value = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        widget.busy.value = false;
        _error = 'ارسال پیام انجام نشد؛ اتصال اینترنت را بررسی کنید.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(DialogKit.bodyPadding),
        children: [
          const KitFieldLabel('عنوان', required: true),
          const SizedBox(height: 6),
          TextFormField(
            controller: _subject,
            maxLength: 150,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 13,
              color: palette.onSurface,
            ),
            decoration: kitInputDecoration(
              context,
              hintText: 'مثال: خطای ثبت‌نام در مرحلهٔ ۳',
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'عنوان را وارد کنید.' : null,
          ),
          const SizedBox(height: DialogKit.gap),
          const KitFieldLabel('متن توضیحات', required: true),
          const SizedBox(height: 6),
          TextFormField(
            controller: _desc,
            maxLines: 5,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 13,
              color: palette.onSurface,
            ),
            decoration: kitInputDecoration(
              context,
              hintText: 'توضیح کامل مشکل یا درخواست…',
            ),
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return 'توضیحات را وارد کنید.';
              if (t.length < 10) return 'حداقل ۱۰ کاراکتر.';
              return null;
            },
          ),
          const SizedBox(height: DialogKit.gap),
          const KitFieldLabel('تصویر', required: true),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: widget.busy.value ? null : _pickImage,
            icon: Icon(
              _image == null
                  ? Icons.image_outlined
                  : Icons.check_circle_outline_rounded,
              size: 18,
            ),
            label: Text(
              _image == null ? 'انتخاب تصویر *' : 'تصویر انتخاب شد — تعویض',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: context.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              _error,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: palette.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
//  مدیریت دسته‌بندی‌ها (فیلد تخت: name/code/description/is_active)
// ============================================================

Future<bool?> showTicketCategoryDialog(
  BuildContext context, {
  int? centerId,
  int? regionId,
}) {
  final busy = ValueNotifier<bool>(false);
  final showForm = ValueNotifier<bool>(false);
  final mutated = ValueNotifier<bool>(false);
  final key = GlobalKey<_TicketCategoryState>();

  return showAdminDialog<bool>(
    context,
    title: 'دسته‌بندی‌های تیکت',
    subtitle: 'ایجاد، ویرایش و غیرفعال‌سازی دسته‌بندی‌ها',
    icon: Icons.category_outlined,
    width: 760,
    height: 620,
    onClose: () =>
        Navigator.of(context, rootNavigator: true).pop(mutated.value ? true : null),
    body: _TicketCategory(
      key: key,
      busy: busy,
      showForm: showForm,
      mutated: mutated,
      centerId: centerId,
      regionId: regionId,
    ),
    actions: [
      ValueListenableBuilder<bool>(
        valueListenable: showForm,
        builder: (ctx, v, _) => v
            ? KitSecondaryButton(
                label: 'انصراف',
                onPressed: () => key.currentState?.closeForm(),
              )
            : const SizedBox.shrink(),
      ),
      const SizedBox(width: 10),
      ValueListenableBuilder<bool>(
        valueListenable: showForm,
        builder: (ctx, v, _) => AdminPrimaryButton(
          busy: busy,
          label: v ? 'ذخیره' : 'افزودن دسته‌بندی',
          icon: v ? Icons.check_rounded : Icons.add_rounded,
          onPressed: v
              ? () => key.currentState?.save()
              : () => key.currentState?.startCreate(),
        ),
      ),
    ],
  );
}

class _TicketCategory extends StatefulWidget {
  const _TicketCategory({
    super.key,
    required this.busy,
    required this.showForm,
    required this.mutated,
    this.centerId,
    this.regionId,
  });

  final ValueNotifier<bool> busy;
  final ValueNotifier<bool> showForm;
  final ValueNotifier<bool> mutated;
  final int? centerId;
  final int? regionId;

  @override
  State<_TicketCategory> createState() => _TicketCategoryState();
}

class _TicketCategoryState extends State<_TicketCategory> {
  final SupportService _service = SupportService();

  List<TicketCategoryModel> _items = const [];
  bool _loading = true;

  bool get _saving => widget.busy.value;
  set _saving(bool v) => widget.busy.value = v;
  bool get _showForm => widget.showForm.value;
  set _showForm(bool v) => widget.showForm.value = v;

  bool _editing = false;
  int? _editId;
  bool _nameError = false;
  bool _codeError = false;

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _codeCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  bool _isActive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await _service.listCategories(
        centerId: widget.centerId,
        regionId: widget.regionId,
      );
      if (!mounted) return;
      setState(() {
        _items = res.results;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      CommerceErrorHandler.show(context, e);
    }
  }

  void _resetForm() {
    _nameCtrl.clear();
    _codeCtrl.clear();
    _descCtrl.clear();
    _isActive = true;
    _editing = false;
    _editId = null;
    _nameError = false;
    _codeError = false;
  }

  void startCreate() {
    setState(() {
      _resetForm();
      _showForm = true;
    });
  }

  void _edit(TicketCategoryModel c) {
    setState(() {
      _resetForm();
      _editing = true;
      _editId = c.id;
      _nameCtrl.text = c.name;
      _codeCtrl.text = c.code;
      _descCtrl.text = c.description;
      _isActive = c.isActive;
      _showForm = true;
    });
  }

  void closeForm() {
    setState(() {
      _resetForm();
      _showForm = false;
    });
  }

  Future<void> save() async {
    final name = _nameCtrl.text.trim();
    final code = _codeCtrl.text.trim();
    final ok = mounted;
    _nameError = name.isEmpty;
    _codeError = code.isEmpty;
    if (_nameError || _codeError || !ok || _saving) {
      setState(() {});
      return;
    }
    setState(() => _saving = true);
    try {
      if (_editing && _editId != null) {
        await _service.updateCategory(
          _editId!,
          name: name,
          code: code,
          description: _descCtrl.text.trim(),
          isActive: _isActive,
        );
      } else {
        await _service.createCategory(
          name: name,
          code: code,
          description: _descCtrl.text.trim(),
          isActive: _isActive,
          centerId: widget.centerId,
          regionId: widget.regionId,
        );
      }
      if (!mounted) return;
      setState(() {
        _saving = false;
        widget.mutated.value = true;
      });
      CommerceErrorHandler.showSuccess(context, 'دسته‌بندی ذخیره شد.');
      closeForm();
      await _load();
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      CommerceErrorHandler.show(context, e);
    }
  }

  Future<void> _deactivate(TicketCategoryModel c) async {
    final r = await showAdminConfirm(
      context,
      title: 'غیرفعال کردن دسته‌بندی',
      message: 'دسته‌بندی «${c.name}» غیرفعال شود؟',
      confirmLabel: 'غیرفعال کن',
      danger: true,
      icon: Icons.power_settings_new_rounded,
    );
    if (!r.confirmed || !mounted || _saving) return;
    setState(() => _saving = true);
    try {
      await _service.deactivateCategory(c.id);
      if (!mounted) return;
      setState(() {
        _saving = false;
        widget.mutated.value = true;
      });
      await _load();
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      CommerceErrorHandler.show(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final isDesktop = DialogKit.isDesktopShell(context);
    final form = _showForm ? _form() : const SizedBox.shrink();
    final list = _list();
    if (!isDesktop) {
      return ListView(
        padding: const EdgeInsets.symmetric(vertical: 4),
        children: [
          if (_showForm) ...[form, const Divider(height: 24)],
          list,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_showForm) ...[
          SizedBox(width: 300, child: form),
          const VerticalDivider(width: 1),
        ],
        Expanded(child: list),
      ],
    );
  }

  Widget _form() {
    final palette = context.palette;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(DialogKit.bodyPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KitFieldLabel('نام دسته‌بندی', required: true),
          const SizedBox(height: 6),
          TextField(
            controller: _nameCtrl,
            style: TextStyle(fontFamily: DialogKit.font, fontSize: 13, color: palette.onSurface),
            onChanged: (_) {
              if (_nameError) setState(() => _nameError = false);
            },
            decoration: kitInputDecoration(context, hintText: 'مثال: مالی'),
          ),
          if (_nameError) _err('نام دسته‌بندی الزامی است.'),
          const SizedBox(height: DialogKit.gap),
          const KitFieldLabel('کد', required: true),
          const SizedBox(height: 6),
          TextField(
            controller: _codeCtrl,
            style: TextStyle(fontFamily: DialogKit.font, fontSize: 13, color: palette.onSurface),
            onChanged: (_) {
              if (_codeError) setState(() => _codeError = false);
            },
            decoration: kitInputDecoration(context, hintText: 'مثال: FINANCIAL'),
          ),
          if (_codeError) _err('کد دسته‌بندی الزامی است.'),
          const SizedBox(height: DialogKit.gap),
          const KitFieldLabel('توضیح'),
          const SizedBox(height: 6),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            style: TextStyle(fontFamily: DialogKit.font, fontSize: 13, color: palette.onSurface),
            decoration: kitInputDecoration(context, hintText: 'اختیاری'),
          ),
          const SizedBox(height: DialogKit.gap),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'فعال',
              style: TextStyle(fontFamily: DialogKit.font, fontSize: 13, color: palette.onSurface),
            ),
            value: _isActive,
            onChanged: (v) => setState(() => _isActive = v),
          ),
        ],
      ),
    );
  }

  Widget _err(String text) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      text,
      style: TextStyle(
        fontFamily: DialogKit.font,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: context.palette.error,
      ),
    ),
  );

  Widget _list() {
    if (_items.isEmpty) {
      return Center(
        child: Text(
          'دسته‌بندی ثبت نشده است',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 13,
            color: context.palette.onSurfaceVariant,
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(DialogKit.bodyPadding),
      itemCount: _items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final c = _items[i];
        final palette = context.palette;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: palette.surfaceContainerLow,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: palette.outlineVariant),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.name,
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: palette.onSurface,
                      ),
                    ),
                    if (c.code.isNotEmpty)
                      Text(
                        c.code,
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 11,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              CommerceStatusBadge(
                status: c.isActive ? 'ACTIVE' : 'INACTIVE',
              ),
              const SizedBox(width: 6),
              AdminRowActionIcon(
                icon: Icons.edit_outlined,
                tooltip: 'ویرایش',
                onTap: () => _edit(c),
              ),
              const SizedBox(width: 4),
              AdminRowActionIcon(
                icon: Icons.power_settings_new_rounded,
                tooltip: 'غیرفعال کردن',
                isDelete: true,
                enabled: c.isActive,
                onTap: c.isActive ? () => _deactivate(c) : null,
              ),
            ],
          ),
        );
      },
    );
  }
}
