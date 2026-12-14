// lib/app/widgets/comments/content_like_button.dart
//
// دکمه لایک مشترک برای دوره / خبر / استوری.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/comments/models/comment/comment_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/comments/services/comment/comment_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';

enum ContentLikeStyle {
  /// نوار اکشن خبر (آیکن + شمارنده)
  iconCount,

  /// فقط آیکن دایره‌ای (ردیف اکشن خبر)
  iconOnly,

  /// قرص «پسندیدن»
  pill,

  /// دکمه متن‌دار کنار نظرات دوره
  outlined,

  /// روی استوری (روی پس‌زمینه تیره)
  story,
}

class ContentLikeButton extends StatefulWidget {
  const ContentLikeButton({
    super.key,
    required this.moduleName,
    required this.targetId,
    this.style = ContentLikeStyle.iconCount,
    this.service,
    this.onChanged,
  });

  final String moduleName;
  final int targetId;
  final ContentLikeStyle style;
  final CommentService? service;
  final ValueChanged<ContentLikeState>? onChanged;

  @override
  State<ContentLikeButton> createState() => _ContentLikeButtonState();
}

class _ContentLikeButtonState extends State<ContentLikeButton> {
  late final CommentService _service = widget.service ?? CommentService();
  ContentLikeState _state = const ContentLikeState(
    moduleName: '',
    targetId: 0,
    likesCount: 0,
    liked: false,
  );
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ContentLikeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.moduleName != widget.moduleName ||
        oldWidget.targetId != widget.targetId) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final result = await _service.likeState(
      moduleName: widget.moduleName,
      targetId: widget.targetId,
    );
    if (!mounted) return;
    if (result['success'] == true && result['data'] is ContentLikeState) {
      setState(() {
        _state = result['data'] as ContentLikeState;
        _loading = false;
      });
      widget.onChanged?.call(_state);
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _toggle() async {
    if (_busy) return;
    setState(() => _busy = true);

    // optimistic
    final prev = _state;
    final nextCount = prev.liked ? prev.likesCount - 1 : prev.likesCount + 1;
    final optimistic = prev.copyWith(
      liked: !prev.liked,
      likesCount: nextCount < 0 ? 0 : nextCount,
    );
    setState(() => _state = optimistic);

    final result = await _service.toggleLike(
      moduleName: widget.moduleName,
      targetId: widget.targetId,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (result['success'] == true && result['data'] is ContentLikeState) {
      final next = result['data'] as ContentLikeState;
      setState(() => _state = next);
      widget.onChanged?.call(next);
      return;
    }

    setState(() => _state = prev);
    final err = (result['error'] as String?) ?? '';
    final lower = err.toLowerCase();
    final needsAuth = lower.contains('401') ||
        err.contains('وارد') ||
        err.contains('احراز') ||
        err.contains('لاگین') ||
        err.contains('authenticated') ||
        err.contains('Unauthorized');
    ToastService().showErrorGlobal(
      needsAuth
          ? 'برای پسندیدن باید وارد حساب شوید'
          : (err.isEmpty ? 'امکان ثبت لایک نیست' : err),
    );
  }

  String get _countLabel {
    if (_state.likesCount <= 0) return '';
    return NumberHelper.toPersian(_state.likesCount);
  }

  @override
  Widget build(BuildContext context) {
    switch (widget.style) {
      case ContentLikeStyle.pill:
        return _buildPill(context);
      case ContentLikeStyle.outlined:
        return _buildOutlined(context);
      case ContentLikeStyle.story:
        return _buildStory(context);
      case ContentLikeStyle.iconOnly:
        return _buildIconOnly(context);
      case ContentLikeStyle.iconCount:
        return _buildIconCount(context);
    }
  }

  Widget _buildIconOnly(BuildContext context) {
    final color = _state.liked ? context.error : context.onSurfaceVariant;
    return Material(
      color: context.surfaceContainerHighest.withValues(alpha: 0.55),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: _loading ? null : _toggle,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(
            _state.liked
                ? Icons.favorite_rounded
                : Icons.favorite_outline_rounded,
            size: 20,
            color: color,
          ),
        ),
      ),
    );
  }

  Widget _buildIconCount(BuildContext context) {
    final color = _state.liked ? context.error : context.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: _loading ? null : _toggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _state.liked ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
              size: 20,
              color: color,
            ),
            if (_countLabel.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                _countLabel,
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPill(BuildContext context) {
    final color = _state.liked ? context.error : context.onSurfaceVariant;
    return Material(
      color: context.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: _loading ? null : _toggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _state.liked
                    ? Icons.favorite_rounded
                    : Icons.favorite_outline_rounded,
                size: 18,
                color: color,
              ),
              const SizedBox(width: 8),
              Text(
                _state.likesCount > 0
                    ? '${_countLabel} پسندیدن'
                    : 'پسندیدن',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOutlined(BuildContext context) {
    final color = _state.liked ? context.error : context.primary;
    return OutlinedButton.icon(
      onPressed: _loading || _busy ? null : _toggle,
      icon: Icon(
        _state.liked ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
        size: 18,
        color: color,
      ),
      label: Text(
        _state.likesCount > 0 ? 'پسندیدن ($_countLabel)' : 'پسندیدن',
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: color.withValues(alpha: 0.35)),
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildStory(BuildContext context) {
    // ماکت استوری: فقط قلب outline سفید — بدون پس‌زمینهٔ دایره و بدون شیر.
    final color = _state.liked
        ? const Color(0xFFFF5A7A)
        : Colors.white.withValues(alpha: 0.95);
    return IconButton(
      onPressed: _loading ? null : _toggle,
      tooltip: _state.liked ? 'برداشتن پسند' : 'پسندیدن',
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 44, height: 44),
      icon: Icon(
        _state.liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        size: 28,
        color: color,
      ),
    );
  }
}
