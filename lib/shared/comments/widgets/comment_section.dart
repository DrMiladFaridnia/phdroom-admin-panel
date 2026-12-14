// lib/app/widgets/comments/comment_section.dart
//
// فهرست نظرات با ثبت/پاسخ اینلاین (بدون پاپ‌آپ دوتایی) و درخت پاسخ‌ها.

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/comments/models/comment/comment_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/comments/services/comment/comment_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/comments/widgets/content_like_button.dart';

/// بخش نظرات درون‌صفحه‌ای (دوره / خبر).
class CommentSection extends StatefulWidget {
  const CommentSection({
    super.key,
    required this.moduleName,
    required this.targetId,
    this.title = 'نظرات کاربران',
    this.compact = false,
    this.service,
  });

  final String moduleName;
  final int targetId;
  final String title;
  final bool compact;
  final CommentService? service;

  @override
  State<CommentSection> createState() => CommentSectionState();
}

class CommentSectionState extends State<CommentSection> {
  late final CommentService _service = widget.service ?? CommentService();
  final GlobalKey _composerKey = GlobalKey();
  List<CommentItem> _items = const [];
  bool _loading = true;
  String _error = '';

  bool _composerOpen = false;
  int? _replyParentId;
  String? _replyToName;
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _busy = false;
  String? _composeError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CommentSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetId != widget.targetId ||
        oldWidget.moduleName != widget.moduleName) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    final result = await _service.listApproved(
      moduleName: widget.moduleName,
      targetId: widget.targetId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      setState(() {
        _items = (result['data'] as List<CommentItem>?) ?? const [];
        _loading = false;
      });
    } else {
      setState(() {
        _error = (result['error'] as String?) ?? 'خطا در دریافت نظرات';
        _loading = false;
      });
    }
  }

  /// باز کردن تکست‌باکس همین‌جا (از دکمهٔ بالای صفحه / ثبت نظر).
  void beginCompose({int? parentId, String? replyToName}) {
    setState(() {
      _composerOpen = true;
      _replyParentId = parentId;
      _replyToName = replyToName;
      _composeError = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _composerKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
          alignment: 0.2,
        );
      }
      _focus.requestFocus();
    });
  }

  void _closeComposer() {
    setState(() {
      _composerOpen = false;
      _replyParentId = null;
      _replyToName = null;
      _composeError = null;
      _controller.clear();
    });
    _focus.unfocus();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.length < 2) {
      setState(() => _composeError = 'متن نظر را کامل‌تر بنویسید.');
      return;
    }
    if (_busy) return;
    setState(() {
      _busy = true;
      _composeError = null;
    });
    final result = await _service.create(
      moduleName: widget.moduleName,
      targetId: widget.targetId,
      comment: text,
      parentId: _replyParentId,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (result['success'] == true) {
      ToastService().showSuccessGlobal(
        (result['message'] as String?) ??
            'نظر شما ثبت شد و پس از تایید نمایش داده می‌شود',
      );
      _closeComposer();
      await _load();
      return;
    }
    setState(
      () => _composeError =
          (result['error'] as String?) ?? 'ثبت نظر ناموفق بود',
    );
  }

  @override
  Widget build(BuildContext context) {
    final border = context.divider;
    final card = context.cardBackground;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(widget.compact ? 16 : 20),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(widget.compact ? 16 : 18),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: widget.compact ? 16 : 20,
                    fontWeight: FontWeight.w800,
                    color: context.onSurface,
                  ),
                ),
              ),
              ContentLikeButton(
                moduleName: widget.moduleName,
                targetId: widget.targetId,
                style: widget.compact
                    ? ContentLikeStyle.iconCount
                    : ContentLikeStyle.outlined,
                service: _service,
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => beginCompose(),
                icon: const Icon(Icons.add_comment_outlined, size: 18),
                label: Text(
                  widget.compact ? 'نظر' : 'ثبت نظر',
                  style: const TextStyle(fontFamily: DialogKit.font),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _loading
                ? 'در حال بارگذاری…'
                : _items.isEmpty
                    ? 'هنوز نظری برای این مورد تایید نشده است.'
                    : 'بر اساس ${commentFaCount(_items.length)} نظر تاییدشده',
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12.5,
              color: context.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (_composerOpen) ...[
            const SizedBox(height: 14),
            KeyedSubtree(
              key: _composerKey,
              child: _InlineComposer(
                controller: _controller,
                focusNode: _focus,
                busy: _busy,
                error: _composeError,
                replyToName: _replyToName,
                onCancel: _closeComposer,
                onSubmit: _submit,
                onChanged: () {
                  if (_composeError != null) {
                    setState(() => _composeError = null);
                  }
                },
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                _error,
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  color: context.error,
                ),
              ),
            )
          else
            CommentThreadList(
              items: _items,
              compact: widget.compact,
              onReply: (item) => beginCompose(
                parentId: item.id,
                replyToName: item.authorName,
              ),
            ),
        ],
      ),
    );
  }
}

