// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_staff_bottom_columns.dart
//
// کارت ستون‌های داشبورد کارمند (بازنگری کاربر):
//   «آخرین ارجاعات» و «آخرین معرفی‌ها» تمام‌عرض‌اند و در چیدمان صفحه
//   (staff_dashboard_layout) ساخته می‌شوند؛ «آخرین فعالیت‌ها» کنار نمودار
//   نرخ موفقیت در StaffMapSection است. این فایل همان کارتِ `StaffColumnCard`
//   را public می‌کند و `StaffBottomColumns` فقط ستون‌های باقی‌ماندهٔ نقش
//   (فعالیت من + جداول دیگر) را در سه ستون کنار هم می‌چیند.
//
// اسم‌های واقعی از dashboard/services/widgets.py:
//   my_activities        → section=side, kind=list,    source=activity
//   recent_introductions → section=main, kind=table,   source=table
//   recent_referrals     → section=main, kind=table,   source=table
//   latest_activities    → section=side, kind=list,    source=activity

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_atmosphere.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_format.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_widget_states.dart';

class StaffBottomColumns extends StatelessWidget {
  const StaffBottomColumns({
    super.key,
    required this.mainDefs,
    required this.sideDefs,
  });

  final List<DashboardWidgetDef> mainDefs;
  final List<DashboardWidgetDef> sideDefs;

  /// ترتیب اولویت ستون‌ها (فعالیت شخصی از رجیستری حذف شد).
  static const List<String> _order = <String>[];

  /// این سه ویت جای دیگری از چیدمان صفحه رندر می‌شوند (تصمیم کاربر):
  /// ارجاعات تمام‌عرض بالای بخش تحلیل، معرفی‌ها تمام‌عرض زیر نقشه،
  /// آخرین فعالیت‌ها کنار نمودار نرخ موفقیت. اینجا تکرار نمی‌شوند.
  static const Set<String> renderedElsewhere = {
    'recent_referrals',
    'recent_introductions',
    'latest_activities',
    'my_activities',
  };

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    // ویت‌های رجیستری که در این سه ستون مجازند، با اولویت _order؛
    // رندرشده‌های جای دیگر و باکس‌های بی‌داده حذف می‌شوند تا ردیفِ
    // نیمه‌خالی نماند (ستونِ باقی‌مانده تمام عرض را می‌گیرد).
    final pool = [
      for (final def in [...mainDefs, ...sideDefs])
        if (!renderedElsewhere.contains(def.key) &&
            !dashboardWidgetIsEmpty(provider, def))
          def,
    ];
    final defs = <DashboardWidgetDef>[];
    for (final key in _order) {
      for (final def in pool) {
        if (def.key == key) {
          defs.add(def);
          break;
        }
      }
    }
    // اگه رجیستری اسم‌های دیگه‌ای داشت، بقیه رو هم اضافه کن.
    for (final def in pool) {
      if (!defs.contains(def)) defs.add(def);
    }
    // حداکثر سه ستون — بیشتر از این تصویر رو شلوغ می‌کنه.
    if (defs.length > 3) defs.removeRange(3, defs.length);
    if (defs.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        // ۳ کارت: اولی تمام‌عرض، دوتای بعدی تب تمام‌عرض
        if (defs.length >= 3) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StaffColumnCard(def: defs[0]),
              const SizedBox(height: 16),
              _SmartPair(
                left: defs[1],
                right: defs[2],
                boundedHeight: 360,
              ),
            ],
          );
        }

        // ۲ کارت → تب تمام‌عرض (دیگر کنار هم نیستند)
        if (defs.length == 2) {
          return _SmartPair(
            left: defs[0],
            right: defs[1],
            boundedHeight: 360,
          );
        }

        // تک‌کارت
        return StaffColumnCard(def: defs.first);
      },
    );
  }
}

/// جفت جدول تمام‌عرض با دو تب (دیگر کنار هم نیستند).
class StaffTwinTables extends StatelessWidget {
  const StaffTwinTables({
    super.key,
    required this.left,
    required this.right,
    this.boundedHeight = 420,
  });

  final DashboardWidgetDef left;
  final DashboardWidgetDef right;
  final double boundedHeight;

  @override
  Widget build(BuildContext context) {
    return _SmartPair(
      left: left,
      right: right,
      boundedHeight: boundedHeight,
    );
  }
}

