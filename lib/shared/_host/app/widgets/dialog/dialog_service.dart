// lib/core/widgets/dialog/dialog_service.dart

import 'package:flutter/material.dart';
import 'dart:async';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_types.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_config.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_components/dialog_header.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_components/dialog_content.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_components/dialog_actions.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_components/dialog_button.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_components/dialog_loading.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

// ============================================================
// سرویس اصلی Dialog
// ============================================================
class DialogService {
  static final DialogService _instance = DialogService._internal();
  factory DialogService() => _instance;
  DialogService._internal();

  GlobalKey<NavigatorState>? _navigatorKey;

  void setNavigatorKey(GlobalKey<NavigatorState> key) {
    _navigatorKey = key;
  }

  // ✅ Getter برای navigatorKey
  GlobalKey<NavigatorState>? get navigatorKey => _navigatorKey;

  // ✅ Getter برای context - برای استفاده در showDialog()
  //
  // نکته: Navigator.of(context) یک حالت خاص دارد؛ اگر خودِ context متعلق
  // به StatefulElement یک NavigatorState باشد (که دقیقاً همین‌جاست، چون
  // navigatorKey مستقیماً روی ویجت Navigator ست شده)، آن را مستقیماً
  // برمی‌گرداند و نیازی به جستجو در اجداد ندارد. پس این context برای
  // showDialog/Navigator.of کاملاً کافی و درست است.
  BuildContext? get context {
    final key = _navigatorKey;
    if (key == null) return null;
    return key.currentContext;
  }

  // ✅ Getter مستقیم برای OverlayState - برای Toast و هر چیزی که به Overlay نیاز دارد
  //
  // ⚠️ چرا این getter لازم است؟
  // ToastService از Overlay.of(context) استفاده می‌کرد. اما Overlay.of()
  // برخلاف Navigator.of() هیچ حالت خاصی برای «خودِ context» ندارد؛ فقط در
  // اجداد context دنبال یک Overlay می‌گردد. چون Overlay توسط خودِ Navigator
  // در زیردرخت داخلی‌اش ساخته می‌شود (یعنی زیر Navigator است، نه بالای آن)،
  // هر context ای که از خودِ Navigator یا حتی از خودِ Overlay بگیریم، هیچ‌وقت
  // یک Overlay در «اجداد»ش پیدا نمی‌کند و Overlay.of() شکست می‌خورد (بدون
  // این‌که لزوماً Exception قابل مشاهده‌ای در کنسول بدهد چون داخل try/catch
  // قورت داده می‌شد). برای همین هیچ Toast ای نمایش داده نمی‌شد.
  //
  // راه‌حل: OverlayState همان چیزی است که NavigatorState از قبل در اختیار
  // دارد (state.overlay) - نیازی به جستجوی جدید در درخت ویجت‌ها نیست؛ کافی
  // است مستقیماً از همین OverlayState استفاده کنیم و insert() را رویش صدا
  // بزنیم، بدون این‌که اصلاً از Overlay.of(context) استفاده کنیم.
  OverlayState? get overlayState {
    final key = _navigatorKey;
    if (key == null) return null;
    return key.currentState?.overlay;
  }

  // ============================================================
  // متدهای عمومی (API حفظ شده)
  // ============================================================

  Future<T?> confirmAction<T>({
    required String title,
    required String message,
    String confirmText = 'تایید',
    String cancelText = 'انصراف',
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    bool isDestructive = false,
    bool isPrimary = true,
  }) {
    return showCustomDialog<T>(
      config: DialogConfig.confirm(
        title: title,
        message: message,
        confirmText: confirmText,
        cancelText: cancelText,
        isDestructive: isDestructive,
        isPrimary: isPrimary,
      ),
      onConfirm: onConfirm,
      onCancel: onCancel,
    );
  }

  Future<T?> confirmDelete<T>({
    required String title,
    required String message,
    String confirmText = 'حذف',
    String cancelText = 'انصراف',
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
  }) {
    return confirmAction<T>(
      title: title,
      message: message,
      confirmText: confirmText,
      cancelText: cancelText,
      onConfirm: onConfirm,
      onCancel: onCancel,
      isDestructive: true,
      isPrimary: false,
    );
  }

  Future<T?> success<T>({
    required String title,
    required String message,
    String buttonText = 'متوجه شدم',
    VoidCallback? onPressed,
  }) {
    return showCustomDialog<T>(
      config: DialogConfig.success(
        title: title,
        message: message,
        buttonText: buttonText,
      ),
      onConfirm: onPressed,
    );
  }

  Future<T?> error<T>({
    required String title,
    required String message,
    String buttonText = 'متوجه شدم',
    VoidCallback? onPressed,
  }) {
    return showCustomDialog<T>(
      config: DialogConfig.error(
        title: title,
        message: message,
        buttonText: buttonText,
      ),
      onConfirm: onPressed,
    );
  }

  Future<T?> warning<T>({
    required String title,
    required String message,
    String confirmText = 'تایید',
    String cancelText = 'انصراف',
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
  }) {
    return showCustomDialog<T>(
      config: DialogConfig.warning(
        title: title,
        message: message,
        confirmText: confirmText,
        cancelText: cancelText,
      ),
      onConfirm: onConfirm,
      onCancel: onCancel,
    );
  }

  Future<T?> info<T>({
    required String title,
    required String message,
    String buttonText = 'متوجه شدم',
    VoidCallback? onPressed,
  }) {
    return showCustomDialog<T>(
      config: DialogConfig.info(
        title: title,
        message: message,
        buttonText: buttonText,
      ),
      onConfirm: onPressed,
    );
  }

