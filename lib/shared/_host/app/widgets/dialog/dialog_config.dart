// lib/core/widgets/dialog/dialog_config.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_types.dart';

class DialogConfig {
  final DialogType type;
  final String title;
  final String? subtitle;
  final String? message;
  final String? confirmText;
  final String? cancelText;
  final String? buttonText;
  final bool isSingleButton;
  final bool isDestructive;
  final bool isPrimary;
  final bool showCloseButton;
  final bool showDivider;
  final double? maxWidth;
  final double? maxHeight;
  final EdgeInsets? padding;
  final bool? useSafeArea;
  final IconData? icon;
  final Widget? customContent;

  const DialogConfig({
    this.type = DialogType.confirm,
    required this.title,
    this.subtitle,
    this.message,
    this.confirmText,
    this.cancelText,
    this.buttonText,
    this.isSingleButton = false,
    this.isDestructive = false,
    this.isPrimary = true,
    this.showCloseButton = true,
    this.showDivider = true,
    this.maxWidth,
    this.maxHeight,
    this.padding,
    this.useSafeArea,
    this.icon,
    this.customContent,
  });

  factory DialogConfig.confirm({
    required String title,
    required String message,
    String confirmText = 'تایید',
    String cancelText = 'انصراف',
    bool isDestructive = false,
    bool isPrimary = true,
    String? subtitle,
  }) {
    return DialogConfig(
      type: DialogType.confirm,
      title: title,
      subtitle: subtitle,
      message: message,
      confirmText: confirmText,
      cancelText: cancelText,
      isDestructive: isDestructive,
      isPrimary: isPrimary,
    );
  }

  factory DialogConfig.success({
    required String title,
    required String message,
    String buttonText = 'متوجه شدم',
  }) {
    return DialogConfig(
      type: DialogType.success,
      title: title,
      message: message,
      buttonText: buttonText,
      isSingleButton: true,
    );
  }

  factory DialogConfig.error({
    required String title,
    required String message,
    String buttonText = 'متوجه شدم',
  }) {
    return DialogConfig(
      type: DialogType.error,
      title: title,
      message: message,
      buttonText: buttonText,
      isSingleButton: true,
    );
  }

  factory DialogConfig.warning({
    required String title,
    required String message,
    String confirmText = 'تایید',
    String cancelText = 'انصراف',
  }) {
    return DialogConfig(
      type: DialogType.warning,
      title: title,
      message: message,
      confirmText: confirmText,
      cancelText: cancelText,
    );
  }

  factory DialogConfig.info({
    required String title,
    required String message,
    String buttonText = 'متوجه شدم',
  }) {
    return DialogConfig(
      type: DialogType.info,
      title: title,
      message: message,
      buttonText: buttonText,
      isSingleButton: true,
    );
  }

  factory DialogConfig.loading({required String message}) {
    return DialogConfig(
      type: DialogType.loading,
      title: 'در حال پردازش',
      subtitle: message,
      isSingleButton: true,
      showCloseButton: false,
      showDivider: false,
    );
  }
}