/// جفت جدول تمام‌عرض با تب سگمنت (دیگر دو ستون کنار هم نیست).
class _SmartPair extends StatefulWidget {
  const _SmartPair({
    required this.left,
    required this.right,
    this.boundedHeight,
  });

  final DashboardWidgetDef left;
  final DashboardWidgetDef right;
  final double? boundedHeight;

  @override
  State<_SmartPair> createState() => _SmartPairState();
}

class _SmartPairState extends State<_SmartPair>
    with SingleTickerProviderStateMixin {
  int _tab = 0;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Widget _card(DashboardWidgetDef def) {
    final h = widget.boundedHeight;
    final card = StaffColumnCard(def: def, bounded: h != null);
    if (h == null) return card;
    return SizedBox(height: h, child: card);
  }

  @override
  Widget build(BuildContext context) {
    // حتی در عرض زیاد هم تب تمام‌عرض — درخواست بازطراحی داشبورد.
    final pal = DashPalette.of(context);
    final defs = [widget.left, widget.right];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) {
            final glow = 0.06 + 0.04 * _pulse.value;
            return Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    pal.wash(pal.primary, 0.14 + glow),
                    pal.wash(pal.secondary, 0.10 + glow * 0.5),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: pal.borderOf(pal.primary, 0.28)),
                boxShadow: [
                  BoxShadow(
                    color: pal.primary.withValues(alpha: 0.10 + glow * 0.4),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  for (var i = 0; i < defs.length; i++)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _tab = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: _tab == i ? pal.card : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: _tab == i
                                ? DashTokens.softLift(context, pal.primary)
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                i == 0
                                    ? Icons.assignment_turned_in_rounded
                                    : Icons.handshake_rounded,
                                size: 16,
                                color: _tab == i ? pal.primary : pal.muted,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  defs[i].title,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AdminText.ts(
                                    13,
                                    FontWeight.w800,
                                    _tab == i ? pal.primary : pal.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: KeyedSubtree(
            key: ValueKey(_tab),
            child: _card(defs[_tab]),
          ),
        ),
      ],
    );
  }
}

/// کارت یک ویت ستونی (تایم‌لاین فعالیت یا جدول فشرده) — هم برای ستون‌های
/// سه‌تایی و هم برای کارت‌های تمام‌عرضِ چیدمان صفحه.
class StaffColumnCard extends StatelessWidget {
  const StaffColumnCard({super.key, required this.def, this.bounded = false});

  final DashboardWidgetDef def;
  final bool bounded;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final slot = provider.slot(def.key);

    final accent = _iconFg(def.key);
    return DashPanel(
      accent: accent,
      padding: const EdgeInsetsDirectional.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // هدر: آیکن + عنوان + «مشاهده همه»
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent,
                      Color.lerp(accent, DashPalette.of(context).deep, 0.22)!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  _iconFor(def.key),
                  size: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  def.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(15, FontWeight.w800, AdminTokens.ink),
                ),
              ),
              // «مشاهده همه» در این سه ستون ساخته نمی‌شود (تصمیم کاربر):
              // آخرین فعالیت‌های من / معرفی‌ها / ارجاعات.
              if (_showViewAll(def.key) && (def.route ?? '').trim().isNotEmpty)
                GestureDetector(
                  onTap: () => context.push(def.route!.trim()),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'مشاهده همه',
                        style: AdminText.ts(
                          12,
                          FontWeight.w700,
                          AdminTokens.blue,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_left_rounded,
                        size: 15,
                        color: AdminTokens.blue,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          // بدنه بر اساس نوع widget — در حالت دسکتاپ (ارتفاع قفل‌شده) اسکرول
          // می‌شود تا فهرست بلند هرگز سرریز پیکسل ندهد.
          if (bounded)
            Expanded(
              child: SingleChildScrollView(
                child: _buildBody(context, provider, slot),
              ),
            )
          else
            _buildBody(context, provider, slot),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    DashboardProvider provider,
    WidgetSlot slot,
  ) {
    if (slot.isLoading || slot.status == SlotStatus.idle) {
      return const WidgetLoadingState();
    }
    if (slot.hasError) {
      return WidgetErrorState(
        message: slot.error,
        onRetry: () => provider.retry(def.key),
      );
    }
    // منبع activity → تایم‌لاین
    if (def.source == 'activity') {
      final payload = slot.as<ActivityPayload>();
      if (payload == null || payload.items.isEmpty) {
        return const SizedBox.shrink();
      }
      return _ActivityTimeline(items: payload.items);
    }
    // جدول‌ها
    if (def.kind == 'table') {
      final payload = slot.as<TablePayload>();
      if (payload == null || payload.isEmpty) {
        return const SizedBox.shrink();
      }
      return _CompactTable(payload: payload);
    }
    return const SizedBox.shrink();
  }

  /// آیکن بر اساس کلید — `my_activities` هم باید آیکن history بگیره.
  IconData _iconFor(String key) {
    if (key.contains('activit')) return Icons.history_rounded;
    if (key.contains('intro')) return Icons.people_alt_rounded;
    if (key.contains('refer')) return Icons.swap_horiz_rounded;
    return Icons.list_alt_rounded;
  }

  /// این سه ستون «مشاهده همه» ندارند (تصمیم کاربر): فعالیت‌ها/معرفی‌ها/ارجاعات.
  bool _showViewAll(String key) =>
      key != 'my_activities' &&
      key != 'recent_introductions' &&
      key != 'recent_referrals';

  Color _iconFg(String key) {
    if (key.contains('activit')) return AdminTokens.blue;
    if (key.contains('intro')) return AdminTokens.green;
    if (key.contains('refer')) return AdminTokens.orange;
    return AdminTokens.muted;
  }
}

