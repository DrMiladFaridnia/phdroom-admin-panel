// lib/app/services/dialog_service.dart

// 🎯 Dart imports:
import 'dart:async';
import 'dart:ui' show ImageFilter;

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';

// ============================================================
// 📌 DIALOG SERVICE - سیستم دیالوگ حرفه‌ای
// ============================================================

/// سرویس دیالوگ حرفه‌ای با الگوی Singleton
/// طراحی شده هم‌سبک با ToastService و سایر کامپوننت‌های پروژه
class DialogService {
  // ============================================================
  // 📌 Singleton Pattern
  // ============================================================

  static final DialogService _instance = DialogService._internal();

  factory DialogService() => _instance;

  DialogService._internal();

  // ============================================================
  // 📌 Context Reference
  // ============================================================

  BuildContext? _context;

  void setContext(BuildContext context) {
    _context = context;
  }

  BuildContext _getContext(BuildContext? context) {
    if (context != null) return context;
    if (_context != null) return _context!;
    throw StateError(
      'Context not set. Call DialogService().setContext() first or pass context.',
    );
  }

  // ============================================================
  // 📌 متدهای عمومی دیالوگ (API کاملاً حفظ شده)
  // ============================================================

  Future<bool> confirmDelete({
    BuildContext? context,
    required String title,
    required String message,
    String? itemName,
    String confirmText = 'حذف',
    String cancelText = 'انصراف',
  }) async {
    final ctx = _getContext(context);
    // FIX: اگر Context معتبر نیست، false برگردان
    if (!ctx.mounted) return false;

    final fullMessage = itemName != null
        ? 'آیا از حذف "$itemName" مطمئن هستید؟\nاین عملیات قابل بازگشت نیست.'
        : message;

    final result = await _showDialog<bool>(
      ctx,
      config: DialogConfig(
        type: DialogType.delete,
        title: title,
        message: fullMessage,
        icon: Icons.delete_forever_rounded,
        confirmText: confirmText,
        cancelText: cancelText,
        confirmColor: AcnooAppColors.kError,
        isDestructive: true,
        showCancel: true,
      ),
    );

    return result ?? false;
  }

  Future<bool> confirmAction({
    BuildContext? context,
    required String title,
    required String message,
    String confirmText = 'تایید',
    String cancelText = 'انصراف',
    Color? confirmColor,
    IconData? icon,
    bool isDestructive = false,
    String? highlight,
    String? consequence,
  }) async {
    final ctx = _getContext(context);
    // FIX: اگر Context معتبر نیست، false برگردان
    if (!ctx.mounted) return false;

    final color = confirmColor ?? AcnooAppColors.kPrimaryDefault;
    final destructive =
        isDestructive || color == AcnooAppColors.kError || color == ToastColors.errorPrimary;

    final result = await _showDialog<bool>(
      ctx,
      config: DialogConfig(
        type: DialogType.confirm,
        title: title,
        message: message,
        icon: icon ??
            (destructive ? Icons.block_rounded : Icons.help_outline_rounded),
        confirmText: confirmText,
        cancelText: cancelText,
        confirmColor: color,
        showCancel: true,
        isDestructive: destructive,
        highlight: highlight,
        consequence: consequence,
      ),
    );

    return result ?? false;
  }

  Future<void> warning({
    BuildContext? context,
    required String title,
    required String message,
    String buttonText = 'متوجه شدم',
  }) async {
    final ctx = _getContext(context);
    if (!ctx.mounted) return;
    await _showDialog<void>(
      ctx,
      config: DialogConfig(
        type: DialogType.warning,
        title: title,
        message: message,
        icon: Icons.warning_rounded,
        confirmText: buttonText,
        confirmColor: AcnooAppColors.kWarning,
        showCancel: false,
      ),
    );
  }