class _InlineComposer extends StatelessWidget {
  const _InlineComposer({
    required this.controller,
    required this.focusNode,
    required this.busy,
    required this.onCancel,
    required this.onSubmit,
    required this.onChanged,
    this.error,
    this.replyToName,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool busy;
  final String? error;
  final String? replyToName;
  final VoidCallback onCancel;
  final VoidCallback onSubmit;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final isReply = replyToName != null && replyToName!.trim().isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.primary.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                isReply ? Icons.reply_rounded : Icons.edit_note_rounded,
                size: 18,
                color: context.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isReply
                      ? 'پاسخ به ${replyToName!.trim()}'
                      : 'نظر جدید',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: context.onSurface,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'بستن',
                onPressed: busy ? null : onCancel,
                icon: const Icon(Icons.close_rounded, size: 18),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: !busy,
            minLines: 3,
            maxLines: 6,
            onChanged: (_) => onChanged(),
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 13.5,
              height: 1.6,
              color: context.onSurface,
            ),
            decoration: InputDecoration(
              hintText: isReply
                  ? 'پاسخ خود را بنویسید…'
                  : 'نظر خود را همین‌جا بنویسید…',
              hintStyle: TextStyle(
                fontFamily: DialogKit.font,
                color: context.onSurfaceVariant,
              ),
              filled: true,
              fillColor: context.cardBackground,
              errorText: error,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: context.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: context.divider),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: context.primary, width: 1.4),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              TextButton(
                onPressed: busy ? null : onCancel,
                child: const Text(
                  'انصراف',
                  style: TextStyle(fontFamily: DialogKit.font),
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: busy ? null : onSubmit,
                icon: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
                label: Text(
                  isReply ? 'ارسال پاسخ' : 'ارسال نظر',
                  style: const TextStyle(fontFamily: DialogKit.font),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class CommentThreadList extends StatelessWidget {
  const CommentThreadList({
    super.key,
    required this.items,
    required this.onReply,
    this.compact = false,
    this.scrollable = false,
  });

  final List<CommentItem> items;
  final ValueChanged<CommentItem> onReply;
  final bool compact;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(
          children: [
            Icon(
              IconsaxPlusLinear.message,
              size: 36,
              color: context.primary.withValues(alpha: 0.45),
            ),
            const SizedBox(height: 10),
            Text(
              'هنوز نظری تایید نشده است.',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: !scrollable,
      physics: scrollable
          ? const AlwaysScrollableScrollPhysics()
          : const NeverScrollableScrollPhysics(),
      padding: scrollable
          ? const EdgeInsets.fromLTRB(16, 0, 16, 16)
          : EdgeInsets.zero,
      itemCount: items.length,
      separatorBuilder: (_, __) => SizedBox(height: compact ? 10 : 14),
      itemBuilder: (context, index) {
        final item = items[index];
        return _CommentCard(
          item: item,
          compact: compact,
          depth: 0,
          onReply: onReply,
        );
      },
    );
  }
}

class _CommentCard extends StatelessWidget {
  const _CommentCard({
    required this.item,
    required this.onReply,
    required this.depth,
    this.compact = false,
    this.replyToName,
  });

  final CommentItem item;
  final ValueChanged<CommentItem> onReply;
  final int depth;
  final bool compact;
  final String? replyToName;

  @override
  Widget build(BuildContext context) {
    final indent = depth == 0 ? 0.0 : (compact ? 12.0 : 16.0) * depth;
    return Padding(
      padding: EdgeInsetsDirectional.only(start: indent),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(compact ? 12 : 16),
        decoration: BoxDecoration(
          color: depth == 0
              ? context.surfaceContainerHighest.withValues(alpha: 0.35)
              : context.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: depth == 0
                ? context.divider
                : context.primary.withValues(alpha: 0.18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: compact ? 15 : 18,
                  backgroundColor: context.primary.withValues(alpha: 0.12),
                  child: Icon(
                    IconsaxPlusLinear.user,
                    size: compact ? 15 : 17,
                    color: context.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.authorName,
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: context.onSurface,
                        ),
                      ),
                      if (replyToName != null && replyToName!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            'در پاسخ به $replyToName',
                            style: TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: context.primary,
                            ),
                          ),
                        )
                      else if (item.createdAt != null)
                        Text(
                          commentFaDate(item.createdAt),
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 11.5,
                            color: context.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (depth < 2)
                  TextButton(
                    onPressed: () => onReply(item),
                    child: const Text(
                      'پاسخ',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.comment,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                height: 1.7,
                color: context.onSurfaceVariant,
              ),
            ),
            if (item.replies.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...item.replies.map(
                (reply) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _CommentCard(
                    item: reply,
                    compact: true,
                    depth: depth + 1,
                    replyToName: item.authorName,
                    onReply: onReply,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// نوار پایین استوری: لایک + اینپوت مستقیم نظر (بدون دیالوگ).
class StoryEngagementBar extends StatefulWidget {
  const StoryEngagementBar({
    super.key,
    required this.storyId,
    this.service,
    this.onFocusChanged,
  });

  final int storyId;
  final CommentService? service;
  final ValueChanged<bool>? onFocusChanged;

  @override
  State<StoryEngagementBar> createState() => _StoryEngagementBarState();
}

class _StoryEngagementBarState extends State<StoryEngagementBar> {
  late final CommentService _service = widget.service ?? CommentService();
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _busy = false;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_syncExpand);
    _controller.addListener(_syncExpand);
  }

  void _syncExpand() {
    // فقط بعد از نوشتن اولین حرف فول می‌شود و دکمهٔ ارسال می‌آید.
    final next = _controller.text.trim().isNotEmpty;
    widget.onFocusChanged?.call(_focus.hasFocus);
    if (next != _expanded && mounted) setState(() => _expanded = next);
  }

  @override
  void dispose() {
    _focus.removeListener(_syncExpand);
    _controller.removeListener(_syncExpand);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.length < 2 || _busy) return;
    setState(() => _busy = true);
    final result = await _service.create(
      moduleName: CommentModules.story,
      targetId: widget.storyId,
      comment: text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (result['success'] == true) {
      _controller.clear();
      _focus.unfocus();
      ToastService().showSuccessGlobal(
        (result['message'] as String?) ??
            'نظر شما ثبت شد و پس از تایید نمایش داده می‌شود',
      );
      if (mounted) await _openCommentsSheet();
      return;
    }
    ToastService().showErrorGlobal(
      (result['error'] as String?) ?? 'ثبت نظر ناموفق بود',
    );
  }

  Future<void> _openCommentsSheet() async {
    widget.onFocusChanged?.call(true);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottom = MediaQuery.viewInsetsOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: DraggableScrollableSheet(
            initialChildSize: 0.62,
            minChildSize: 0.4,
            maxChildSize: 0.92,
            builder: (context, scrollController) {
              return Material(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    CommentSection(
                      moduleName: CommentModules.story,
                      targetId: widget.storyId,
                      title: 'نظرات',
                      compact: true,
                      service: _service,
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
    if (mounted) widget.onFocusChanged?.call(false);
  }

  @override
  Widget build(BuildContext context) {
    // تم اینپوت اپ را خنثی می‌کنیم تا باکس دوتایی/زشت ساخته نشود.
    final fieldTheme = Theme.of(context).copyWith(
      inputDecorationTheme: const InputDecorationTheme(
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        filled: false,
        isDense: true,
        contentPadding: EdgeInsets.zero,
      ),
    );
    // استایل ماکت: فیلد نظر + فهرست نظرات + قلب.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            constraints: BoxConstraints(
              minHeight: 44,
              maxHeight: _expanded ? 108 : 44,
            ),
            padding: const EdgeInsetsDirectional.only(
              start: 16,
              end: 8,
              top: 4,
              bottom: 4,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.55),
                width: 1.2,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Theme(
                    data: fieldTheme,
                    child: TextField(
                      controller: _controller,
                      focusNode: _focus,
                      enabled: !_busy,
                      maxLines: _expanded ? 3 : 1,
                      minLines: 1,
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 14,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                      cursorColor: Colors.white,
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: 'نظر بنویسید...',
                        hintStyle: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 13.5,
                          color: Colors.white.withValues(alpha: 0.65),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                ),
                if (_expanded) ...[
                  const SizedBox(width: 4),
                  Material(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _busy ? null : _send,
                      child: SizedBox(
                        width: 36,
                        height: 36,
                        child: _busy
                            ? const Padding(
                                padding: EdgeInsets.all(8),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.send_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: Colors.white.withValues(alpha: 0.14),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _openCommentsSheet,
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.chat_bubble_outline_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ContentLikeButton(
          moduleName: CommentModules.story,
          targetId: widget.storyId,
          style: ContentLikeStyle.story,
          service: _service,
        ),
      ],
    );
  }
}

/// سازگاری با نام قبلی — همان نوار تعامل استوری.
class StoryCommentInputBox extends StatelessWidget {
  const StoryCommentInputBox({
    super.key,
    required this.storyId,
    this.service,
    this.onBeforeOpen,
    this.onAfterClose,
  });

  final int storyId;
  final CommentService? service;
  final VoidCallback? onBeforeOpen;
  final VoidCallback? onAfterClose;

  @override
  Widget build(BuildContext context) {
    return StoryEngagementBar(
      storyId: storyId,
      service: service,
      onFocusChanged: (focused) {
        if (focused) {
          onBeforeOpen?.call();
        } else {
          onAfterClose?.call();
        }
      },
    );
  }
}

String commentFaDate(DateTime? dt) {
  if (dt == null) return '';
  return DateHelper.toPersianDateShort(dt);
}

String commentFaCount(int n) => NumberHelper.toPersian(n);
