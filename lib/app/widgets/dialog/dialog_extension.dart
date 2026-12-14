// lib/core/widgets/dialog/dialog_extension.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_service.dart';

extension DialogServiceExtension on BuildContext {
  DialogService get dialog => DialogService();

  Future<T?> showConfirmDialog<T>({
    required String title,
    required String message,
    String confirmText = 'تایید',
    String cancelText = 'انصراف',
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    bool isDestructive = false,
  }) {
    return dialog.confirmAction<T>(
      title: title,
      message: message,
      confirmText: confirmText,
      cancelText: cancelText,
      onConfirm: onConfirm,
      onCancel: onCancel,
      isDestructive: isDestructive,
    );
  }

  Future<T?> showDeleteDialog<T>({
    required String title,
    required String message,
    String confirmText = 'حذف',
    String cancelText = 'انصراف',
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
  }) {
    return dialog.confirmDelete<T>(
      title: title,
      message: message,
      confirmText: confirmText,
      cancelText: cancelText,
      onConfirm: onConfirm,
      onCancel: onCancel,
    );
  }

  Future<T?> showSuccessDialog<T>({
    required String title,
    required String message,
    String buttonText = 'متوجه شدم',
    VoidCallback? onPressed,
  }) {
    return dialog.success<T>(
      title: title,
      message: message,
      buttonText: buttonText,
      onPressed: onPressed,
    );
  }

  Future<T?> showErrorDialog<T>({
    required String title,
    required String message,
    String buttonText = 'متوجه شدم',
    VoidCallback? onPressed,
  }) {
    return dialog.error<T>(
      title: title,
      message: message,
      buttonText: buttonText,
      onPressed: onPressed,
    );
  }

  Future<T?> showWarningDialog<T>({
    required String title,
    required String message,
    String confirmText = 'تایید',
    String cancelText = 'انصراف',
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
  }) {
    return dialog.warning<T>(
      title: title,
      message: message,
      confirmText: confirmText,
      cancelText: cancelText,
      onConfirm: onConfirm,
      onCancel: onCancel,
    );
  }

  Future<T?> showInfoDialog<T>({
    required String title,
    required String message,
    String buttonText = 'متوجه شدم',
    VoidCallback? onPressed,
  }) {
    return dialog.info<T>(
      title: title,
      message: message,
      buttonText: buttonText,
      onPressed: onPressed,
    );
  }

  Future<T?> showLoadingDialog<T>({
    required String message,
    bool barrierDismissible = false,
  }) {
    return dialog.loading<T>(
      message: message,
      barrierDismissible: barrierDismissible,
    );
  }

  Future<T?> showCustomDialog<T>({
    required Widget child,
    bool barrierDismissible = true,
    double? maxWidth,
    double? maxHeight,
    EdgeInsets? padding,
    bool useSafeArea = true,
    String? title,
    IconData? icon,
  }) {
    return dialog.custom<T>(
      child: child,
      barrierDismissible: barrierDismissible,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      padding: padding,
      useSafeArea: useSafeArea,
      title: title,
      icon: icon,
    );
  }
}
