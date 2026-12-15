// lib/app/services/services/toast_service.dart

import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_service.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  Tokens
// ═══════════════════════════════════════════════════════════════════════════

class ToastColors {
  static const Color successPrimary = Color(0xFF12B76A);
  static const Color successDeep = Color(0xFF027A48);
  static const Color successLight = Color(0xFFECFDF3);
  static const Color successBorder = Color(0xFFA6F4C5);
  static const Color successIcon = Color(0xFF039855);

  static const Color errorPrimary = Color(0xFFF0445E);
  static const Color errorDeep = Color(0xFFB42318);
  static const Color errorLight = Color(0xFFFEF3F2);
  static const Color errorBorder = Color(0xFFFECDCA);
  static const Color errorIcon = Color(0xFFD92D20);

  static const Color warningPrimary = Color(0xFFF79009);
  static const Color warningDeep = Color(0xFFB54708);
  static const Color warningLight = Color(0xFFFFFAEB);
  static const Color warningBorder = Color(0xFFFEDF89);
  static const Color warningIcon = Color(0xFFDC6803);

  static const Color infoPrimary = Color(0xFF2E90FA);
  static const Color infoDeep = Color(0xFF175CD3);
  static const Color infoLight = Color(0xFFEFF8FF);
  static const Color infoBorder = Color(0xFFB2DDFF);
  static const Color infoIcon = Color(0xFF1570EF);

  static const Color titleColor = Color(0xFF101828);
  static const Color messageColor = Color(0xFF475467);
  static const Color closeButtonColor = Color(0xFF98A2B3);
  static const Color closeButtonHoverBg = Color(0xFFF2F4F7);

  static const Color cardBackground = Color(0xFFFFFFF8);
  static const Color cardShadow = Color(0xFF101828);
  static const double cardRadius = 18;
}

enum ToastType { success, error, warning, info }

extension ToastTypeExtension on ToastType {
  Color getPrimaryColor() {
    switch (this) {
      case ToastType.success:
        return ToastColors.successPrimary;
      case ToastType.error:
        return ToastColors.errorPrimary;
      case ToastType.warning:
        return ToastColors.warningPrimary;
      case ToastType.info:
        return ToastColors.infoPrimary;
    }
  }

  Color getDeepColor() {
    switch (this) {
      case ToastType.success:
        return ToastColors.successDeep;
      case ToastType.error:
        return ToastColors.errorDeep;
      case ToastType.warning:
        return ToastColors.warningDeep;
      case ToastType.info:
        return ToastColors.infoDeep;
    }
  }

  Color getLightColor() {
    switch (this) {
      case ToastType.success:
        return ToastColors.successLight;
      case ToastType.error:
        return ToastColors.errorLight;
      case ToastType.warning:
        return ToastColors.warningLight;
      case ToastType.info:
        return ToastColors.infoLight;
    }
  }

  Color getBorderColor() {
    switch (this) {
      case ToastType.success:
        return ToastColors.successBorder;
      case ToastType.error:
        return ToastColors.errorBorder;
      case ToastType.warning:
        return ToastColors.warningBorder;
      case ToastType.info:
        return ToastColors.infoBorder;
    }
  }

  Color getIconColor() {
    switch (this) {
      case ToastType.success:
        return ToastColors.successIcon;
      case ToastType.error:
        return ToastColors.errorIcon;
      case ToastType.warning:
        return ToastColors.warningIcon;
      case ToastType.info:
        return ToastColors.infoIcon;
    }
  }

  String getTitle() {
    switch (this) {
      case ToastType.success:
        return 'موفق';
      case ToastType.error:
        return 'خطا';
      case ToastType.warning:
        return 'هشدار';
      case ToastType.info:
        return 'اطلاعیه';
    }
  }

  IconData getIcon() {
    switch (this) {
      case ToastType.success:
        return Icons.check_rounded;
      case ToastType.error:
        return Icons.close_rounded;
      case ToastType.warning:
        return Icons.priority_high_rounded;
      case ToastType.info:
        return Icons.info_rounded;
    }
  }

  Duration getBaseDuration() {
    switch (this) {
      case ToastType.success:
        return const Duration(seconds: 5);
      case ToastType.info:
        return const Duration(seconds: 5);
      case ToastType.warning:
        return const Duration(seconds: 7);
      case ToastType.error:
        return const Duration(seconds: 8);
    }
  }
}

class _ToastItem {
  final String message;
  final ToastType type;
  final Duration duration;
  final VoidCallback onDismiss;

  _ToastItem({
    required this.message,
    required this.type,
    required this.duration,
    required this.onDismiss,
  });
}