// ============================================================
// تایم‌لاین فعالیت — دقیقاً طبق تصویر ۱: نقطه رنگی + خط عمودی + متن
// ============================================================

/// ترجمهٔ واژه‌های رایجِ انگلیسیِ فعالیت/وضعیت به فارسی — فقط برای متن‌های
/// خامی که بک‌اند/لاگ انگلیسی برگردانده (مثل action یا entity_type).
String _persianActivityTerm(String text) {
  if (text.isEmpty) return text;
  const map = {
    'create': 'ایجاد',
    'created': 'ایجاد',
    'update': 'ویرایش',
    'updated': 'ویرایش',
    'delete': 'حذف',
    'deleted': 'حذف',
    'view': 'مشاهده',
    'viewed': 'مشاهده',
    'login': 'ورود',
    'logout': 'خروج',
    'export': 'خروجی',
    'import': 'ورودی',
    'approve': 'تأیید',
    'approved': 'تأیید',
    'reject': 'رد',
    'rejected': 'رد',
    'archive': 'آرشیو',
    'restore': 'بازیابی',
    'success': 'موفق',
    'failed': 'ناموفق',
    'pending': 'در انتظار',
    'successful': 'موفق',
    'completed': 'تکمیل',
    'canceled': 'لغو',
    'cancelled': 'لغو',
    'sent': 'ارسال',
    'received': 'دریافت',
  };
  return map[text.trim().toLowerCase()] ?? text;
}

/// عنوانِ فعالیت را از «نویزِ تکنیکیِ» لاگ پاک می‌کند؛ اگر چیزی انسانی نماند
/// برچسب خنثی می‌دهد تا متن انگلیسیِ خام (مثل repr آبجکت) نشان داده نشود.
String _cleanActivityTitle(String title) {
  if (title.trim().isEmpty) return notRecorded;
  // repr آبجکتِ جنگو مثل «MatchRequest object (12)» — پاک کن.
  final objectRepr = RegExp(r'^\s*[\w.]+\s+object\s*\([^)]*\)\s*$');
  if (objectRepr.hasMatch(title)) return notRecorded;
  return title;
}