  Future<void> success({
    BuildContext? context,
    required String title,
    required String message,
    String buttonText = 'باشه',
  }) async {
    final ctx = _getContext(context);
    if (!ctx.mounted) return;
    await _showDialog<void>(
      ctx,
      config: DialogConfig(
        type: DialogType.success,
        title: title,
        message: message,
        icon: Icons.check_circle_rounded,
        confirmText: buttonText,
        confirmColor: AcnooAppColors.kSuccess,
        showCancel: false,
      ),
    );
  }

  Future<void> error({
    BuildContext? context,
    required String title,
    required String message,
    String buttonText = 'باشه',
  }) async {
    final ctx = _getContext(context);
    if (!ctx.mounted) return;
    await _showDialog<void>(
      ctx,
      config: DialogConfig(
        type: DialogType.error,
        title: title,
        message: message,
        icon: Icons.error_rounded,
        confirmText: buttonText,
        confirmColor: AcnooAppColors.kError,
        showCancel: false,
      ),
    );
  }

  Future<void> info({
    BuildContext? context,
    required String title,
    required String message,
    String buttonText = 'باشه',
  }) async {
    final ctx = _getContext(context);
    if (!ctx.mounted) return;
    await _showDialog<void>(
      ctx,
      config: DialogConfig(
        type: DialogType.info,
        title: title,
        message: message,
        icon: Icons.info_rounded,
        confirmText: buttonText,
        confirmColor: AcnooAppColors.kInfo,
        showCancel: false,
      ),
    );
  }

  Future<T?> custom<T>({
    BuildContext? context,
    required String title,
    required String message,
    String confirmText = 'تایید',
    String? cancelText,
    IconData? icon,
    Color? confirmColor,
    Color? cancelColor,
    bool showCancel = true,
    bool barrierDismissible = true,
    bool isDestructive = false,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    Widget? customContent,
    double? maxWidth,
    String? highlight,
    String? consequence,
  }) {
    final ctx = _getContext(context);
    if (!ctx.mounted) {
      return Future.value(null);
    }
    return _showDialog<T>(
      ctx,
      config: DialogConfig(
        type: DialogType.custom,
        title: title,
        message: message,
        icon: icon ?? Icons.help_outline_rounded,
        confirmText: confirmText,
        cancelText: cancelText,
        confirmColor: confirmColor ?? AcnooAppColors.kPrimaryDefault,
        cancelColor: cancelColor,
        showCancel: showCancel,
        isDestructive: isDestructive,
        barrierDismissible: barrierDismissible,
        customContent: customContent,
        maxWidth: maxWidth,
        onConfirm: onConfirm,
        onCancel: onCancel,
        highlight: highlight,
        consequence: consequence,
      ),
    );
  }

  Future<T?> loading<T>({
    BuildContext? context,
    required String title,
    String? message,
    String? buttonText,
  }) {
    final ctx = _getContext(context);
    if (!ctx.mounted) {
      return Future.value(null);
    }
    return _showDialog<T>(
      ctx,
      config: DialogConfig(
        type: DialogType.loading,
        title: title,
        message: message ?? 'در حال پردازش...',
        icon: Icons.hourglass_empty_rounded,
        confirmText: buttonText ?? 'لغو',
        showCancel: false,
        isLoading: true,
      ),
    );
  }

  Future<T?> formDialog<T>({
    BuildContext? context,
    required String title,
    required Widget form,
    String confirmText = 'ذخیره',
    String cancelText = 'انصراف',
    bool barrierDismissible = false,
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
  }) {
    final ctx = _getContext(context);
    if (!ctx.mounted) {
      return Future.value(null);
    }
    return _showDialog<T>(
      ctx,
      config: DialogConfig(
        type: DialogType.form,
        title: title,
        message: '',
        icon: null,
        confirmText: confirmText,
        cancelText: cancelText,
        confirmColor: AcnooAppColors.kPrimaryDefault,
        showCancel: true,
        barrierDismissible: barrierDismissible,
        customContent: form,
        onConfirm: onConfirm,
        onCancel: onCancel,
        isFormDialog: true,
      ),
    );
  }

