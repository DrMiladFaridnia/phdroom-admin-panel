// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_customer_presenters.dart
//
// ارائهٔ اختصاصیِ ویت‌های متقاضی — «یک رندرکنندهٔ عمومی برای همه» رد شده است
// (اسپک: «از OverviewTileWidget برای Course استفاده نکن»).
//
// هیچ المان پایهٔ تازه‌ای اینجا نساخته می‌شود: کارت از `AdminTokens.box()` و
// `AdminText` و `AnimageWidget` (همان کیت ادمین/تمپلیت) بسته می‌شود، ردیفِ
// متنی از `ItemListTile` موجود، و خالی/خطا از همان `_widget_states.dart`.
// چیدمان اسکرین‌شات ۱۴۰۵/۰۷/۰۴:
//   دوره/خبر ← کاور بزرگ + عنوان + توضیح + فوتر متا (سطح · مدت · قیمت)
//   آزمون    ← شبکهٔ ۲در۲، کارت پاستلی با دایرهٔ آیکون و دکمهٔ CTA
//   کادر خدماتی ← تصویر پروفایل + نام + نقش
// رنگ و آیکون آزمون‌ها تزئینی‌اند و از پالت خودِ کیت (AdminTokens) با
// شمارهٔ ترتیب انتخاب می‌شوند — هیچ دادهٔ جعلی از سرور نمی‌آید.

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:go_router/go_router.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_format.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_item_list_tile.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_widget_states.dart';

/// سازندهٔ بدنهٔ اختصاصی برای یک ویت متقاضی.
typedef CustomerBodyBuilder =
    Widget Function(BuildContext, DashboardWidgetDef, CustomerPayload);

/// ارائهٔ اختصاصیِ این کلید را دارد؟ null یعنی همان رندرکنندهٔ `kind`.
CustomerBodyBuilder? customerPresenterFor(String key) => _presenters[key];

/// کلیدهای دارای ارائهٔ اختصاصی — گارد تست: هیچ‌کدام نباید بیرون از
/// رجیستری متقاضیِ سرور باشد.
Set<String> get customerPresenterKeys => _presenters.keys.toSet();

final Map<String, CustomerBodyBuilder> _presenters = {
  'my_courses': (context, def, payload) => _CourseStrip(
    rows: payload.rows,
    title: def.title,
    mode: _CourseMode.progress,
  ),
  'recommended_courses': (context, def, payload) => _CourseStrip(
    rows: payload.rows,
    title: def.title,
    mode: _CourseMode.price,
  ),
  'customer_news': (context, def, payload) =>
      _NewsStrip(rows: payload.rows, title: def.title),
  'my_exams': (context, def, payload) =>
      _ExamGrid(rows: payload.rows, title: def.title),
  'my_staff': (context, def, payload) =>
      _StaffList(rows: payload.rows, title: def.title, route: def.route),
};

// ============================================================
// 📌 پنل اسکرین‌شات — بیرون از باکس‌های تمپلیت (ShadowContainer)
// ============================================================

/// رنگ/آیکون پنل هر سکشن؛ همان پالت کیت (اسکرین‌شات: دوره/خبر mint، آزمون آبی).
typedef CustomerPanelStyle = ({Color background, Color accent, IconData icon});

/// پنل اختصاصی این کلید را دارد؟ null ⇒ همان باکس تمپلیت.
CustomerPanelStyle? customerPanelFor(DashboardWidgetDef def) =>
    def.source == 'customer' ? _panels[def.key] : null;

final Map<String, CustomerPanelStyle> _panels = {
  'my_courses': (
    background: AdminTokens.tealPale,
    accent: AdminTokens.green,
    icon: Icons.school,
  ),
  'recommended_courses': (
    background: AdminTokens.tealPale,
    accent: AdminTokens.green,
    icon: Icons.school,
  ),
  'customer_news': (
    background: AdminTokens.tealPale,
    accent: AdminTokens.green,
    icon: Icons.newspaper,
  ),
  'my_exams': (
    background: AdminTokens.bluePale,
    accent: AdminTokens.blue,
    icon: Icons.psychology_alt,
  ),
};