/// آیکن/رنگِ معنادار برای هر `kind` که بک‌اند اعلام می‌کند. قبلاً رنگ‌ها
/// به‌صورت چرخشی (بر اساس شمارهٔ ردیف) می‌شدند، پس دو ردیفِ یک‌شکل می‌توانستند
/// رنگ متفاوت بگیرند — حالا نوعِ عمل رنگ و آیکن خودش را دارد.
({Color color, IconData icon}) _activityStyle(String kind, int index) {
  const styles = <String, ({Color color, IconData icon})>{
    'create': (
      color: AdminTokens.green,
      icon: Icons.add_circle_outline_rounded,
    ),
    'update': (color: AdminTokens.orange, icon: Icons.edit_rounded),
    'delete': (color: AdminTokens.red, icon: Icons.delete_outline_rounded),
    'view': (color: AdminTokens.blue, icon: Icons.visibility_rounded),
    'login': (color: AdminTokens.teal, icon: Icons.login_rounded),
    'logout': (color: AdminTokens.muted, icon: Icons.logout_rounded),
    'export': (color: AdminTokens.purple, icon: Icons.file_download_rounded),
    'import': (color: AdminTokens.purple, icon: Icons.file_upload_rounded),
    'approve': (color: AdminTokens.green, icon: Icons.check_circle_rounded),
    'reject': (color: AdminTokens.red, icon: Icons.cancel_rounded),
    'archive': (color: AdminTokens.pink, icon: Icons.inventory_2_rounded),
    'restore': (color: AdminTokens.teal, icon: Icons.restore_rounded),
  };
  final hit = styles[kind];
  if (hit != null) return hit;
  // سرورِ قدیمی بی‌kind است → همان چرخشِ قبلی تا ردیف بی‌آیکن نماند.
  const fallback = <({Color color, IconData icon})>[
    (color: AdminTokens.blue, icon: Icons.article_rounded),
    (color: AdminTokens.green, icon: Icons.check_circle_rounded),
    (color: AdminTokens.purple, icon: Icons.calendar_month_rounded),
    (color: AdminTokens.orange, icon: Icons.edit_rounded),
    (color: AdminTokens.pink, icon: Icons.phone_rounded),
  ];
  return fallback[index % fallback.length];
}

class _ActivityTimeline extends StatelessWidget {
  const _ActivityTimeline({required this.items});

  final List<ActivityItem> items;

  @override
  Widget build(BuildContext context) {
    final items = this.items.take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++)
          _ActivityRow(
            item: items[i],
            kind: _activityStyle(items[i].kind, i),
            isLast: i == items.length - 1,
          ),
      ],
    );
  }
}

/// مربع آیکن رنگی — همان استایل «آخرین فعالیت‌های من» مالِ مشتری.
class _IconSquare extends StatelessWidget {
  const _IconSquare({required this.kind});
  final ({Color color, IconData icon}) kind;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: kind.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(kind.icon, size: 18, color: kind.color),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.item,
    required this.kind,
    required this.isLast,
  });

  final ActivityItem item;
  final ({Color color, IconData icon}) kind;
  final bool isLast;

  /// خط اول: جملهٔ کاملِ ساخته‌شده در بک‌اند؛ خط دوم: توضیحِ لاگ. اگر
  /// سرورِ قدیمی جمله ننوشته، به همان «عنوان + کاربر · عمل» برمی‌گردد.
  String get _headline => item.headline.isNotEmpty
      ? item.headline
      : _cleanActivityTitle(item.title);

  String get _subtitle {
    if (item.headline.isNotEmpty) return item.detail;
    return [
      item.user,
      _persianActivityTerm(item.action),
    ].where((v) => v.isNotEmpty).join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 12),
      decoration: isLast
          ? null
          : const BoxDecoration(
              border: Border(bottom: BorderSide(color: AdminTokens.border)),
            ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // آیکنِ نوع فعالیت: سمت راستِ ردیف (مثل مالِ مشتری).
          _IconSquare(kind: kind),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _headline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(12.5, FontWeight.w700, AdminTokens.ink),
                ),
                if (_subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    _subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(11, FontWeight.w400, AdminTokens.muted),
                  ),
                ],
              ],
            ),
          ),
          // زمان: نسبی («۱۰ دقیقه») یا ساعت
          SizedBox(
            width: 74,
            child: Text(
              item.date == null ? notRecorded : _timeLabel(item.date!),
              maxLines: 1,
              textAlign: TextAlign.end,
              style: AdminText.ts(11, FontWeight.w500, AdminTokens.muted),
            ),
          ),
          const SizedBox(width: 10),
          // خط زمانی: نقطه رنگی + خط عمودی (لبهٔ چپِ ردیف).
          SizedBox(
            width: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: kind.color,
                  ),
                ),
                if (!isLast)
                  Container(width: 2, height: 38, color: AdminTokens.border),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _timeLabel(DateTime date) {
    final local = date.toLocal();
    final now = DateTime.now();
    final diff = now.difference(local);
    if (diff.inMinutes < 60) {
      return NumberHelper.toPersian('${diff.inMinutes} دقیقه');
    }
    if (diff.inHours < 24) {
      return NumberHelper.toPersian(
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}',
      );
    }
    return DateHelper.toPersianDateShort(local);
  }
}

// ============================================================
// جدول فشرده — برای «آخرین معرفی‌ها» و «آخرین ارجاعات»
// از کیت مشترک جدول (AdminTableBox) با سایز فونت کیت استفاده می‌کند.
// ============================================================