  // ============================================================
  // 📌 متد اصلی نمایش دیالوگ
  // ============================================================

  Future<T?> _showDialog<T>(
    BuildContext context, {
    required DialogConfig config,
  }) {
    final completer = Completer<T?>();

    // FIX: اگر Context معتبر نیست، Completer را با null کامل کن
    if (!context.mounted) {
      completer.complete(null);
      return completer.future;
    }

    showDialog(
      context: context,
      barrierDismissible: config.barrierDismissible,
      barrierColor: const Color(0xB3071731),
      useRootNavigator: true,
      builder: (context) => _DialogWidget<T>(
        config: config,
        onResult: (result) {
          if (!completer.isCompleted) {
            completer.complete(result as T?);
          }
        },
      ),
    );

    return completer.future;
  }
}

// ============================================================
// 📌 مدل تنظیمات دیالوگ
// ============================================================

class DialogConfig {
  final DialogType type;
  final String title;
  final String message;
  final IconData? icon;
  final String confirmText;
  final String? cancelText;
  final Color confirmColor;
  final Color? cancelColor;
  final bool showCancel;
  final bool isDestructive;
  final bool barrierDismissible;
  final bool isLoading;
  final bool isFormDialog;
  final Widget? customContent;
  final double? maxWidth;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;

  /// نام یا مقدار برجسته داخل پیام (مثلاً نام کاندیدا)
  final String? highlight;

  /// پیام پیامد / هشدار ثانویه زیر متن اصلی
  final String? consequence;

  const DialogConfig({
    required this.type,
    required this.title,
    required this.message,
    this.icon,
    this.confirmText = 'تایید',
    this.cancelText,
    this.confirmColor = AcnooAppColors.kPrimaryDefault,
    this.cancelColor,
    this.showCancel = true,
    this.isDestructive = false,
    this.barrierDismissible = true,
    this.isLoading = false,
    this.isFormDialog = false,
    this.customContent,
    this.maxWidth,
    this.onConfirm,
    this.onCancel,
    this.highlight,
    this.consequence,
  });
}

// ============================================================
// 📌 ENUM انواع دیالوگ
// ============================================================

enum DialogType {
  confirm,
  delete,
  success,
  error,
  warning,
  info,
  loading,
  form,
  custom,
}

// ============================================================
// 📌 ویجت اصلی دیالوگ — مدرن، ریسپانسیو، انیمیشن‌دار
// دسکتاپ: Modal شناور مرکزی | موبایل: Bottom Sheet
// ============================================================

class _DialogWidget<T> extends StatefulWidget {
  final DialogConfig config;
  final Function(dynamic) onResult;

  const _DialogWidget({required this.config, required this.onResult});

  @override
  State<_DialogWidget> createState() => _DialogWidgetState<T>();
}

