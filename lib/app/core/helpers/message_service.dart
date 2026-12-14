// lib/app/services/message_service.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';

// ============================================================
// 📌 Notifier - وضعیت snackbar را در کل اپ منتشر می‌کند
// ============================================================

class SnackbarNotifier extends ChangeNotifier {
  static final SnackbarNotifier _instance = SnackbarNotifier._internal();
  factory SnackbarNotifier() => _instance;
  SnackbarNotifier._internal();

  _SnackbarData? _current;
  _SnackbarData? get current => _current;

  // صف برای مدیریت پیام‌های متوالی
  final List<_SnackbarData> _queue = [];
  bool _isShowing = false;

  void show(_SnackbarData data) {
    if (_isShowing) {
      // اگر در حال نمایش است، به صف اضافه کن
      _queue.add(data);
      return;
    }

    _current = data;
    _isShowing = true;
    notifyListeners();
  }

  void hide() {
    _current = null;
    _isShowing = false;
    notifyListeners();

    // نمایش پیام بعدی در صف اگر وجود دارد
    if (_queue.isNotEmpty) {
      final next = _queue.removeAt(0);
      show(next);
    }
  }

  // پاک کردن صف
  void clearQueue() {
    _queue.clear();
  }

  // بررسی وجود پیام در صف
  bool get hasQueue => _queue.isNotEmpty;
  int get queueLength => _queue.length;
}

class _SnackbarData {
  final String message;
  final Color color;
  final IconData icon;
  final Duration duration;
  final VoidCallback? onClose;

  const _SnackbarData({
    required this.message,
    required this.color,
    required this.icon,
    required this.duration,
    this.onClose,
  });
}

// ============================================================
// 📌 SnackbarHost - ویجت میزبان snackbar
// ============================================================

class SnackbarHost extends StatefulWidget {
  const SnackbarHost({
    super.key,
    required this.child,
    this.position = SnackbarPosition.top,
    this.maxWidth,
    this.margin,
  });

  final Widget child;
  final SnackbarPosition position;
  final double? maxWidth;
  final EdgeInsetsGeometry? margin;

  @override
  State<SnackbarHost> createState() => _SnackbarHostState();
}

enum SnackbarPosition { top, bottom }

class _SnackbarHostState extends State<SnackbarHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _heightAnim;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  _SnackbarData? _currentData;
  bool _isVisible = false;
  final _notifier = SnackbarNotifier();
  Timer? _hideTimer;
  bool _isListening = false;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _heightAnim = CurvedAnimation(
      parent: _ctrl,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    _fadeAnim = CurvedAnimation(
      parent: _ctrl,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );

    _slideAnim =
        Tween<Offset>(
          begin: widget.position == SnackbarPosition.top
              ? const Offset(0, -1)
              : const Offset(0, 1),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: _ctrl,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        );

    _notifier.addListener(_onNotifierChanged);
    _isListening = true;
  }

  void _onNotifierChanged() {
    final data = _notifier.current;

    if (data != null && data != _currentData) {
      _showSnackbar(data);
    } else if (data == null && _isVisible) {
      _hideSnackbar();
    }
  }

  Future<void> _showSnackbar(_SnackbarData data) async {
    // لغو تایمر قبلی
    _hideTimer?.cancel();

    setState(() {
      _currentData = data;
      _isVisible = true;
    });

    // اگر انیمیشن در حال اجراست، متوقف کن
    if (_ctrl.isAnimating) {
      _ctrl.stop(); // بدون await چون void است
    }

    // نمایش انیمیشن
    await _ctrl.forward(from: 0);

    // تنظیم تایمر برای مخفی شدن خودکار
    _hideTimer = Timer(data.duration, () {
      if (mounted && _isVisible) {
        _notifier.hide();
      }
    });
  }

  Future<void> _hideSnackbar() async {
    _hideTimer?.cancel();

    if (_ctrl.isAnimating) {
      _ctrl.stop(); // بدون await چون void است
    }

    await _ctrl.reverse(from: 1);

    if (mounted) {
      setState(() {
        _isVisible = false;
        _currentData = null;
      });
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    if (_isListening) {
      _notifier.removeListener(_onNotifierChanged);
    }
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (widget.position == SnackbarPosition.top) _buildSnackbar(),
        Expanded(child: widget.child),
        if (widget.position == SnackbarPosition.bottom) _buildSnackbar(),
      ],
    );
  }

  Widget _buildSnackbar() {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        return SlideTransition(
          position: _slideAnim,
          child: SizeTransition(
            sizeFactor: _heightAnim,
            axisAlignment: widget.position == SnackbarPosition.top ? -1 : 1,
            child: FadeTransition(opacity: _fadeAnim, child: child),
          ),
        );
      },
      child: _currentData != null && _isVisible
          ? _SnackbarBar(
              data: _currentData!,
              onClose: () {
                _currentData?.onClose?.call();
                _notifier.hide();
              },
              maxWidth: widget.maxWidth,
              margin: widget.margin,
            )
          : const SizedBox.shrink(),
    );
  }
}