class _CompactTable extends StatelessWidget {
  const _CompactTable({required this.payload});

  final TablePayload payload;

  @override
  Widget build(BuildContext context) {
    // در عرض موبایل → کارت (AdminMobileScrollScope در صفحهٔ داشبورد فعال است).
    return AdminTableBox(
      columns: [
        for (final c in payload.columns) AdminColumn(c.label, flex: c.flex),
      ],
      rows: [
        for (final row in payload.rows.take(6))
          AdminRowData(
            dense: true,
            cells: [
              for (var i = 0; i < payload.columns.length; i++)
                _cell(
                  context,
                  i < row.length ? row[i] : null,
                  payload.columns[i],
                  i,
                ),
            ],
            mobile: [
              for (var i = 0; i < payload.columns.length; i++)
                AdminMobileField(
                  payload.columns[i].label,
                  _mobileValue(
                    context,
                    payload.columns[i],
                    _rawAt(row, payload.columns[i].key),
                    i,
                  ),
                  isText: !_isLabeledColumn(payload.columns[i]),
                ),
            ],
          ),
      ],
    );
  }

  Widget _mobileValue(
    BuildContext context,
    TableColumn column,
    Object? raw,
    int index,
  ) {
    final label = cellToText(raw);
    if (_isLabeledColumn(column) && label.isNotEmpty && label != '—') {
      return DashStatusChip(
        label: label,
        color: dashChipColor(
          context,
          columnIndex: index,
          raw: raw,
          columnKey: column.key,
        ),
      );
    }
    return Text(label);
  }

  bool _isLabeledColumn(TableColumn column) {
    final key = column.key.toLowerCase();
    final colLabel = column.label.toLowerCase();
    return key.contains('result') ||
        key.contains('status') ||
        key.contains('match') ||
        key.contains('state') ||
        key.contains('gender') ||
        key.contains('role') ||
        key.contains('step') ||
        key.contains('type') ||
        key.contains('assignment') ||
        key.contains('center') ||
        key.contains('region') ||
        key.contains('source') ||
        key.contains('dest') ||
        key.contains('from') ||
        key.contains('to') ||
        colLabel.contains('وضعیت') ||
        colLabel.contains('نتیجه') ||
        colLabel.contains('جنسیت') ||
        colLabel.contains('نقش') ||
        colLabel.contains('مرکز') ||
        colLabel.contains('موسسه') ||
        colLabel.contains('مبدأ') ||
        colLabel.contains('مقصد') ||
        colLabel.contains('منبع');
  }

  Object? _rawAt(List<Object?> row, String key) {
    for (var i = 0; i < payload.columns.length; i++) {
      if (payload.columns[i].key == key) {
        return i < row.length ? row[i] : null;
      }
    }
    return null;
  }

  Widget _cell(
    BuildContext context,
    Object? raw,
    TableColumn column,
    int index,
  ) {
    final label = cellToText(raw);
    if (_looksLikeGenderName(label)) {
      return _GenderNameChip(label: label);
    }
    if (_isLabeledColumn(column) && label.isNotEmpty && label != '—') {
      return DashStatusChip(
        label: label,
        color: dashChipColor(
          context,
          columnIndex: index,
          raw: raw,
          columnKey: column.key,
        ),
      );
    }
    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: adminCellStyle(),
    );
  }

  bool _looksLikeGenderName(String label) {
    final t = label.trim();
    return t.startsWith('دختر') ||
        t.startsWith('پسر') ||
        t.startsWith('خانم') ||
        t.startsWith('آقا');
  }
}

/// چیپ نام با رنگ دختر/پسر — مبدأ و مقصد در جدول معرفی‌ها.
class _GenderNameChip extends StatelessWidget {
  const _GenderNameChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final isGirl = label.contains('دختر') || label.contains('خانم');
    final color = isGirl
        ? Color.lerp(pal.secondary, pal.error, 0.25)!
        : pal.info;
    final tag = isGirl ? 'دختر' : 'پسر';
    final name = label
        .replaceFirst(RegExp(r'^(دختر|پسر|خانم|آقا)\s*'), '')
        .trim();
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 8,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: pal.wash(color, 0.14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: pal.borderOf(color, 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 6,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                tag,
                style: AdminText.ts(10, FontWeight.w800, Colors.white),
              ),
            ),
            if (name.isNotEmpty) ...[
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(11.5, FontWeight.w700, pal.ink),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