  Future<T?> loading<T>({
    required String message,
    bool barrierDismissible = false,
  }) {
    final ctx = context;
    if (ctx == null) {
      return Future.error('Navigator context not available');
    }

    return showDialog<T>(
      context: ctx,
      barrierDismissible: barrierDismissible,
      useRootNavigator: false,
      builder: (context) => DialogLoading(
        message: message,
        barrierDismissible: barrierDismissible,
      ),
    );
  }

  Future<T?> custom<T>({
    required Widget child,
    bool barrierDismissible = true,
    double? maxWidth,
    double? maxHeight,
    EdgeInsets? padding,
    bool useSafeArea = true,
    String? title,
    IconData? icon,
  }) {
    return showCustomDialog<T>(
      config: DialogConfig(
        type: DialogType.custom,
        title: title ?? 'Custom',
        customContent: child,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        padding: padding,
        useSafeArea: useSafeArea,
        icon: icon,
        showCloseButton: true,
        showDivider: true,
        isSingleButton: false,
      ),
      customContent: child,
    );
  }

  // ============================================================
  // متد اصلی نمایش Dialog
  // ============================================================

  Future<T?> showCustomDialog<T>({
    required DialogConfig config,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    VoidCallback? onDismiss,
    Widget? customContent,
    bool barrierDismissible = true,
  }) {
    final ctx = context;
    if (ctx == null) {
      return Future.error('Navigator context not available');
    }

    final completer = Completer<T?>();

    showDialog<T>(
      context: ctx,
      barrierDismissible: barrierDismissible,
      useRootNavigator: false,
      builder: (context) => _DialogWidget<T>(
        config: config,
        customContent: customContent ?? config.customContent,
        onConfirm: () {
          onConfirm?.call();
          if (!completer.isCompleted) {
            completer.complete(true as T?);
          }
        },
        onCancel: () {
          onCancel?.call();
          if (!completer.isCompleted) {
            completer.complete(null);
          }
        },
        onDismiss: () {
          onDismiss?.call();
          if (!completer.isCompleted) {
            completer.complete(null);
          }
        },
        completer: completer,
      ),
    );

    return completer.future;
  }

  // ============================================================
  // متدهای کمکی
  // ============================================================

  bool get isDialogOpen {
    final ctx = context;
    if (ctx == null) return false;
    try {
      return ModalRoute.of(ctx)?.isCurrent != true;
    } catch (_) {
      return false;
    }
  }

  void closeAll() {
    try {
      final ctx = context;
      if (ctx != null) {
        Navigator.of(
          ctx,
          rootNavigator: true,
        ).popUntil((route) => route.isFirst);
      }
    } catch (_) {}
  }

  void closeCurrent() {
    try {
      final ctx = context;
      if (ctx != null) {
        Navigator.of(ctx).pop();
      }
    } catch (_) {}
  }
}

// ============================================================
// ویجت اصلی Dialog
// ============================================================
class _DialogWidget<T> extends StatefulWidget {
  final DialogConfig config;
  final Widget? customContent;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final VoidCallback onDismiss;
  final Completer<T?> completer;

  const _DialogWidget({
    required this.config,
    this.customContent,
    required this.onConfirm,
    required this.onCancel,
    required this.onDismiss,
    required this.completer,
  });

  @override
  State<_DialogWidget> createState() => _DialogWidgetState();
}

class _DialogWidgetState extends State<_DialogWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 280),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.88,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette =
        Theme.of(context).extension<AppThemeColors>()?.palette ??
        AppColorPalette.defaultPalette;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(scale: _scaleAnimation, child: child),
        );
      },
      child: _ResponsiveDialogWrapper(
        maxWidth: widget.config.maxWidth ?? 480,
        maxHeight: widget.config.maxHeight,
        padding: widget.config.padding ?? const EdgeInsets.all(24),
        useSafeArea: widget.config.useSafeArea ?? true,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          elevation: 24,
          shadowColor: Colors.black.withOpacity(0.15),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DialogHeader(
                title: widget.config.title,
                subtitle: widget.config.subtitle,
                type: widget.config.type,
                icon: widget.config.icon,
                showCloseButton: widget.config.showCloseButton,
                onClose: () {
                  widget.onDismiss();
                  Navigator.pop(context);
                },
              ),
              if (widget.config.showDivider)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: palette.outlineVariant.withOpacity(0.5),
                ),
              // بدنه اسکرول می‌شود تا روی موبایل دکمه‌های پایین از دید
              // خارج نشوند و محتوا سرریز نکند.
              Flexible(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: DialogContent(
                    message: widget.config.message,
                    customContent: widget.customContent,
                    type: widget.config.type,
                  ),
                ),
              ),
              if (widget.config.type != DialogType.loading)
                DialogActions(
                  config: widget.config,
                  onConfirm: widget.onConfirm,
                  onCancel: () {
                    widget.onCancel();
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResponsiveDialogWrapper extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final double? maxHeight;
  final EdgeInsets padding;
  final bool useSafeArea;

  const _ResponsiveDialogWrapper({
    required this.child,
    this.maxWidth = 480,
    this.maxHeight,
    this.padding = const EdgeInsets.all(24),
    this.useSafeArea = true,
  });

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isMobile = screenSize.width < 600;
    final isTablet = screenSize.width >= 600 && screenSize.width < 1200;

    double dialogWidth = maxWidth;
    if (isMobile) {
      dialogWidth = screenSize.width - 32;
    } else if (isTablet) {
      dialogWidth = screenSize.width * 0.55;
      if (dialogWidth > maxWidth) dialogWidth = maxWidth;
    }

    final content = Container(
      width: dialogWidth,
      constraints: BoxConstraints(
        maxHeight: maxHeight ?? (screenSize.height * 0.75),
      ),
      child: child,
    );

    if (useSafeArea) {
      return SafeArea(child: Center(child: content));
    }

    return Center(child: content);
  }
}