/// سکشنِ پنل‌مانندِ متقاضی: زمینهٔ رنگی گرد + هدرِ اختصاصی (چیپ آیکون و
/// عنوان راست، «مشاهده همه» چپ) — به‌جای کادر سفیدِ جدول‌ها.
class CustomerSectionPanel extends StatelessWidget {
  const CustomerSectionPanel({
    super.key,
    required this.style,
    required this.title,
    required this.child,
    this.onViewAll,
  });

  final CustomerPanelStyle style;
  final String title;
  final Widget child;

  /// مسیر رجیستری هست ⇒ «مشاهده همه» در سرِ پنل ساخته می‌شود.
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(24),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                child: Icon(style.icon, size: 20, color: style.accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(17, FontWeight.w800, AdminTokens.ink),
                ),
              ),
              if (onViewAll case final onTap?) ...[
                const SizedBox(width: 8),
                _ViewAllLink(onTap: onTap),
              ],
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// «مشاهده همه» آبی + دایرهٔ فلشِ سمت چپش (اسکرین‌شات، گوشهٔ چپِ هدرِ پنل دوره‌ها).
class _ViewAllLink extends StatelessWidget {
  const _ViewAllLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'مشاهده همه',
            style: AdminText.ts(12.5, FontWeight.w700, AdminTokens.blue),
          ),
          const SizedBox(width: 6),
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AdminTokens.card,
            ),
            child: const Icon(
              Icons.chevron_left,
              size: 15,
              color: AdminTokens.blue,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 📌 دوره — کاور + عنوان + فوتر متا (اسکرین‌شات «دوره‌ها»)
// ============================================================

enum _CourseMode { progress, price }

class _CourseStrip extends StatelessWidget {
  const _CourseStrip({
    required this.rows,
    required this.title,
    required this.mode,
  });

  final List<CustomerListItem> rows;
  final String title;
  final _CourseMode mode;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return WidgetEmptyState(
      title: title);
    return _CardStrip(
      children: [
        for (final row in rows)
          _MediaCard(
            row: row,
            // «فعال · ۴۵٪» را مدل از status_label فارسی و progress می‌سازد؛
            // اینجا متن دامنه‌ای دوباره ساخته نمی‌شود.
            subtitle: mode == _CourseMode.progress
                ? (row.data['category'] ?? '').toString()
                : row.subtitle,
            meta: mode == _CourseMode.progress
                ? _CourseMeta(
                    status: row.subtitle,
                    footnote: row.trailing,
                  )
                : _CourseMeta(
                    level: (row.data['level_label'] ?? '').toString(),
                    duration: (row.data['duration_label'] ?? '').toString(),
                    price: _priceFor(row),
                  ),
          ),
      ],
    );
  }

  /// قیمت از فیلد خام همان رکورد؛ واحدش در کل commerce تومان است.
  String _priceFor(CustomerListItem row) {
    if (row.data['is_free'] == true) return 'رایگان';
    final price = (row.data['price'] as num?)?.toInt() ?? 0;
    return price <= 0 ? '' : '${faNumber(price)} تومان';
  }
}

// ============================================================
// 📌 خبر — همان کارت دوره، فوتر با تاریخ
// ============================================================

class _NewsStrip extends StatelessWidget {
  const _NewsStrip({required this.rows, required this.title});

  final List<CustomerListItem> rows;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return WidgetEmptyState(
      title: title);
    return _CardStrip(
      children: [
        for (final row in rows)
          _MediaCardWithLike(
            row: row,
            lines: 3,
            // خلاصهٔ خبر متن بلند است؛ سه خط کافی است و کارت هم‌قد می‌ماند.
            subtitle: row.subtitle,
            meta: _CourseMeta(
              date: row.trailing,
              category: (row.data['category'] ?? '').toString(),
            ),
            postId: row.data['id'] as int?,
            isLiked: (row.data['is_liked'] as bool?) ?? false,
            likesCount: row.data['likes_count'] as int? ?? 0,
            viewsCount: row.data['views_count'] as int? ?? 0,
            // تنها فراخوانیِ سرور اینجاست؛ به‌روزرسانیِ ظاهر (قلب و شمارنده)
            // در همان Stateful کارت انجام می‌شود تا بدون_CONTEXT کار کند.
            onToggleLike: (postId) => BlogService().toggleLike(postId),
          ),
      ],
    );
  }
}

