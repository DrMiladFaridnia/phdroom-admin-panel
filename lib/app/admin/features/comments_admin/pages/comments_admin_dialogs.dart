// lib/app/pages/customer/comments_admin/comments_admin_dialogs.dart

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/comments/models/comment/comment_models.dart';
import 'package:smart_admin_app/shared/comments/services/comment/comment_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/app/admin/features/comments/widgets/comment_dialogs.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

String commentModuleLabel(String m) {
  switch (m) {
    case CommentModules.course:
      return 'دوره';
    case CommentModules.news:
      return 'خبر';
    case CommentModules.story:
      return 'استوری';
    default:
      return m;
  }
}

String commentStatusLabel(String s) {
  switch (s) {
    case 'approved':
      return 'تایید شده';
    case 'rejected':
      return 'رد شده';
    case 'pending':
      return 'در انتظار';
    default:
      return s;
  }
}

/// جزئیات نظر + اکشن‌های تایید / رد / پاسخ.
/// `true` یعنی لیست باید رفرش شود.
Future<bool?> showCommentDetailsDialog(
  BuildContext context,
  CommentItem item,
) {
  final busy = ValueNotifier<bool>(false);
  final canApprove = item.status != 'approved';
  final canReject = item.status != 'rejected';

  Future<void> applyStatus(String nextStatus) async {
    busy.value = true;
    final result = await CommentService().setStatus(
      commentId: item.id,
      status: nextStatus,
    );
    busy.value = false;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal(
        (result['message'] as String?) ?? 'وضعیت به‌روز شد',
      );
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop(true);
      }
      return;
    }
    ToastService().showErrorGlobal(
      (result['error'] as String?) ?? 'تغییر وضعیت ناموفق بود',
    );
  }

  Future<void> reply() async {
    final ok = await showCommentComposerDialog(
      context,
      moduleName: item.moduleName,
      targetId: item.targetId,
      parentId: item.id,
      replyToName: item.authorName,
    );
    if (ok == true && context.mounted) {
      Navigator.of(context, rootNavigator: true).pop(true);
    }
  }

  return showAdminDialog<bool>(
    context,
    title: 'جزئیات نظر',
    subtitle: '${commentModuleLabel(item.moduleName)} · ${item.targetLabel}',
    icon: Icons.forum_outlined,
    width: 640,
    height: 560,
    body: ListView(
      padding: const EdgeInsets.all(DialogKit.bodyPadding),
      children: [
        KitSectionCard(
          icon: Icons.info_outline_rounded,
          title: 'اطلاعات',
          child: Column(
            children: [
              KitDetailRow(
                label: 'نویسنده',
                value: KitValueText(item.authorName),
              ),
              KitDetailRow(
                label: 'ماژول',
                value: KitValueText(commentModuleLabel(item.moduleName)),
              ),
              KitDetailRow(
                label: 'عنوان',
                value: KitValueText(item.targetLabel),
              ),
              KitDetailRow(
                label: 'وضعیت',
                value: KitValueText(commentStatusLabel(item.status)),
              ),
              KitDetailRow(
                label: 'تاریخ',
                value: KitValueText(
                  item.createdAt == null
                      ? '—'
                      : DateHelper.toPersianDateShort(item.createdAt!),
                ),
                last: item.parentId == null,
              ),
              if (item.parentId != null)
                KitDetailRow(
                  label: 'نوع',
                  value: const KitValueText('پاسخ به نظر دیگر'),
                  last: true,
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        KitSectionCard(
          icon: Icons.notes_rounded,
          title: 'متن نظر',
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              item.comment,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                height: 1.7,
                fontSize: 13.5,
              ),
            ),
          ),
        ),
      ],
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      if (canReject) ...[
        const SizedBox(width: 10),
        KitSecondaryButton(
          label: 'رد',
          icon: Icons.cancel_outlined,
          foregroundColor: context.error,
          borderColor: context.error.withValues(alpha: 0.35),
          onPressed: () => applyStatus('rejected'),
        ),
      ],
      const SizedBox(width: 10),
      KitSecondaryButton(
        label: 'پاسخ',
        icon: Icons.reply_rounded,
        onPressed: reply,
      ),
      if (canApprove) ...[
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'تایید',
          icon: Icons.check_circle_outline,
          onPressed: () => applyStatus('approved'),
        ),
      ],
    ],
  );
}

Future<bool?> showCommentStatusDialog(
  BuildContext context, {
  required CommentItem item,
  required String nextStatus,
}) {
  final busy = ValueNotifier<bool>(false);
  final label = commentStatusLabel(nextStatus);
  return showAdminDialog<bool>(
    context,
    title: 'تغییر وضعیت نظر',
    subtitle: '${item.targetLabel} → $label',
    icon: Icons.rule_folder_outlined,
    width: 520,
    height: 360,
    body: Padding(
      padding: const EdgeInsets.all(DialogKit.bodyPadding),
      child: Text(
        'آیا وضعیت این نظر به «$label» تغییر کند؟\n\n'
        '${item.comment.length > 180 ? '${item.comment.substring(0, 180)}…' : item.comment}',
        style: const TextStyle(
          fontFamily: DialogKit.font,
          height: 1.7,
          fontSize: 13.5,
        ),
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت وضعیت',
        onPressed: () async {
          busy.value = true;
          final result = await CommentService().setStatus(
            commentId: item.id,
            status: nextStatus,
          );
          busy.value = false;
          if (result['success'] == true) {
            ToastService().showSuccessGlobal(
              (result['message'] as String?) ?? 'وضعیت به‌روز شد',
            );
            if (context.mounted) {
              Navigator.of(context, rootNavigator: true).pop(true);
            }
            return;
          }
          ToastService().showErrorGlobal(
            (result['error'] as String?) ?? 'تغییر وضعیت ناموفق بود',
          );
        },
      ),
    ],
  );
}