// ============================================================
// 📌 ویجت خود snackbar
// ============================================================

class _SnackbarBar extends StatelessWidget {
  const _SnackbarBar({
    required this.data,
    required this.onClose,
    this.maxWidth,
    this.margin,
  });

  final _SnackbarData data;
  final VoidCallback onClose;
  final double? maxWidth;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth ?? 600),
        child: Container(
          width: double.infinity,
          margin: margin ?? const EdgeInsets.fromLTRB(12, 6, 12, 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: data.color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: data.color.withOpacity(0.28)),
            boxShadow: [
              BoxShadow(
                color: data.color.withOpacity(0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(data.icon, color: data.color, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  data.message,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    color: data.color,
                    height: 1.3,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onClose,
                child: Icon(Icons.close_rounded, color: data.color, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 📌 MessageService - API عمومی
// ============================================================

class MessageService {
  static final MessageService _instance = MessageService._internal();
  factory MessageService() => _instance;
  MessageService._internal();

  // ============================================================
  // 📌 Snackbar Methods
  // ============================================================

  static void showSuccess(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onClose,
  }) {
    _show(
      message: message,
      color: AcnooAppColors.kSuccess,
      icon: Icons.check_circle_outline_rounded,
      duration: duration,
      onClose: onClose,
    );
  }

  static void showError(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
    VoidCallback? onClose,
  }) {
    _show(
      message: message,
      color: AcnooAppColors.kError,
      icon: Icons.error_outline_rounded,
      duration: duration,
      onClose: onClose,
    );
  }

  static void showWarning(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onClose,
  }) {
    _show(
      message: message,
      color: AcnooAppColors.kWarning,
      icon: Icons.warning_amber_outlined,
      duration: duration,
      onClose: onClose,
    );
  }

  static void showInfo(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onClose,
  }) {
    _show(
      message: message,
      color: AcnooAppColors.kInfo,
      icon: Icons.info_outline_rounded,
      duration: duration,
      onClose: onClose,
    );
  }

  static void showCustom(
    BuildContext context,
    String message, {
    required Color color,
    required IconData icon,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onClose,
  }) {
    _show(
      message: message,
      color: color,
      icon: icon,
      duration: duration,
      onClose: onClose,
    );
  }

  static void _show({
    required String message,
    required Color color,
    required IconData icon,
    required Duration duration,
    VoidCallback? onClose,
  }) {
    SnackbarNotifier().show(
      _SnackbarData(
        message: message,
        color: color,
        icon: icon,
        duration: duration,
        onClose: onClose,
      ),
    );
  }

  // مخفی کردن دستی snackbar
  static void hide() {
    SnackbarNotifier().hide();
  }

  // پاک کردن صف
  static void clearQueue() {
    SnackbarNotifier().clearQueue();
  }

  // دریافت وضعیت
  static bool get isShowing => SnackbarNotifier().current != null;
  static int get queueLength => SnackbarNotifier().queueLength;

  // ============================================================
  // 📌 DIALOG Methods
  // ============================================================

  static Future<void> showSuccessDialog(
    BuildContext context, {
    required String title,
    required String message,
    String buttonText = 'باشه',
    VoidCallback? onConfirm,
  }) {
    return _showCustomDialog(
      context,
      title: title,
      message: message,
      icon: Icons.check_circle_rounded,
      iconColor: AcnooAppColors.kSuccess,
      buttonText: buttonText,
      onConfirm: onConfirm,
    );
  }

  static Future<void> showErrorDialog(
    BuildContext context, {
    required String title,
    required String message,
    String buttonText = 'متوجه شدم',
    VoidCallback? onConfirm,
  }) {
    return _showCustomDialog(
      context,
      title: title,
      message: message,
      icon: Icons.error_rounded,
      iconColor: AcnooAppColors.kError,
      buttonText: buttonText,
      onConfirm: onConfirm,
    );
  }

  static Future<void> showWarningDialog(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'تأیید',
    String cancelText = 'انصراف',
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
  }) {
    return _showConfirmDialog(
      context,
      title: title,
      message: message,
      icon: Icons.warning_rounded,
      iconColor: AcnooAppColors.kWarning,
      confirmText: confirmText,
      cancelText: cancelText,
      onConfirm: onConfirm,
      onCancel: onCancel,
    );
  }

  static Future<void> showConfirmDialog(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'تأیید',
    String cancelText = 'انصراف',
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
  }) {
    return _showConfirmDialog(
      context,
      title: title,
      message: message,
      icon: Icons.help_outline,
      iconColor: AcnooAppColors.kInfo,
      confirmText: confirmText,
      cancelText: cancelText,
      onConfirm: onConfirm,
      onCancel: onCancel,
    );
  }

  static Future<void> showCustomDialog(
    BuildContext context, {
    required String title,
    required String message,
    required IconData icon,
    required Color iconColor,
    String buttonText = 'باشه',
    VoidCallback? onConfirm,
  }) {
    return _showCustomDialog(
      context,
      title: title,
      message: message,
      icon: icon,
      iconColor: iconColor,
      buttonText: buttonText,
      onConfirm: onConfirm,
    );
  }

  static Future<void> _showCustomDialog(
    BuildContext context, {
    required String title,
    required String message,
    required IconData icon,
    required Color iconColor,
    required String buttonText,
    VoidCallback? onConfirm,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: isDark ? AcnooAppColors.kDark2 : Colors.white,
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          title: Row(
            children: [
              Icon(icon, color: iconColor, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AcnooAppColors.kNeutral900,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            message,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              color: isDark ? Colors.white70 : AcnooAppColors.kNeutral700,
            ),
            textAlign: TextAlign.center,
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onConfirm?.call();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: iconColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(buttonText),
              ),
            ),
          ],
        );
      },
    );
  }

  static Future<void> _showConfirmDialog(
    BuildContext context, {
    required String title,
    required String message,
    required IconData icon,
    required Color iconColor,
    required String confirmText,
    required String cancelText,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: isDark ? AcnooAppColors.kDark2 : Colors.white,
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          title: Row(
            children: [
              Icon(icon, color: iconColor, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AcnooAppColors.kNeutral900,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            message,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              color: isDark ? Colors.white70 : AcnooAppColors.kNeutral700,
            ),
            textAlign: TextAlign.center,
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onCancel?.call();
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: iconColor),
                      foregroundColor: iconColor,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: Text(cancelText),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onConfirm?.call();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: iconColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: Text(confirmText),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

// ============================================================
// 📌 ویجت پیام خطا (برای استفاده در فرم‌ها)
// ============================================================

class ErrorMessageTile extends StatelessWidget {
  const ErrorMessageTile({
    super.key,
    required this.message,
    required this.onClose,
    this.color,
    this.icon,
  });

  final String message;
  final VoidCallback onClose;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final _color = color ?? AcnooAppColors.kError;
    final _icon = icon ?? Icons.error_outline_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(_icon, color: _color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                color: _color,
              ),
            ),
          ),
          GestureDetector(
            onTap: onClose,
            child: Icon(Icons.close_rounded, color: _color, size: 20),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 📌 ویجت کمکی برای نمایش خودکار خطاهای فرم
// ============================================================

class FormErrorBuilder extends StatelessWidget {
  const FormErrorBuilder({
    super.key,
    required this.error,
    required this.onClear,
    this.color,
    this.icon,
  });

  final String? error;
  final VoidCallback onClear;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    if (error == null || error!.isEmpty) {
      return const SizedBox.shrink();
    }

    return ErrorMessageTile(
      message: error!,
      onClose: onClear,
      color: color,
      icon: icon,
    );
  }
}