/// `leading` جهت آیکون نسبت به متن است: در فوتر اسکرین‌شات آیکونِ سطح بیرون
/// (راست) و آیکونِ مدت بیرونِ قطعهٔ میانی (چپ) نشسته است.
Widget _metaChip(IconData icon, String text, {bool leading = true}) {
  final label = Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: AdminText.ts(10.5, FontWeight.w500, AdminTokens.muted),
  );
  final glyph = Padding(
    padding: EdgeInsetsDirectional.only(start: leading ? 0 : 4, end: 4),
    child: Icon(icon, size: 14, color: AdminTokens.rowIcon),
  );
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: leading ? [glyph, Flexible(child: label)] : [Flexible(child: label), glyph],
  );
}

/// ردیف فوتر کارت: سطح (آیکون نمودار) · مدت/تاریخ (آیکون ساعت) · قیمت سبز.
/// هر قطعهٔ خالی حذف می‌شود (قاعدهٔ null) و جداکننده‌ها هم با آن می‌روند.
class _CourseMeta extends StatelessWidget {
  const _CourseMeta({
    this.level = '',
    this.duration = '',
    this.date = '',
    this.price = '',
    this.status = '',
    this.category = '',
    this.footnote = '',
  });

  final String level;
  final String duration;
  final String date;
  final String price;
  final String status;
  final String category;
  final String footnote;

  @override
  Widget build(BuildContext context) {
    final segments = <Widget>[
      if (level.isNotEmpty)
        _metaChip(Icons.show_chart, NumberHelper.toPersian(level)),
      if (duration.isNotEmpty)
        _metaChip(Icons.schedule, NumberHelper.toPersian(duration), leading: false),
      if (date.isNotEmpty)
        _metaChip(Icons.event, NumberHelper.toPersian(date), leading: false),
      if (price.isNotEmpty)
        Text(
          price,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AdminText.ts(11.5, FontWeight.w700, AdminTokens.green),
        ),
      if (status.isNotEmpty)
        Text(
          status,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AdminText.ts(11.5, FontWeight.w700, AdminTokens.green),
        ),
      if (category.isNotEmpty)
        _metaChip(Icons.category, category, leading: false),
    ];
    if (segments.isEmpty && footnote.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (segments.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < segments.length; i++) ...[
                if (i > 0) const _MetaDivider(),
                Flexible(child: segments[i]),
              ],
            ],
          ),
        ],
        if (footnote.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            footnote,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(10.5, FontWeight.w500, AdminTokens.muted),
          ),
        ],
      ],
    );
  }
}

class _MetaDivider extends StatelessWidget {
  const _MetaDivider();

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 14,
    margin: const EdgeInsetsDirectional.symmetric(horizontal: 8),
    color: AdminTokens.border,
  );
}

/// کارت خبر با دکمه لایک و تعداد مشاهده/پسندیدن
class _MediaCardWithLike extends StatefulWidget {
  const _MediaCardWithLike({
    required this.row,
    required this.meta,
    this.subtitle = '',
    this.lines = 2,
    this.postId,
    this.isLiked = false,
    this.likesCount = 0,
    this.viewsCount = 0,
    this.onToggleLike,
  });

  final CustomerListItem row;
  final _CourseMeta meta;
  final String subtitle;
  final int lines;
  final int? postId;
  final bool isLiked;
  final int likesCount;
  final int viewsCount;
  final Future<void> Function(int)? onToggleLike;