class _DialogWidgetState<T> extends State<_DialogWidget<T>>
    with TickerProviderStateMixin {
  bool _isLoading = false;
  bool _isConfirmed = false;
  bool _isClosed = false;
  bool _isClosing = false;

  late final AnimationController _enterCtrl;
  late final AnimationController _pulseCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;
  late final Animation<Offset> _slideAnim;
  late final Animation<double> _pulseAnim;

  static const double _mobileBreakpoint = 600;

  bool get _isMobile =>
      MediaQuery.sizeOf(context).width < _mobileBreakpoint;

  bool get _isDestructive => widget.config.isDestructive;

  Color get _accent => widget.config.confirmColor;

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _fadeAnim = CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOut);
    _scaleAnim = Tween<double>(begin: 0.92, end: 1).animate(
      CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOutCubic),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOutCubic),
    );
    _pulseAnim = Tween<double>(begin: 0.96, end: 1.08).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _enterCtrl.forward();
    if (_isDestructive ||
        widget.config.type == DialogType.warning ||
        widget.config.type == DialogType.error ||
        widget.config.type == DialogType.delete) {
      _pulseCtrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isMobile = media.size.width < _mobileBreakpoint;

    return PopScope(
      canPop: widget.config.barrierDismissible && !_isLoading && !_isClosed,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && !_isClosed && !_isLoading && !_isClosing) {
          _isClosed = true;
          _handleCancel();
        }
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: FadeTransition(
          opacity: _fadeAnim,
          child: isMobile ? _buildMobileShell(media) : _buildDesktopShell(media),
        ),
      ),
    );
  }

  // ---------- Desktop: centered floating modal ----------
  Widget _buildDesktopShell(MediaQueryData media) {
    return Center(
      child: ScaleTransition(
        scale: _scaleAnim,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: widget.config.maxWidth ?? _getMaxWidth(context),
            maxHeight: media.size.height * 0.86,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _buildCard(
              borderRadius: BorderRadius.circular(28),
              padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Mobile: bottom sheet ----------
  Widget _buildMobileShell(MediaQueryData media) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: SlideTransition(
        position: _slideAnim,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: media.viewInsets.bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: media.size.width,
              maxHeight: media.size.height * 0.92,
            ),
            child: _buildCard(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              padding: EdgeInsets.fromLTRB(
                22,
                10,
                22,
                18 + media.padding.bottom,
              ),
              showHandle: true,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard({
    required BorderRadius borderRadius,
    required EdgeInsets padding,
    bool showHandle = false,
  }) {
    final accent = _accent;

    return Material(
      color: Colors.transparent,
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(Colors.white, accent, 0.045)!,
                  Colors.white,
                  const Color(0xFFFCFDFF),
                ],
                stops: const [0, 0.28, 1],
              ),
              border: Border.all(
                color: accent.withValues(alpha: 0.12),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.18),
                  blurRadius: 48,
                  offset: const Offset(0, 22),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Decorative ambient orbs
                Positioned(
                  top: -48,
                  left: -36,
                  child: _AmbientOrb(
                    color: accent.withValues(alpha: 0.16),
                    size: 140,
                  ),
                ),
                Positioned(
                  top: 40,
                  right: -50,
                  child: _AmbientOrb(
                    color: accent.withValues(alpha: 0.08),
                    size: 120,
                  ),
                ),
                // Top accent rail
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 3.5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          accent.withValues(alpha: 0.15),
                          accent,
                          accent.withValues(alpha: 0.15),
                        ],
                      ),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  padding: padding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showHandle) ...[
                        Center(
                          child: Container(
                            width: 42,
                            height: 4.5,
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD0D7E6),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ],
                      _buildHero(),
                      const SizedBox(height: 18),
                      _buildTitleBlock(),
                      if (widget.config.message.isNotEmpty &&
                          widget.config.customContent == null) ...[
                        const SizedBox(height: 12),
                        _buildMessage(),
                      ],
                      if (widget.config.highlight != null &&
                          widget.config.highlight!.trim().isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _buildHighlightChip(widget.config.highlight!.trim()),
                      ],
                      if (widget.config.consequence != null &&
                          widget.config.consequence!.trim().isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _buildConsequence(widget.config.consequence!.trim()),
                      ],
                      if (widget.config.customContent != null) ...[
                        const SizedBox(height: 16),
                        widget.config.customContent!,
                      ],
                      const SizedBox(height: 24),
                      _buildButtons(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    if (widget.config.isLoading) {
      return Center(child: _buildLoadingIndicator());
    }
    if (widget.config.icon == null) {
      return const SizedBox.shrink();
    }

    final color = _accent;
    final pulse = _pulseCtrl.isAnimating;

    Widget rings = SizedBox(
      width: 92,
      height: 92,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: color.withValues(alpha: 0.10),
                width: 1.5,
              ),
            ),
          ),
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  color.withValues(alpha: 0.18),
                  color.withValues(alpha: 0.05),
                ],
              ),
              border: Border.all(
                color: color.withValues(alpha: 0.22),
                width: 1.2,
              ),
            ),
          ),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(color, Colors.white, 0.18)!,
                  color,
                  Color.lerp(color, Colors.black, 0.12)!,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(
              widget.config.icon,
              size: 26,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );

    if (pulse) {
      rings = ScaleTransition(scale: _pulseAnim, child: rings);
    }

    return Center(child: rings);
  }

  Widget _buildTitleBlock() {
    final toneLabel = _toneLabel();
    final align = widget.config.isFormDialog
        ? TextAlign.start
        : TextAlign.center;
    return Column(
      crossAxisAlignment: widget.config.isFormDialog
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (toneLabel != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: _accent.withValues(alpha: 0.16)),
            ),
            child: Text(
              toneLabel,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: _accent,
                letterSpacing: 0.2,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        Text(
          widget.config.title,
          textAlign: align,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: widget.config.isFormDialog ? 18 : 22,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F1B3D),
            height: 1.35,
          ),
        ),
      ],
    );
  }

  String? _toneLabel() {
    if (_isDestructive || widget.config.type == DialogType.delete) {
      return 'اقدام حساس';
    }
    switch (widget.config.type) {
      case DialogType.warning:
        return 'هشدار';
      case DialogType.success:
        return 'موفق';
      case DialogType.error:
        return 'خطا';
      case DialogType.info:
        return 'اطلاع';
      case DialogType.loading:
        return 'در حال پردازش';
      default:
        return null;
    }
  }

  Widget _buildLoadingIndicator() {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: ToastColors.closeButtonHoverBg,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.6,
            color: AcnooAppColors.kPrimaryDefault,
          ),
        ),
      ),
    );
  }

  Widget _buildMessage() {
    return Text(
      widget.config.message,
      textAlign:
          widget.config.isFormDialog ? TextAlign.start : TextAlign.center,
      style: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        color: Color(0xFF4A5878),
        height: 1.75,
      ),
    );
  }

  Widget _buildHighlightChip(String name) {
    return Center(
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 7, 14, 7),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F7FC),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: const Color(0xFFE2E8F3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    _accent.withValues(alpha: 0.85),
                    _accent,
                  ],
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                String.fromCharCode(name.trim().runes.first),
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                name,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF15244F),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConsequence(String text) {
    final color = _isDestructive ? ToastColors.errorPrimary : _accent;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              _isDestructive
                  ? Icons.visibility_off_rounded
                  : Icons.info_rounded,
              size: 16,
              color: color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color.lerp(color, const Color(0xFF1A274A), 0.35),
                height: 1.65,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButtons() {
    final stacked = _isMobile && widget.config.showCancel;

    if (!widget.config.showCancel || widget.config.isLoading) {
      return _DialogButton(
        label: widget.config.confirmText,
        color: widget.config.confirmColor,
        isLoading: _isLoading,
        onPressed: _handleConfirm,
        isFullWidth: true,
        isDestructive: widget.config.isDestructive,
      );
    }

    final cancel = _DialogButton(
      label: widget.config.cancelText ?? 'انصراف',
      color: const Color(0xFF5B6B8C),
      isOutlined: true,
      isLoading: false,
      onPressed: _handleCancel,
      isFullWidth: stacked,
    );
    final confirm = _DialogButton(
      label: widget.config.confirmText,
      color: widget.config.confirmColor,
      isLoading: _isLoading,
      isDestructive: widget.config.isDestructive,
      onPressed: _handleConfirm,
      isFullWidth: stacked,
    );

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          confirm,
          const SizedBox(height: 10),
          cancel,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: cancel),
        const SizedBox(width: 12),
        Expanded(flex: _isDestructive ? 1 : 1, child: confirm),
      ],
    );
  }

  void _handleConfirm() async {
    if (_isLoading || _isConfirmed || _isClosed || _isClosing) return;

    setState(() => _isLoading = true);

    if (widget.config.onConfirm != null) {
      widget.config.onConfirm!();
    }

    if (widget.config.isFormDialog) {
      setState(() => _isLoading = false);
      return;
    }

    if (!widget.config.isLoading) {
      _isConfirmed = true;
      _closeDialog(true);
    } else {
      setState(() => _isLoading = false);
    }
  }

  void _handleCancel() {
    if (_isLoading || _isClosed || _isClosing) return;

    if (widget.config.onCancel != null) {
      widget.config.onCancel!();
    }

    _closeDialog(false);
  }

  void _closeDialog(dynamic result) {
    if (_isClosed || !mounted || _isClosing) return;

    _isClosing = true;
    _isClosed = true;
    widget.onResult(result);

    try {
      Navigator.of(context, rootNavigator: true).pop();
    } catch (_) {}
  }

  double _getMaxWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 480) return width - 24;
    if (width < 768) return 420;
    return 460;
  }
}

