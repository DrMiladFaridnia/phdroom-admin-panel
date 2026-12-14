part of '_topbar.dart';

class NotificationIconButton extends StatefulWidget {
  const NotificationIconButton({super.key});

  @override
  State<NotificationIconButton> createState() => _NotificationIconButtonState();
}

class _NotificationIconButtonState extends State<NotificationIconButton> {
  final SystemCoreService _service = SystemCoreService();
  final GlobalKey _btnKey = GlobalKey();

  static const int _maxVisible = 6;

  List<Map<String, dynamic>> _notifications = const [];
  int _unreadCount = 0;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    if (!mounted) return;

    final notifResult = await _service.getNotifications(page: 1);
    final countResult = await _service.getUnreadNotificationCount();

    if (!mounted) return;

    if (notifResult['success'] == true) {
      final results = notifResult['results'];
      final list = <Map<String, dynamic>>[
        for (final item in (results is List ? results : const []))
          if (item is Map) Map<String, dynamic>.from(item),
      ];
      final count = countResult['success'] == true && countResult['count'] is int
          ? countResult['count'] as int
          : 0;
      setState(() {
        _notifications = list.take(_maxVisible).toList();
        // باگ ۱۵ — لیست خالی نباید بَجِ کهنه را نگه دارد.
        _unreadCount = list.isEmpty ? 0 : count;
      });
    } else {
      setState(() {
        _notifications = const [];
        _unreadCount = 0;
      });
    }
  }

  IconData _iconForType(int? type) {
    switch (type) {
      case 2:
        return Icons.warning_amber_rounded;
      case 3:
        return Icons.check_circle_outline_rounded;
      case 4:
        return Icons.error_outline_rounded;
      case 5:
        return Icons.priority_high_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  Color _colorForType(BuildContext context, int? type) {
    switch (type) {
      case 2:
        return context.warning;
      case 3:
        return context.success;
      case 4:
        return context.error;
      case 5:
        return context.error;
      default:
        return Theme.of(context).colorScheme.primary;
    }
  }

  String _timeText(Map<String, dynamic> n) {
    final raw = n['created_at'];
    if (raw is String && raw.isNotEmpty) {
      final dt = DateHelper.parseApi(raw);
      if (dt != null) return DateHelper.toPersianTime(dt);
    }
    return '';
  }

  int? _typeOf(Map<String, dynamic> n) {
    final t = n['type'];
    if (t is int) return t;
    return int.tryParse('$t');
  }

  Future<void> _openPanel() async {
    if (_open) return;
    _open = true;
    try {
      // اگر API گیر کند، پنل هرگز باز نمی‌شد و `_open` قفل می‌ماند.
      try {
        await _loadAll().timeout(const Duration(seconds: 8));
      } catch (_) {}
      if (!mounted) return;

      final box = _btnKey.currentContext?.findRenderObject() as RenderBox?;
      final overlayBox =
          Overlay.of(context).context.findRenderObject() as RenderBox?;
      final screen = MediaQuery.sizeOf(context);
      final panelW = screen.width < 420
          ? (screen.width - 24).clamp(280.0, 360.0)
          : 360.0;

      double top = 64;
      double left = 12;
      if (box != null && overlayBox != null) {
        final origin = box.localToGlobal(Offset.zero, ancestor: overlayBox);
        top = origin.dy + box.size.height + 10;
        // پنل را نسبت به دکمه تراز می‌کنیم؛ در صورت بیرون‌زدن، به لبه می‌چسبانیم.
        left = origin.dx + box.size.width - panelW;
        left = left.clamp(12.0, screen.width - panelW - 12);
        if (top + 420 > screen.height) {
          top = (origin.dy - 420).clamp(12.0, screen.height - 100);
        }
      }

      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'notifications',
        barrierColor: Colors.black.withValues(alpha: 0.18),
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (ctx, anim, secondary) {
          return SafeArea(
            child: Stack(
              children: [
                Positioned(
                  top: top,
                  left: left,
                  child: Material(
                    color: Colors.transparent,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: panelW,
                        maxHeight: screen.height - top - 24,
                      ),
                      child: _NotifPanel(
                        notifications: _notifications,
                        unreadCount: _unreadCount,
                        iconForType: _iconForType,
                        colorForType: (t) => _colorForType(ctx, t),
                        timeText: _timeText,
                        typeOf: _typeOf,
                        onClose: () => Navigator.of(ctx).maybePop(),
                        onViewAll: () {
                          Navigator.of(ctx).maybePop();
                          _goToNotifications();
                        },
                        onTapItem: (n) async {
                          Navigator.of(ctx).maybePop();
                          await _handleNotificationTap(n);
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        transitionBuilder: (ctx, anim, secondary, child) {
          final curved = CurvedAnimation(
            parent: anim,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      );
    } finally {
      _open = false;
    }
  }

  int? _asInt(Object? v) {
    if (v is int) return v;
    return int.tryParse('$v');
  }

  Future<void> _markReadQuiet(int? id, bool isRead) async {
    if (id is int && !isRead) {
      await _service.markNotificationRead(id);
    }
  }

  Future<void> _handleNotificationTap(Map<String, dynamic> n) async {
    final id = _asInt(n['id']);
    final isRead = n['is_read'] == true;
    final payload = n['payload'];
    final isMatchRequest =
        payload is Map && payload['kind'] == 'match_request';
    final requestId =
        isMatchRequest ? _asInt(payload['request_id']) : null;

    if (isMatchRequest && requestId != null) {
      final customerScope =
          ((Provider.of<AuthProvider>(context, listen: false)).userType == 'customer');
      final res = await _service.getRequestStatus(
        requestId,
        customerScope: customerScope,
      );
      if (!mounted) return;
      if (res['success'] == true) {
        final data = res['data'];
        final decided = data is Map && data['is_decided'] == true;
        if (decided) {
          final label = (data['status_label'] ?? '').toString().trim();
          ToastService().showInfo(
            context,
            label.isEmpty
                ? 'این درخواست قبلاً تصمیم‌گیری شده است'
                : 'وضعیت این درخواست «$label» است و دیگر در تحلیل دو نفره قابل مشاهده نیست',
          );
          await _markReadQuiet(id, isRead);
          if (mounted) await _loadAll();
          return;
        }
        final aId = _asInt(data['customer_a_id']) ??
            (isMatchRequest ? _asInt(payload['customer_a_id']) : null);
        final bId = _asInt(data['customer_b_id']) ??
            (isMatchRequest ? _asInt(payload['customer_b_id']) : null);
        if (aId != null && bId != null) {
          await _markReadQuiet(id, isRead);
          if (!mounted) return;
          context.go(
            '/customer-dashboard/pair-analysis',
            extra: PairAnalysisArgs(customerAId: aId, customerBId: bId),
          );
          return;
        }
      }
      ToastService().showError(context, 'خطا در بررسی وضعیت درخواست');
      await _markReadQuiet(id, isRead);
      if (mounted) await _loadAll();
      return;
    }

    final route = resolveNotificationRoute(context, n);
    await _markReadQuiet(id, isRead);
    if (!mounted) return;
    if (route != null && route.isNotEmpty) {
      context.go(route);
      return;
    }
    if (mounted) await _loadAll();
  }

  void _goToNotifications() {
    context.go(kNotificationsInboxRoute);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      key: _btnKey,
      color: Colors.transparent,
      child: InkWell(
        onTap: _openPanel,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.primary.withValues(alpha: 0.12)),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                size: 22,
                color: cs.primary,
              ),
              if (_unreadCount > 0)
                Positioned(
                  top: -4,
                  left: -4,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 16),
                    height: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: cs.error,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text(
                      NumberHelper.toPersian(_unreadCount),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotifPanel extends StatelessWidget {
  const _NotifPanel({
    required this.notifications,
    required this.unreadCount,
    required this.iconForType,
    required this.colorForType,
    required this.timeText,
    required this.typeOf,
    required this.onClose,
    required this.onViewAll,
    required this.onTapItem,
  });

  final List<Map<String, dynamic>> notifications;
  final int unreadCount;
  final IconData Function(int?) iconForType;
  final Color Function(int?) colorForType;
  final String Function(Map<String, dynamic>) timeText;
  final int? Function(Map<String, dynamic>) typeOf;
  final VoidCallback onClose;
  final VoidCallback onViewAll;
  final Future<void> Function(Map<String, dynamic>) onTapItem;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      width: 360,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    cs.primary.withValues(alpha: 0.10),
                    cs.primary.withValues(alpha: 0.02),
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.notifications_active_rounded,
                      size: 18,
                      color: cs.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'اعلان‌ها',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          unreadCount > 0
                              ? '${NumberHelper.toPersian(unreadCount)} خوانده‌نشده'
                              : 'همه خوانده شده‌اند',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'بستن',
                    onPressed: onClose,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (notifications.isEmpty)
              Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 36,
                      color: cs.onSurfaceVariant.withValues(alpha: 0.45),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'اعلان جدیدی نیست',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  itemCount: notifications.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 4),
                  itemBuilder: (context, i) {
                    final n = notifications[i];
                    final t = typeOf(n);
                    return _SoftNotifTile(
                      notification: n,
                      icon: iconForType(t),
                      iconColor: colorForType(t),
                      timeText: timeText(n),
                      onTap: () => onTapItem(n),
                    );
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: onViewAll,
                  style: TextButton.styleFrom(
                    foregroundColor: cs.primary,
                    backgroundColor: cs.primary.withValues(alpha: 0.08),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'مشاهده همه اعلان‌ها',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoftNotifTile extends StatelessWidget {
  const _SoftNotifTile({
    required this.notification,
    required this.icon,
    required this.iconColor,
    required this.timeText,
    required this.onTap,
  });

  final Map<String, dynamic> notification;
  final IconData icon;
  final Color iconColor;
  final String timeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUnread = notification['is_read'] != true;

    return Material(
      color: isUnread ? iconColor.withValues(alpha: 0.06) : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            (notification['title'] ?? '').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight:
                                  isUnread ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (timeText.isNotEmpty)
                          Text(
                            timeText,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      (notification['message'] ?? '').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              if (isUnread) ...[
                const SizedBox(width: 6),
                Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: BoxDecoration(
                    color: iconColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