  @override
  State<_MediaCardWithLike> createState() => _MediaCardWithLikeState();
}

class _MediaCardWithLikeState extends State<_MediaCardWithLike> {
  bool _isLiked = false;
  int _likesCount = 0;
  int _viewsCount = 0;

  @override
  void initState() {
    super.initState();
    _isLiked = widget.isLiked;
    _likesCount = widget.likesCount;
    _viewsCount = widget.viewsCount;
  }

  /// قلب/شمارنده بی‌درنگ (optimistic) به‌روز می‌شود و در صورت شکستِ سرور
  /// برمی‌گردد؛ setState فقط همینجا و داخلِ همین State مجاز است.
  Future<void> _handleToggleLike() async {
    final postId = widget.postId;
    final callback = widget.onToggleLike;
    if (postId == null || callback == null) return;

    final wasLiked = _isLiked;
    setState(() {
      _isLiked = !wasLiked;
      _likesCount += wasLiked ? -1 : 1;
    });

    try {
      await callback(postId);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLiked = wasLiked;
        _likesCount += wasLiked ? 1 : -1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final onTap = (widget.row.route?.trim().isNotEmpty ?? false)
        ? () => context.push(widget.row.route!.trim())
        : null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 300,
        clipBehavior: Clip.antiAlias,
        decoration: AdminTokens.box().copyWith(borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 190,
              width: double.infinity,
              child: AnimageWidget(
                imagePath: widget.row.imagePath,
                fit: BoxFit.cover,
                height: 190,
                width: double.infinity,
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.row.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(13, FontWeight.w700, AdminTokens.ink),
                  ),
                  // توضیح/دسته از مدل؛ نبودش یعنی حذف خط، نه اسلات خالی.
                  ...[
                    if (widget.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        widget.subtitle,
                        maxLines: widget.lines,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.ts(
                          11.5,
                          FontWeight.w500,
                          AdminTokens.muted,
                        ),
                      ),
                    ],
                    _buildMetaRow(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaRow() {
    final segments = <Widget>[];

    // تعداد مشاهده
    if (_viewsCount > 0) {
      segments.add(_metaChip(Icons.visibility, '$_viewsCount مشاهده', leading: true));
    }

    // دکمه لایک
    segments.add(Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: _handleToggleLike,
          child: Icon(
            _isLiked ? Icons.favorite : Icons.favorite_border,
            size: 16,
            color: _isLiked ? Colors.red : AdminTokens.muted,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          NumberHelper.toPersian(_likesCount),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AdminText.ts(10.5, FontWeight.w500, AdminTokens.muted),
        ),
      ],
    ));

    // دسته
    if (widget.meta.category.isNotEmpty) {
      segments.insert(0, _metaChip(Icons.category, widget.meta.category, leading: false));
    }

    if (segments.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < segments.length; i++) ...[
              if (i > 0) const _MetaDivider(),
              Flexible(child: segments[i]),
            ],
          ],
        ),
        widget.meta.date.isNotEmpty
            ? const SizedBox(height: 4)
            : const SizedBox.shrink(),
        if (widget.meta.date.isNotEmpty)
          _metaChip(Icons.event, widget.meta.date, leading: false),
      ],
    );
  }
}

/// یک کارت جِلد‌دارِ اسکرین‌شات: کاور، عنوان، توضیح، فوتر متا.
class _MediaCard extends StatelessWidget {
  const _MediaCard({
    required this.row,
    required this.meta,
    this.subtitle = '',
    this.lines = 2,
  });