class _AmbientOrb extends StatelessWidget {
  const _AmbientOrb({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 📌 دکمه دیالوگ — مدرن با hover و گرادیان نرم
// ============================================================

class _DialogButton extends StatefulWidget {
  final String label;
  final Color color;
  final bool isLoading;
  final bool isOutlined;
  final bool isDestructive;
  final bool isFullWidth;
  final VoidCallback? onPressed;

  const _DialogButton({
    required this.label,
    required this.color,
    this.isLoading = false,
    this.isOutlined = false,
    this.isDestructive = false,
    this.isFullWidth = false,
    this.onPressed,
  });

  @override
  State<_DialogButton> createState() => _DialogButtonState();
}

class _DialogButtonState extends State<_DialogButton> {
  bool _isHovering = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null && !widget.isLoading;
    final radius = BorderRadius.circular(14);

    // فقط InkWell برای کلیک — GestureDetector توأم با InkWell روی وب
    // گاهی تأیید destructive را می‌بلعد (باگ ۴ QA).
    return MouseRegion(
      cursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) {
        setState(() {
          _isHovering = false;
          _isPressed = false;
        });
      },
      child: AnimatedScale(
        scale: _isPressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: widget.isFullWidth ? double.infinity : null,
          height: 50,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: widget.isOutlined
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.lerp(
                        widget.color,
                        Colors.white,
                        _isHovering ? 0.08 : 0.12,
                      )!,
                      widget.color,
                      Color.lerp(widget.color, Colors.black, 0.08)!,
                    ],
                  ),
            color: widget.isOutlined
                ? (_isHovering
                    ? const Color(0xFFF3F6FB)
                    : Colors.white)
                : null,
            border: widget.isOutlined
                ? Border.all(
                    color: _isHovering
                        ? const Color(0xFFB8C3DA)
                        : const Color(0xFFD8DFEC),
                    width: 1.4,
                  )
                : null,
            boxShadow: widget.isOutlined
                ? null
                : [
                    BoxShadow(
                      color: widget.color.withValues(
                        alpha: _isHovering ? 0.38 : 0.28,
                      ),
                      blurRadius: _isHovering ? 18 : 14,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isEnabled ? widget.onPressed : null,
              onHighlightChanged: (v) {
                if (_isPressed != v) setState(() => _isPressed = v);
              },
              borderRadius: radius,
              splashColor: widget.isOutlined
                  ? widget.color.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.18),
              highlightColor: Colors.transparent,
              child: Center(
                child: widget.isLoading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: widget.isOutlined
                              ? widget.color
                              : Colors.white,
                        ),
                      )
                    : Text(
                        widget.label,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: widget.isOutlined
                              ? const Color(0xFF2A3A60)
                              : Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 📌 Extension
// ============================================================

extension DialogServiceExtension on BuildContext {
  DialogService get dialog => DialogService();
}