Duration _calculateDuration(String message, ToastType type) {
  final baseDuration = type.getBaseDuration();
  final charCount = message.length;

  int extraSeconds = 0;
  if (charCount > 200) {
    extraSeconds = 4;
  } else if (charCount > 100) {
    extraSeconds = 2;
  }

  final lines = message.split('\n').length;
  final extraSecondsForLines = (lines - 1) * 0.8;

  final totalExtraSeconds = extraSeconds + extraSecondsForLines;
  final totalSeconds = baseDuration.inSeconds + totalExtraSeconds;
  final cappedSeconds = totalSeconds > 12 ? 12 : totalSeconds;

  return Duration(seconds: cappedSeconds.toInt());
}

// ═══════════════════════════════════════════════════════════════════════════
//  Progress
// ═══════════════════════════════════════════════════════════════════════════

class _ToastProgressBar extends StatefulWidget {
  final Duration duration;
  final Color color;
  final Color trackColor;
  final VoidCallback onComplete;
  final bool paused;

  const _ToastProgressBar({
    required this.duration,
    required this.color,
    required this.trackColor,
    required this.onComplete,
    this.paused = false,
  });

  @override
  State<_ToastProgressBar> createState() => _ToastProgressBarState();
}

class _ToastProgressBarState extends State<_ToastProgressBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: widget.duration, vsync: this);
    _animation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.linear),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete();
      }
    });
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant _ToastProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.paused != oldWidget.paused) {
      if (widget.paused) {
        _controller.stop();
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(ToastColors.cardRadius),
          ),
          child: SizedBox(
            height: 3.5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: widget.trackColor),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: _animation.value.clamp(0.0, 1.0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            widget.color.withValues(alpha: 0.55),
                            widget.color,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Toast card
// ═══════════════════════════════════════════════════════════════════════════

class _ToastWidget extends StatefulWidget {
  final String message;
  final ToastType type;
  final Duration duration;
  final VoidCallback onDismiss;

  const _ToastWidget({
    required this.message,
    required this.type,
    required this.duration,
    required this.onDismiss,
  });

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late AnimationController _pulseController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;

  bool _isHovering = false;
  bool _isCloseHovering = false;
  bool _isExiting = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 480),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1600),
      vsync: this,
    )..repeat(reverse: true);

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.55),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _pulseAnimation = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _startExitAnimation() {
    if (_isExiting) return;
    _isExiting = true;
    _pulseController.stop();
    _controller.reverse().then((_) {
      widget.onDismiss();
    });
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.type;
    final size = MediaQuery.sizeOf(context);
    final isDesktop = size.width >= 720;
    final isCompact = size.width < 480;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;

    final primaryColor = type.getPrimaryColor();
    final deepColor = type.getDeepColor();
    final lightColor = type.getLightColor();
    final borderColor = type.getBorderColor();
    final iconColor = type.getIconColor();

    // پایین سمت راست
    final right = isDesktop ? 28.0 : 14.0;
    final left = isDesktop ? null : 14.0;
    final bottom = (isDesktop ? 28.0 : 18.0) + bottomSafe;

    return Positioned(
      bottom: bottom,
      left: left,
      right: right,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: MouseRegion(
              onEnter: (_) => setState(() => _isHovering = true),
              onExit: (_) => setState(() => _isHovering = false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: isDesktop ? null : size.width - 28,
                constraints: BoxConstraints(
                  maxWidth: isDesktop
                      ? (isCompact ? size.width - 28 : 420)
                      : size.width - 28,
                  minWidth: isDesktop ? 320 : 0,
                ),
                transform: () {
                  final m = Matrix4.identity();
                  if (_isHovering) {
                    m.translateByDouble(0, -3, 0, 1);
                    m.scaleByDouble(1.015, 1.015, 1, 1);
                  }
                  return m;
                }(),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(ToastColors.cardRadius),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(ToastColors.cardRadius),
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.topStart,
                          end: AlignmentDirectional.bottomEnd,
                          colors: [
                            Colors.white.withValues(alpha: 0.96),
                            lightColor.withValues(alpha: 0.55),
                            Colors.white.withValues(alpha: 0.92),
                          ],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                        border: Border.all(
                          color: borderColor.withValues(alpha: 0.85),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: primaryColor.withValues(
                              alpha: _isHovering ? 0.28 : 0.18,
                            ),
                            blurRadius: _isHovering ? 32 : 22,
                            offset: const Offset(0, 12),
                            spreadRadius: -6,
                          ),
                          BoxShadow(
                            color: ToastColors.cardShadow.withValues(
                              alpha: _isHovering ? 0.12 : 0.08,
                            ),
                            blurRadius: _isHovering ? 24 : 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          // هاله تزئینی
                          PositionedDirectional(
                            end: -36,
                            top: -40,
                            child: IgnorePointer(
                              child: Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      primaryColor.withValues(alpha: 0.18),
                                      primaryColor.withValues(alpha: 0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // ریل تاکیدی شروع
                          PositionedDirectional(
                            start: 0,
                            top: 14,
                            bottom: 14,
                            child: Container(
                              width: 4,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    primaryColor.withValues(alpha: 0.35),
                                    primaryColor,
                                    deepColor,
                                    primaryColor.withValues(alpha: 0.35),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: primaryColor.withValues(alpha: 0.45),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                  isCompact ? 16 : 20,
                                  isCompact ? 14 : 16,
                                  isCompact ? 10 : 12,
                                  isCompact ? 12 : 14,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // آیکن پاد با پالس
                                    ScaleTransition(
                                      scale: _pulseAnimation,
                                      child: Container(
                                        width: isCompact ? 42 : 46,
                                        height: isCompact ? 42 : 46,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              primaryColor,
                                              deepColor,
                                            ],
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: primaryColor.withValues(
                                                alpha: 0.40,
                                              ),
                                              blurRadius: 14,
                                              offset: const Offset(0, 5),
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          type.getIcon(),
                                          color: Colors.white,
                                          size: isCompact ? 22 : 24,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: isCompact ? 12 : 14),
                                    Expanded(
                                      child: SelectionContainer.disabled(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    type.getTitle(),
                                                    style: TextStyle(
                                                      fontFamily: 'Vazirmatn',
                                                      fontSize:
                                                          isCompact ? 14.5 : 15.5,
                                                      fontWeight: FontWeight.w800,
                                                      color: deepColor,
                                                      height: 1.25,
                                                      letterSpacing: -0.2,
                                                      decoration:
                                                          TextDecoration.none,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: primaryColor
                                                        .withValues(alpha: 0.12),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      99,
                                                    ),
                                                    border: Border.all(
                                                      color: primaryColor
                                                          .withValues(
                                                        alpha: 0.22,
                                                      ),
                                                    ),
                                                  ),
                                                  child: Text(
                                                    _statusChipLabel(type),
                                                    style: TextStyle(
                                                      fontFamily: 'Vazirmatn',
                                                      fontSize: 10.5,
                                                      fontWeight: FontWeight.w700,
                                                      color: iconColor,
                                                      height: 1,
                                                      decoration:
                                                          TextDecoration.none,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              widget.message,
                                              style: TextStyle(
                                                fontFamily: 'Vazirmatn',
                                                fontSize: isCompact ? 13 : 13.5,
                                                fontWeight: FontWeight.w500,
                                                color: ToastColors.messageColor,
                                                height: 1.55,
                                                decoration: TextDecoration.none,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    _buildCloseButton(iconColor),
                                  ],
                                ),
                              ),
                              _ToastProgressBar(
                                duration: widget.duration,
                                color: primaryColor,
                                trackColor:
                                    primaryColor.withValues(alpha: 0.10),
                                paused: _isHovering,
                                onComplete: _startExitAnimation,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _statusChipLabel(ToastType type) {
    switch (type) {
      case ToastType.success:
        return 'انجام شد';
      case ToastType.error:
        return 'ناموفق';
      case ToastType.warning:
        return 'توجه';
      case ToastType.info:
        return 'پیام';
    }
  }

  Widget _buildCloseButton(Color accent) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isCloseHovering = true),
      onExit: (_) => setState(() => _isCloseHovering = false),
      child: GestureDetector(
        onTap: _startExitAnimation,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _isCloseHovering
                ? ToastColors.closeButtonHoverBg
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _isCloseHovering
                  ? accent.withValues(alpha: 0.25)
                  : Colors.transparent,
            ),
          ),
          child: Icon(
            Icons.close_rounded,
            size: 18,
            color: _isCloseHovering
                ? ToastColors.titleColor
                : ToastColors.closeButtonColor,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  Service
// ═══════════════════════════════════════════════════════════════════════════

class ToastService {
  static final ToastService _instance = ToastService._internal();
  factory ToastService() => _instance;
  ToastService._internal();

  final List<_ToastItem> _queue = [];
  bool _isShowing = false;
  OverlayEntry? _currentEntry;
  Timer? _hideTimer;
  String? _lastMessageKey;

  OverlayState? get _overlayState => DialogService().overlayState;

  void showSuccess(BuildContext context, String message, {Duration? duration}) {
    _addToQueue(
      context: context,
      message: message,
      type: ToastType.success,
      duration: duration ?? _calculateDuration(message, ToastType.success),
    );
  }

  void showError(BuildContext context, String message, {Duration? duration}) {
    _addToQueue(
      context: context,
      message: message,
      type: ToastType.error,
      duration: duration ?? _calculateDuration(message, ToastType.error),
    );
  }

  void showWarning(BuildContext context, String message, {Duration? duration}) {
    _addToQueue(
      context: context,
      message: message,
      type: ToastType.warning,
      duration: duration ?? _calculateDuration(message, ToastType.warning),
    );
  }

  void showInfo(BuildContext context, String message, {Duration? duration}) {
    _addToQueue(
      context: context,
      message: message,
      type: ToastType.info,
      duration: duration ?? _calculateDuration(message, ToastType.info),
    );
  }

  void showSuccessGlobal(String message, {Duration? duration}) {
    _addToQueueGlobal(
      message: message,
      type: ToastType.success,
      duration: duration ?? _calculateDuration(message, ToastType.success),
    );
  }

  void showErrorGlobal(String message, {Duration? duration}) {
    _addToQueueGlobal(
      message: message,
      type: ToastType.error,
      duration: duration ?? _calculateDuration(message, ToastType.error),
    );
  }

  void showWarningGlobal(String message, {Duration? duration}) {
    _addToQueueGlobal(
      message: message,
      type: ToastType.warning,
      duration: duration ?? _calculateDuration(message, ToastType.warning),
    );
  }

  void showInfoGlobal(String message, {Duration? duration}) {
    _addToQueueGlobal(
      message: message,
      type: ToastType.info,
      duration: duration ?? _calculateDuration(message, ToastType.info),
    );
  }

  void _addToQueue({
    required BuildContext context,
    required String message,
    required ToastType type,
    required Duration duration,
  }) {
    if (message.trim().isEmpty) return;

    final messageKey = '$message|${type.toString()}';
    if (messageKey == _lastMessageKey) return;
    _lastMessageKey = messageKey;

    _queue.add(
      _ToastItem(
        message: message,
        type: type,
        duration: duration,
        onDismiss: () {
          _hideCurrentAndShowNext();
        },
      ),
    );

    if (!_isShowing && _queue.isNotEmpty) {
      _showNext();
    }
  }

  void _addToQueueGlobal({
    required String message,
    required ToastType type,
    required Duration duration,
  }) {
    if (message.trim().isEmpty) return;

    final messageKey = '$message|${type.toString()}';
    if (messageKey == _lastMessageKey) return;
    _lastMessageKey = messageKey;

    _queue.add(
      _ToastItem(
        message: message,
        type: type,
        duration: duration,
        onDismiss: () {
          _hideCurrentAndShowNext();
        },
      ),
    );

    if (!_isShowing && _queue.isNotEmpty) {
      if (_overlayState != null) {
        _showNext();
      } else {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (_overlayState != null && _queue.isNotEmpty && !_isShowing) {
            _showNext();
          } else {
            // Fallback: اگر Overlay آماده نباشد حداقل پیام را لاگ کن
            // (بنر خطای فرم ورود جداگانه نشان داده می‌شود).
            final pending = _queue.isNotEmpty ? _queue.first.message : '';
            debugPrint(
              '⚠️ ToastService: Overlay not available — $pending',
            );
          }
        });
      }
    }
  }

  void _showNext() {
    if (_queue.isEmpty) {
      _isShowing = false;
      _lastMessageKey = null;
      return;
    }

    _isShowing = true;
    final item = _queue.removeAt(0);

    try {
      final overlay = _overlayState;
      if (overlay == null) {
        _isShowing = false;
        debugPrint('⚠️ ToastService: Overlay not available');
        _showNextWithRetry();
        return;
      }

      final entry = OverlayEntry(
        builder: (context) => _ToastWidget(
          message: item.message,
          type: item.type,
          duration: item.duration,
          onDismiss: () {
            item.onDismiss();
          },
        ),
      );

      _currentEntry = entry;
      overlay.insert(entry);

      _hideTimer = Timer(item.duration + const Duration(milliseconds: 500), () {
        _hideCurrentAndShowNext();
      });
    } catch (e) {
      _isShowing = false;
      debugPrint('⚠️ ToastService Error: $e');
      _showNextWithRetry();
    }
  }

  void _showNextWithRetry() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_overlayState != null && _queue.isNotEmpty && !_isShowing) {
        _showNext();
      }
    });
  }

  void _hideCurrentAndShowNext() {
    _hideTimer?.cancel();
    _hideTimer = null;

    if (_currentEntry != null) {
      try {
        _currentEntry?.remove();
      } catch (e) {
        debugPrint('⚠️ ToastService remove error: $e');
      }
      _currentEntry = null;
    }

    _isShowing = false;

    if (_queue.isNotEmpty) {
      _showNextWithRetry();
    } else {
      _lastMessageKey = null;
    }
  }

  void dispose() {
    _hideTimer?.cancel();
    _hideTimer = null;
    try {
      _currentEntry?.remove();
    } catch (_) {}
    _currentEntry = null;
    _queue.clear();
    _isShowing = false;
    _lastMessageKey = null;
  }
}