  final CustomerListItem row;
  final _CourseMeta meta;
  final String subtitle;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final onTap = (row.route?.trim().isNotEmpty ?? false)
        ? () => context.push(row.route!.trim())
        : null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 300,
        clipBehavior: Clip.antiAlias,
        decoration: AdminTokens.box().copyWith(borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 190,
              width: double.infinity,
              child: AnimageWidget(
                imagePath: row.imagePath,
                fit: BoxFit.cover,
                height: 190,
                width: double.infinity,
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(13, FontWeight.w700, AdminTokens.ink),
                  ),
                  // توضیح/دسته از مدل؛ نبودش یعنی حذف خط، نه اسلات خالی.
                  ...[
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: lines,
                        overflow: TextOverflow.ellipsis,
                        style: AdminText.ts(
                          11.5,
                          FontWeight.w500,
                          AdminTokens.muted,
                        ),
                      ),
                    ],
                    meta,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// نوار افقی کارت‌ها با فلش‌های گرد دو سر — همان اسلایدر اسکرین‌شات.
class _CardStrip extends StatefulWidget {
  const _CardStrip({required this.children});

  final List<Widget> children;

  @override
  State<_CardStrip> createState() => _CardStripState();
}

class _CardStripState extends State<_CardStrip> {
  final ScrollController _scroll = ScrollController();

  static const double _step = 310; // عرض کارت (۳۰۰) + فاصله (۱۰)

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _nudge(double delta) {
    if (!_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    final target = (_scroll.offset + delta).clamp(0.0, max);
    _scroll.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // RTL: فرزندِ اول سمت راست می‌نشیند؛ فلش راست = یک کارت به عقب
        // (به سمت offsetِ صفر) و فلش چپ = جلو.
        _StripArrow(icon: Icons.chevron_right, onTap: () => _nudge(-_step)),
        Expanded(
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 2,
              vertical: 2,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < widget.children.length; i++)
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                      end: i == widget.children.length - 1 ? 0 : 10,
                    ),
                    child: widget.children[i],
                  ),
              ],
            ),
          ),
        ),
        _StripArrow(icon: Icons.chevron_left, onTap: () => _nudge(_step)),
      ],
    );
  }
}

class _StripArrow extends StatelessWidget {
  const _StripArrow({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AdminTokens.card,
            border: Border.all(color: AdminTokens.border),
          ),
          child: Icon(icon, size: 18, color: AdminTokens.ink),
        ),
      ),
    );
  }
}

// ============================================================
// 📌 آزمون — شبکهٔ ۲در۲ کارت پاستلی با دکمهٔ CTA
// ============================================================

/// پالت تزئینیِ کارت‌ها — رنگ‌ها و آیکون‌ها از خودِ کیت ادمین‌اند و بر پایهٔ
/// شمارهٔ ترتیبِ کارت انتخاب می‌شوند؛ هیچ فیلد جعلی از سرور نمی‌آید.
const List<({Color accent, Color pale, IconData icon})> _examPalette = [
  (accent: AdminTokens.green, pale: AdminTokens.greenPale, icon: Icons.psychology_alt),
  (accent: AdminTokens.pink, pale: AdminTokens.pinkPale, icon: Icons.favorite),
  (accent: AdminTokens.orange, pale: AdminTokens.orangePale, icon: Icons.link),
  (accent: AdminTokens.purple, pale: AdminTokens.purplePale, icon: Icons.explore),
];

class _ExamGrid extends StatelessWidget {
  const _ExamGrid({required this.rows, required this.title});

