// lib/app/widgets/comments/comment_dialogs.dart
//
// دیالوگ ثبت نظر / پاسخ و پنل فهرست — روی شل مشترک showAdminDialog.
// دکمه‌ها فقط در footer شل هستند (نه داخل body) تا چیدمان به‌هم نریزد.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/comments/services/comment/comment_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/comments/widgets/comment_section.dart';

/// دیالوگ ثبت نظر یا پاسخ.
Future<bool?> showCommentComposerDialog(
  BuildContext context, {
  required String moduleName,
  required int targetId,
  int? parentId,
  String? replyToName,
  CommentService? service,
}) {
  final title = parentId == null ? 'ثبت نظر' : 'پاسخ به نظر';
  final subtitle = parentId == null
      ? 'نظر شما پس از تایید مدیر نمایش داده می‌شود.'
      : 'پاسخ به ${replyToName ?? 'کاربر'} — پس از تایید نمایش داده می‌شود.';

  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_CommentComposerBodyState>();

  return showAdminDialog<bool>(
    context,
    title: title,
    subtitle: subtitle,
    icon: Icons.mode_comment_outlined,
    width: 560,
    height: 420,
    body: _CommentComposerBody(
      key: formKey,
      moduleName: moduleName,
      targetId: targetId,
      parentId: parentId,
      service: service ?? CommentService(),
      busy: busy,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ارسال نظر',
        icon: Icons.send_rounded,
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _CommentComposerBody extends StatefulWidget {
  const _CommentComposerBody({
    super.key,
    required this.moduleName,
    required this.targetId,
    required this.service,
    required this.busy,
    this.parentId,
  });

  final String moduleName;
  final int targetId;
  final int? parentId;
  final CommentService service;
  final ValueNotifier<bool> busy;

  @override
  State<_CommentComposerBody> createState() => _CommentComposerBodyState();
}

class _CommentComposerBodyState extends State<_CommentComposerBody> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final text = _controller.text.trim();
    if (text.length < 2) {
      setState(() => _error = 'متن نظر را کامل‌تر بنویسید.');
      return;
    }
    widget.busy.value = true;
    setState(() => _error = null);
    final result = await widget.service.create(
      moduleName: widget.moduleName,
      targetId: widget.targetId,
      comment: text,
      parentId: widget.parentId,
    );
    widget.busy.value = false;
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal(
        (result['message'] as String?) ??
            'نظر شما ثبت شد و پس از تایید نمایش داده می‌شود',
      );
      Navigator.of(context, rootNavigator: true).pop(true);
      return;
    }
    setState(
      () => _error = (result['error'] as String?) ?? 'ثبت نظر ناموفق بود',
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(DialogKit.bodyPadding),
      child: KitTextField(
        controller: _controller,
        label: 'متن نظر',
        required: true,
        maxLines: 6,
        hint: 'نظر خود را بنویسید…',
        errorText: _error,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
      ),
    );
  }
}

/// پنل فهرست نظرات + دکمه ثبت (برای خبر).
Future<void> showCommentsPanelDialog(
  BuildContext context, {
  required String moduleName,
  required int targetId,
  String title = 'نظرات',
  CommentService? service,
}) {
  return showAdminDialog<void>(
    context,
    title: title,
    subtitle: 'فقط نظرات تاییدشده نمایش داده می‌شوند.',
    icon: Icons.forum_outlined,
    width: 720,
    height: 680,
    body: CommentPanelBody(
      moduleName: moduleName,
      targetId: targetId,
      service: service ?? CommentService(),
      embeddedInDialog: true,
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

/// بدنهٔ قابل‌استفاده در دیالوگ یا داخل صفحه.
class CommentPanelBody extends StatefulWidget {
  const CommentPanelBody({
    super.key,
    required this.moduleName,
    required this.targetId,
    this.service,
    this.embeddedInDialog = false,
    this.showComposerButton = true,
  });

  final String moduleName;
  final int targetId;
  final CommentService? service;
  final bool embeddedInDialog;
  final bool showComposerButton;

  @override
  State<CommentPanelBody> createState() => CommentPanelBodyState();
}

class CommentPanelBodyState extends State<CommentPanelBody> {
  @override
  Widget build(BuildContext context) {
    // پنل قدیمی هم دیگر دیالوگ تو در تو ندارد — همان CommentSection اینلاین
    return CommentSection(
      moduleName: widget.moduleName,
      targetId: widget.targetId,
      service: widget.service,
      title: 'نظرات',
      compact: true,
    );
  }
}