  final List<CustomerListItem> rows;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return WidgetEmptyState(
      title: title);
    return LayoutBuilder(
      builder: (context, constraints) {
        // دو کارت در هر ردیف، از پهنای همین اسلات (نه کل صفحه) — تا در ستون
        // باریک هم سرریز ندهد. «مشاهده همه» به سرِ پنل رفته است.
        final cardWidth = (constraints.maxWidth - 12) / 2;
        // قد کارتِ پهن نسبت به تصویر ~۱۳۰ است (متن عمودی وسط می‌نشیند)؛
        // در چیدمان فشرده قد از محتواست. آستانه = ۳۰۰ِ خودِ کارت منهای
        // paddingش (۱۴×۲) تا با شاخۀ `_ExamCard` یکی بماند.
        final cardHeight = cardWidth < 328 ? null : 132.0;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < rows.length; i++)
              SizedBox(
                key: ValueKey('exam-card-$i'),
                width: cardWidth,
                height: cardHeight,
                child: _ExamCard(
                  row: rows[i],
                  palette: _examPalette[i % _examPalette.length],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({required this.row, required this.palette});

  final CustomerListItem row;
  final ({Color accent, Color pale, IconData icon}) palette;

  @override
  Widget build(BuildContext context) {
    final data = row.data;
    final description = (data['description'] ?? '').toString();
    final status = (data['status_label'] ?? '').toString();
    final deadline = (data['deadline'] ?? '').toString();
    final ctaLabel = (data['cta_label'] ?? '').toString();
    final onTap = (row.route?.trim().isNotEmpty ?? false)
        ? () => context.push(row.route!.trim())
        : null;

    // خط دوم: توضیحِ واقعیِ آزمون + وضعیت فارسی سرویس؛ اگر توضیح ثبت نشده
    // بود فقط وضعیت (قاعدهٔ null: اسلات خالی نساز، ولی چیزی هم پنهان نکن).
    final subtitle = description.isEmpty
        ? status
        : (status.isEmpty ? description : '$description · $status');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsetsDirectional.all(14),
        decoration: BoxDecoration(
          color: palette.pale,
          borderRadius: BorderRadius.circular(20),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final text = Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(
                    13.5,
                    FontWeight.w700,
                    AdminTokens.ink,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(
                      11,
                      FontWeight.w500,
                      AdminTokens.muted,
                    ),
                  ),
                ],
                if (deadline.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    NumberHelper.toPersian('مهلت: $deadline'),
                    style: AdminText.ts(10.5, FontWeight.w500, palette.accent),
                  ),
                ],
              ],
            );
            final circle = Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.75),
              ),
              child: Icon(palette.icon, size: 28, color: palette.accent),
            );
            final button = ctaLabel.isEmpty
                ? const SizedBox.shrink()
                : _ExamCtaButton(label: ctaLabel, accent: palette.accent);

            // چیدمان فشرده (موبایل): متن+آیکون، دکمه زیرش — وگرنه ردیف
            // اسکرین‌شات در نیم‌ستون ۳۶۰ پیکسلی جا نمی‌شود.
            if (constraints.maxWidth < 300) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [Expanded(child: text), const SizedBox(width: 10), circle],
                  ),
                  if (ctaLabel.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    button,
                  ],
                ],
              );
            }
            return Row(
              children: [
                // RTL: فرزند اول = راست‌ترین. اسکرین‌شات: عنوان راست، دکمهٔ
                // CTA وسط (متنِ سرویس است، نه حدس)، دایرهٔ آیکون چپ.
                Expanded(child: text),
                if (ctaLabel.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  button,
                ],
                const SizedBox(width: 12),
                circle,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ExamCtaButton extends StatelessWidget {
  const _ExamCtaButton({required this.label, required this.accent});

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    // ناوبری روی خودِ کارت است؛ این فقط نمای دکمهٔ اسکرین‌شات است.
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 14,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: accent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AdminText.ts(12, FontWeight.w700, Colors.white),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_left, size: 16, color: Colors.white),
        ],
      ),
    );
  }
}

// ============================================================
// 📌 کادر خدماتی — همان ItemListTile با تصویر پروفایل
// ============================================================

class _StaffList extends StatelessWidget {
  const _StaffList({required this.rows, required this.title, this.route});

  final List<CustomerListItem> rows;
  final String title;
  final String? route;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return WidgetEmptyState(
      title: title);
    return ListView.separated(
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final row = rows[index];
        return ItemListTile(
          imagePath: row.imagePath,
          title: row.title,
          // نقش («واسط»، «مشاور»، …) را بک‌اند در فیلد role می‌گذارد و مدل آن
          // را از همان رجیستری کد می‌سازد؛ اینجا دوبراره نمی‌شود.
          subtitle: row.subtitle,
          trailing: row.trailing,
          onTap: (route?.trim().isNotEmpty ?? false)
              ? () => context.push(route!.trim())
              : null,
        );
      },
    );
  }
}
