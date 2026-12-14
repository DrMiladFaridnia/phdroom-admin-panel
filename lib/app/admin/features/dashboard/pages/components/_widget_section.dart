// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_widget_section.dart
//
// رندرکنندهٔ یک «ویت» از رجیستری بک‌اند — با المان‌های خودِ همین داشبورد.
//
// هیچ کارت، جدول، نمودار یا کامپوننت تازه‌ای اینجا ساخته نمی‌شود:
//   کادر        ← ShadowContainer (+ DialogHeader)
//   کارت عددی   ← OverviewTileWidget با همان پالت رنگ تمپلیت
//   ردیف لیست   ← ItemListTile
//   فیلتر       ← FilterDropdownButton
//   جدول        ← همان DataTable آراستهٔ TopVendorsTable
// این فایل فقط payload سرور را به ورودی همان المان‌ها تبدیل می‌کند.
// loading/empty/error/retry برای هر ویت جداست، چون هر ویت مستقل بارگذاری
// می‌شود (هیچ endpoint یکجایی وجود ندارد).

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:responsive_grid/responsive_grid.dart'
    show ResponsiveGridCol, ResponsiveGridRow;

// 🌎 Project imports:
import 'package:smart_admin_app/app/core/helpers/responsive/responsive_value_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_analytics_chart_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_customer_presenters.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_format.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_item_list_tile.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_quick_insights_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_region_map_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_widget_states.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

/// مقصد ناوبری از خودِ بک‌اند است؛ مسیر ننوشته یعنی «کلیک ندارد»، نه مسیر حدسی.
VoidCallback? _openFor(BuildContext context, String? route) {
  final target = route?.trim() ?? '';
  if (target.isEmpty) return null;
  return () => context.go(target);
}

/// کارت یک ویت + وضعیت بارگذاری/خطای مستقل آن.
class DashboardWidgetSection extends StatefulWidget {
  const DashboardWidgetSection({
    super.key,
    required this.def,
    this.height,
    this.contentPadding,
  });

  final DashboardWidgetDef def;
  final double? height;
  final EdgeInsetsGeometry? contentPadding;

  @override
  State<DashboardWidgetSection> createState() => _DashboardWidgetSectionState();
}

class _DashboardWidgetSectionState extends State<DashboardWidgetSection> {
  /// جعبهٔ جستجوی همین ویت؛ نص جستجو فقط با Enter (یا پاک‌شدن) به سرور می‌رود
  /// تا هر کلید یک درخواست تازه نسازد.
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final slot = provider.slot(widget.def.key);

    // اسکرین‌شات ۱۴۰۵/۰۷/۰۴: سکشن‌های دوره/آزمون/خبرِ متقاضی بیرون از باکس
    // تمپلیت‌اند — پنل رنگیِ گرد با هدرِ خودش، نه کادر سفیدِ جدول‌ها.
    final panelStyle = customerPanelFor(widget.def);
    if (panelStyle != null) {
      final panel = CustomerSectionPanel(
        style: panelStyle,
        title: widget.def.title,
        onViewAll: _openFor(context, widget.def.route),
        child: _buildBody(context, provider, slot),
      );
      return widget.height == null
          ? Padding(
              padding: EdgeInsetsDirectional.all(_gap(context)),
              child: panel,
            )
          : ConstrainedBox(
              constraints: BoxConstraints.tightFor(height: widget.height),
              child: Padding(
                padding: EdgeInsetsDirectional.all(_gap(context)),
                child: panel,
              ),
            );
    }

    // کارت‌های KPI در تمپلیت بی‌کادرند: هیچ ShadowContainer ای دورشان نمی‌رود.
    if (widget.def.kind == 'kpi') {
      final kpis = _buildBody(context, provider, slot);
      return widget.height == null
          ? Padding(
              padding: EdgeInsetsDirectional.all(_gap(context)),
              child: kpis,
            )
          : ConstrainedBox(
              constraints: BoxConstraints.tightFor(height: widget.height),
              child: Padding(
                padding: EdgeInsetsDirectional.all(_gap(context)),
                child: kpis,
              ),
            );
    }

    final card = LayoutBuilder(
      builder: (context, constraints) => ShadowContainer(
        margin: EdgeInsetsDirectional.all(_gap(context)),
        contentPadding:
            widget.contentPadding ??
            (widget.def.kind == 'table'
                // جدول خودش حاشیه دارد (contentPadding: zero)
                ? EdgeInsetsDirectional.zero
                : EdgeInsetsDirectional.all(_gap(context))),
        headerText: widget.def.title,
        // چیپ آیکون هدرِ ویت‌های متقاضی (اسکرین‌شات: کلاه دانش‌آموزی کنار
        // «دوره‌ها»، مغز کنار «آزمون‌های شخصیت») — تزئینی، از همان پالت کیت.
        leading: _customerHeaderIcon(context),
        // به عنوان کارت ~۱۷۰px جا می‌ماند و بقیهٔ عرض سهم فیلترهاست؛ آن‌ها
        // خودشان افقی اسکرول می‌شوند، پس هدر هرگز از کارت بیرون نمی‌زند.
        trailingConstraints: BoxConstraints(
          maxWidth: constraints.maxWidth.isFinite
              ? (constraints.maxWidth - 170).clamp(0.0, double.infinity)
              : double.infinity,
          maxHeight: 48,
        ),
        trailing: _headerTrailing(context, provider),
        child: _buildBody(context, provider, slot),
      ),
    );
    return widget.height == null
        ? card
        : ConstrainedBox(
            constraints: BoxConstraints.tightFor(height: widget.height),
            child: card,
          );
  }

  double _gap(BuildContext context) =>
      responsiveValue<double>(context, xs: 8, lg: 12) / 2;

  /// چیپ آیکون کنار عنوانِ ویت‌های متقاضی — تزئینی و بر پایهٔ کلید ویت؛
  /// بقیهٔ ویت‌ها هدرِ سادهٔ تمپلیت می‌مانند.
  Widget? _customerHeaderIcon(BuildContext context) {
    final def = widget.def;
    if (def.source != 'customer' || customerPresenterFor(def.key) == null) {
      return null;
    }
    // بقیهٔ پنل‌ها هدرِ اختصاصیِ خودشان را دارند؛ این چیپ فقط برای
    // ویت‌های متقاضیِ داخل باکس تمپلیت (مثل «کادر خدماتی») می‌ماند.
    if (customerPanelFor(def) != null) return null;
    final icon = switch (def.key) {
      'my_courses' || 'recommended_courses' => Icons.school,
      'my_exams' => Icons.psychology_alt,
      'customer_news' => Icons.newspaper,
      'my_staff' => Icons.support_agent,
      _ => null,
    };
    if (icon == null) return null;
    final theme = Theme.of(context);
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 18, color: theme.colorScheme.primary),
    );
  }

  /// سرِ کارت همان جای تمپلیت است: فیلترها و «مشاهده همه» در trailing هدر.
  /// نوار ارتفاعش محدود است، پس گزینه‌ها افقی اسکرول می‌شوند.
  Widget? _headerTrailing(BuildContext context, DashboardProvider provider) {
    final def = widget.def;
    final children = <Widget>[
      if (def.kind == 'chart') AnalyticsSelectors(def: def),
      ..._filterWidgets(context, provider),
      if (_openFor(context, def.route) case final onTap?)
        GestureDetector(
          onTap: onTap,
          child: Text.rich(
            const TextSpan(
              text: 'مشاهده همه',
              mouseCursor: SystemMouseCursors.click,
            ),
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
    ];
    if (children.isEmpty) return null;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final child in children)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 8),
              child: child,
            ),
        ],
      ),
    );
  }

  /// نوار فیلترهای همان ویت: فقط آنچه رجیستری اعلام کرده ساخته می‌شود، و
  /// گزینه‌ها عیناً whitelist سرورند — پس فیلتر هرگز دامنه را گسترش نمی‌دهد.
  List<Widget> _filterWidgets(
    BuildContext context,
    DashboardProvider provider,
  ) {
    final def = widget.def;
    return [
      for (final filter in def.filters.where((f) => f.isChoice))
        SizedBox(
          // کلید با خودِ مقدار: اگر provider فیلتر را بیرون از این ویجت
          // پاک کرد (نوسازی یا تغییر دامنه)، درراپ هم به «همه» برمی‌گردد.
          key: ValueKey(
            'widget-filter/${def.key}/${filter.key}='
            '${provider.widgetFilter(def.key, filter.key)}',
          ),
          width: 170,
          child: FilterDropdownButton<String>(
            value: provider.widgetFilter(def.key, filter.key),
            items: [
              DropdownMenuItem(value: '', child: Text('همه ${filter.label}')),
              for (final option in filter.options)
                DropdownMenuItem(
                  value: option.value,
                  child: Text(option.label),
                ),
            ],
            onChanged: (value) =>
                provider.setWidgetFilter(def.key, filter.key, value ?? ''),
          ),
        ),
      if (def.filter('search') != null)
        SizedBox(
          width: 220,
          child: AdminSearchField(
            controller: _search,
            hint: 'جستجو…',
            onSubmitted: (value) => provider.setSearch(def.key, value),
          ),
        ),
    ];
  }

  Widget _buildBody(
    BuildContext context,
    DashboardProvider provider,
    WidgetSlot slot,
  ) {
    if (slot.isLoading) return const WidgetLoadingState();
    if (slot.hasError) {
      return WidgetErrorState(
        message: slot.error,
        onRetry: () => provider.retry(widget.def.key),
      );
    }
    if (slot.data == null) {
      return WidgetEmptyState(
        title: widget.def.title);
    }
    // ارائهٔ اختصاصی بر پایهٔ کلید ویت، و فقط برای دادهٔ متقاضی؛ باقی ویت‌ها
    // همان رندرکنندهٔ `kind` را می‌بینند.
    if (widget.def.source == 'customer') {
      final payload = slot.as<CustomerPayload>();
      final presenter = customerPresenterFor(widget.def.key);
      if (payload != null && presenter != null) {
        return presenter(context, widget.def, payload);
      }
    }
    return switch (widget.def.kind) {
      'kpi' => _KpiBody(items: slot.as<List<KpiItem>>() ?? const []),
      'table' => _TableBody(def: widget.def, payload: slot.as<TablePayload>()),
      'cards' when widget.def.source == 'customer' => _CustomerCardsBody(
        payload: slot.as<CustomerPayload>(),
        title: widget.def.title,
        // رجیستری می‌گوید کارت کجای صفحه است: ردیفِ بالای صفحه، یا شبکهٔ
        // دو‌در‌دو (مثل «چهار آزمون»).
        perRow: widget.def.section == 'hero' ? null : 2,
      ),
      'calendar' when widget.def.source == 'customer' => _EventBody(
        events: slot.as<CustomerPayload>()?.events ?? const [],
        grouped: true,
      ),
      'calendar' => _EventBody(
        events: slot.as<List<DashboardEvent>>() ?? const [],
        grouped: true,
      ),
      'list' when widget.def.source == 'activity' => _ActivityBody(
        def: widget.def,
        payload: slot.as<ActivityPayload>(),
      ),
      // لیست جلسات متقاضی همان رویدادها را دارد ⇒ همان رندرکنندهٔ جلسات
      'list'
          when widget.def.source == 'customer' &&
              (slot.as<CustomerPayload>()?.events.isNotEmpty ?? false) =>
        _EventBody(events: slot.as<CustomerPayload>()!.events),
      'list' when widget.def.source == 'customer' => _CustomerRowsBody(
        payload: slot.as<CustomerPayload>(),
        title: widget.def.title,
      ),
      'slider' when widget.def.source == 'customer' => _CustomerSliderBody(
        payload: slot.as<CustomerPayload>(),
        title: widget.def.title,
      ),
      'list' => _EventBody(events: slot.as<List<DashboardEvent>>() ?? const []),
      'map' => _MapBody(payload: slot.as<MapPayload>(), provider: provider),
      'chart' => DashboardAnalyticsChart(
        def: widget.def,
        result: slot.as<AnalyticsResult>(),
      ),
      'cards' when widget.def.source == 'insights' => _QuickInsightsBody(
        payload: slot.as<QuickInsightsPayload>(),
        title: widget.def.title,
      ),
      _ => WidgetEmptyState(
        title: widget.def.title),
    };
  }
}

// ============================================================
// 📌 ردیف کارت‌های تمپلیت (OverviewTileWidget)
// ============================================================

/// یک کاشی آمادهٔ رندر: متن مقدار از قبل قالب‌بندی شده تا رقم فارسی بماند و
/// کارتِ بی‌مقدار اسلات مقدار نسازد.
@immutable
class _Tile {
  const _Tile({
    required this.key,
    required this.label,
    required this.text,
    this.onTap,
  });

  final String key;
  final String label;
  final String text;
  final VoidCallback? onTap;
}

class _OverviewTiles extends StatelessWidget {
  const _OverviewTiles({required this.tiles, this.perRow});

  final List<_Tile> tiles;

  /// اگر تنظیم شود، هر ردیف دقیقاً همین تعداد کارت دارد (شبکهٔ دو‌در‌دو).
  final int? perRow;

  @override
  Widget build(BuildContext context) {
    if (tiles.isEmpty) return const WidgetEmptyState(
      title: 'کارت‌ها');
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final padding = responsiveValue<double>(context, xs: 16, lg: 24) / 2.5;
    // ردیف کامل (perRow == null) یعنی همان قاعدهٔ شبکهٔ ۱۰۰ تایی تمپلیت؛
    // شبکهٔ دونفرهٔ کارت‌های متقاضی اسپنش را از تعداد کارت می‌گیرد.
    final span = (100 / (perRow ?? tiles.length)).floor().clamp(14, 100);

    return ResponsiveGridRow(
      rowSegments: 100,
      children: [
        for (var i = 0; i < tiles.length; i++)
          ResponsiveGridCol(
            lg: perRow == null ? (width < 1400 ? 33 : 20) : span,
            md: perRow == null ? (width < 768 ? 50 : 33) : span.clamp(25, 50),
            xs: perRow == null ? 100 : (span <= 25 ? 50 : 100),
            child: Padding(
              padding: EdgeInsetsDirectional.all(padding),
              child: GestureDetector(
                onTap: tiles[i].onTap,
                child: OverviewTileWidget(
                  valueText: tiles[i].text,
                  title: tiles[i].label,
                  imagePath: _kpiIcon(tiles[i].key, i),
                  iconSize: 60,
                  iconAlignment: IconAlignment.end,
                  iconRadius: BorderRadius.zero,
                  iconBackgroundColor: Colors.transparent,
                  tileColor: _tilePalette[i % _tilePalette.length].withValues(
                    alpha: isDark ? 0.2 : 1,
                  ),
                  valueStyle: theme.textTheme.titleLarge?.copyWith(
                    color: isDark ? Colors.white : null,
                  ),
                  titleStyle: theme.textTheme.bodyLarge?.copyWith(
                    color: isDark ? Colors.white : null,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// پالت کاشی‌های تمپلیت (همان رنگ‌های «Overviews» نسخهٔ اصلی).
const List<Color> _tilePalette = [
  Color(0xffFFD7FD),
  Color(0xffddecff),
  Color(0xffEDD9FF),
  Color(0xffFFE5D9),
  Color(0xffCFFEEC),
];

const String _iconDir = 'assets/images/widget_images/dashboard_overview_icon';

/// آیکون تمپلیت بر پایهٔ کلید داده؛ اگر کلید شناخته‌شده نبود، چرخشی از همان
/// مجموعهٔ آیکون‌ها — هیچ آیکون تازه‌ای اضافه نمی‌شود.
String _kpiIcon(String key, int index) {
  const pool = [
    '$_iconDir/total_orders.svg',
    '$_iconDir/total_products.svg',
    '$_iconDir/total_stores.svg',
    '$_iconDir/total_user.svg',
    '$_iconDir/total_revenue.svg',
    '$_iconDir/total_currency.svg',
    '$_iconDir/total_questions.svg',
    '$_iconDir/total_rewards.svg',
  ];
  if (key.contains('revenue') || key.contains('sales')) {
    return '$_iconDir/total_revenue.svg';
  }
  if (key.contains('coverage')) return '$_iconDir/total_currency.svg';
  if (key.contains('center')) return '$_iconDir/total_stores.svg';
  if (key.contains('region')) return '$_iconDir/total_orders.svg';
  if (key.contains('case')) return '$_iconDir/document_icon.png';
  if (key.contains('girl') || key.contains('boy') || key.contains('customer')) {
    return '$_iconDir/total_user.svg';
  }
  if (key.contains('session') ||
      key.contains('evaluation') ||
      key.contains('action')) {
    return '$_iconDir/total_questions.svg';
  }
  if (key.contains('introduction') || key.contains('marriage')) {
    return '$_iconDir/total_products.svg';
  }
  if (key.contains('registration')) return '$_iconDir/total_rewards.svg';
  return pool[index % pool.length];
}

class _KpiBody extends StatelessWidget {
  const _KpiBody({required this.items});

  final List<KpiItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const WidgetEmptyState(
        title: 'شاخص‌ها');
    }
    return _OverviewTiles(
      tiles: [
        for (final item in items)
          _Tile(
            key: item.key,
            label: item.label,
            text: _moneyText(item.key, item.value),
          ),
      ],
    );
  }
}

/// مبلغ‌ها ریالی‌اند؛ بقیهٔ شاخص‌ها فقط رقم فارسی.
String _moneyText(String key, num value) =>
    (key.contains('revenue') || key.contains('sales'))
    ? '${faNumber(value)} ریال'
    : faNumber(value);

// ============================================================
// 📌 ردیف KPI صفحه — کاشی تمپلیت بدون باکس سفید
// ============================================================

/// همان ردیف «Overviews» تمپلیت: کاشی‌ها بی‌کادر روی زمینهٔ صفحه.
/// ویت‌ها را رجیستری اعلام کرده؛ این ویجت شاخص‌های آمادهٔ آن‌ها را در یک
/// ردیف ادغام می‌کند. بارگذاری/خطای هر ویت در همان `DashboardWidgetSection`
/// می‌ماند (استقلالِ هر ویت) و اینجا فقط دادهٔ ready رندر می‌شود.
class DashboardKpiBand extends StatelessWidget {
  const DashboardKpiBand({super.key, required this.defs});

  final List<DashboardWidgetDef> defs;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final tiles = <_Tile>[
      for (final def in defs)
        for (final item
            in provider.slot(def.key).as<List<KpiItem>>() ?? const <KpiItem>[])
          _Tile(
            key: item.key,
            label: item.label,
            text: _moneyText(item.key, item.value),
          ),
    ];
    if (tiles.isEmpty) return const SizedBox.shrink();
    // ردیف مستقیم، بی‌باکس و بی‌پداف اضافه — دقیقاً جای «Overviews» در تمپلیت.
    return _OverviewTiles(tiles: tiles);
  }
}

// ============================================================
// 📌 جدول — همان AdminTableBox کیت ادمین
// ============================================================

class _TableBody extends StatelessWidget {
  const _TableBody({required this.def, required this.payload});

  final DashboardWidgetDef def;
  final TablePayload? payload;

  /// پهنای حداقلی هر ستون از flex اعلام‌شدهٔ سرور؛ جمعشان عرض اسکرول افقی
  /// جدول است (همان اندازه‌های ثابت تمپلیت).
  static double _widthFor(TableColumn column) => switch (column.flex) {
    >= 3 => 220,
    2 => 175,
    _ => 120,
  };

  @override
  Widget build(BuildContext context) {
    final table = payload;
    if (table == null) return const WidgetLoadingState();
    if (table.isEmpty) return WidgetEmptyState(
      title: def.title);
    final provider = context.read<DashboardProvider>();

    final columns = [
      for (final c in table.columns)
        AdminColumn(
          c.label,
          flex: c.flex,
          alignment: AlignmentDirectional.center,
        ),
    ];
    final rows = [
      for (var r = 0; r < table.rows.length; r++)
        AdminRowData(
          cells: [
            for (var i = 0; i < table.columns.length; i++)
              _cellFor(
                table,
                r,
                i,
                i < table.rows[r].length ? table.rows[r][i] : null,
              ),
          ],
          mobile: [
            for (var i = 0; i < table.columns.length; i++)
              AdminMobileField(
                table.columns[i].label,
                cellToText(i < table.rows[r].length ? table.rows[r][i] : null),
              ),
          ],
        ),
    ];

    return AdminTableBox(
      columns: columns,
      rows: rows,
      minRowWidth: table.columns.fold<double>(
        0,
        (sum, c) => sum + _widthFor(c),
      ),
      page: table.pages > 1 ? table.page : null,
      pages: table.pages > 1 ? table.pages : null,
      onPage: table.pages > 1 ? (p) => provider.setPage(def.key, p) : null,
      rangeText: 'مجموع: ${faNumber(table.total)}',
    );
  }

  /// سلول آدم اگر سرور جنسیت ردیف را اعلام کرده باشد آواتار می‌گیرد؛
  /// بی‌آن فقط متن است (واژگان null: جای خالی placeholder نمی‌سازد).
  static Widget _cellFor(TablePayload table, int row, int column, Object? raw) {
    final gender = column == _avatarColumn(table, row)
        ? _avatarGender(table, row)
        : null;
    return _CellText(raw, avatarGender: gender);
  }

  static String? _avatarGender(TablePayload table, int row) =>
      row < table.avatarGenders.length ? table.avatarGenders[row] : null;

  static int _avatarColumn(TablePayload table, int row) =>
      row < table.avatarColumns.length ? table.avatarColumns[row] : 1;
}

class _CellText extends StatelessWidget {
  const _CellText(this.raw, {this.avatarGender});

  final Object? raw;

  /// 'female' | 'male' | null — همان اعلام اختیاری سرور.
  final String? avatarGender;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      cellToText(raw),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium,
    );
    final gender = avatarGender;
    if (gender != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _GenderAvatarCell(gender: gender),
          const SizedBox(width: 6),
          Expanded(child: text),
        ],
      );
    }
    return text;
  }
}

/// آواتار دایرهٔ جنسیت — همان تصویر boys/girls که در فهرست پرونده‌ها استفاده
/// می‌شود؛ جنسیتِ ناشناکه هرگز به این ویجت نمی‌رسد.
class _GenderAvatarCell extends StatelessWidget {
  const _GenderAvatarCell({required this.gender});

  final String gender;

  static const double _size = 26;

  @override
  Widget build(BuildContext context) {
    final path = gender == 'female'
        ? 'assets/images/gender_image/girls.png'
        : 'assets/images/gender_image/boys.png';
    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: SmartImage.asset(
        path,
        width: _size,
        height: _size,
        fit: BoxFit.cover,
        cacheWidth: (MediaQuery.devicePixelRatioOf(context) * _size).round(),
        cacheHeight: (MediaQuery.devicePixelRatioOf(context) * _size).round(),
        errorBuilder: (context, error, stack) =>
            const SizedBox(width: _size, height: _size),
      ),
    );
  }
}

// ============================================================
// 📌 رویدادهای جلسات و تقویم — همان ItemListTile
// ============================================================

/// ارتفاع پیش‌فرض ListTile دوخطی؛ فاصله‌ها جداگانه به extent اضافه می‌شوند.
const double _kListTileExtent = 72;
const double _kEventGap = 10;
const double _kActivityGap = 8;
const double _kDayHeaderExtent = 32;
const double _kGroupGap = 14;

/// ListView با ارتفاع معلوم و itemExtent — بدون shrinkWrap.
Widget _extentList({
  required int itemCount,
  required double Function(int index) extentFor,
  required IndexedWidgetBuilder itemBuilder,
}) {
  if (itemCount <= 0) return const SizedBox.shrink();
  var natural = 0.0;
  for (var i = 0; i < itemCount; i++) {
    natural += extentFor(i);
  }
  return LayoutBuilder(
    builder: (context, constraints) {
      final maxH = constraints.maxHeight;
      final tight = constraints.hasBoundedHeight &&
          (maxH - constraints.minHeight).abs() < 0.5;
      final list = ListView.builder(
        padding: EdgeInsets.zero,
        physics: const ClampingScrollPhysics(),
        itemCount: itemCount,
        itemExtentBuilder: (index, _) => extentFor(index),
        itemBuilder: itemBuilder,
      );
      if (tight) return list;
      final height = maxH.isFinite
          ? (natural < maxH ? natural : maxH)
          : natural;
      return SizedBox(height: height, child: list);
    },
  );
}

class _EventBody extends StatelessWidget {
  const _EventBody({required this.events, this.grouped = false});

  final List<DashboardEvent> events;
  final bool grouped;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const WidgetEmptyState(
        title: 'جلسات');
    }
    if (!grouped) {
      return _extentList(
        itemCount: events.length,
        extentFor: (index) => index == events.length - 1
            ? _kListTileExtent
            : _kListTileExtent + _kEventGap,
        itemBuilder: (context, index) {
          final tile = _eventTile(events[index]);
          if (index == events.length - 1) return tile;
          return Padding(
            padding: const EdgeInsets.only(bottom: _kEventGap),
            child: tile,
          );
        },
      );
    }
    final byDay = <String, List<DashboardEvent>>{};
    for (final event in events) {
      final day = event.start == null
          ? notRecorded
          : DateHelper.toPersianDateShort(event.start!.toLocal());
      byDay.putIfAbsent(day, () => []).add(event);
    }
    final days = byDay.keys.toList(growable: false);
    final extents = <double>[];
    final rows = <Widget Function(BuildContext)>[];
    for (var d = 0; d < days.length; d++) {
      final day = days[d];
      final dayEvents = byDay[day]!;
      extents.add(_kDayHeaderExtent);
      rows.add(
        (context) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            day,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      );
      for (final event in dayEvents) {
        extents.add(_kListTileExtent);
        rows.add((context) => _eventTile(event));
      }
      if (d != days.length - 1) {
        extents.add(_kGroupGap);
        rows.add((context) => const SizedBox.shrink());
      }
    }
    return _extentList(
      itemCount: rows.length,
      extentFor: (index) => extents[index],
      itemBuilder: (context, index) => rows[index](context),
    );
  }

  /// فیلدهای اختیاریِ خالی slot نمی‌سازند (قاعدهٔ null داشبورد).
  Widget _eventTile(DashboardEvent event) {
    return ItemListTile(
      title: event.title,
      subtitle: [
        event.holder,
        event.location,
        if (event.caseNumber.isNotEmpty) event.caseNumber,
      ].where((v) => v.isNotEmpty).join(' · '),
      trailing: event.start == null
          ? ''
          : DateHelper.toPersianTime(event.start!.toLocal()),
    );
  }
}

// ============================================================
// 📌 فعالیت — همان سیستم ممیزی (AuditLog) روی ItemListTile
// ============================================================

class _ActivityBody extends StatelessWidget {
  const _ActivityBody({required this.def, required this.payload});

  final DashboardWidgetDef def;
  final ActivityPayload? payload;

  @override
  Widget build(BuildContext context) {
    final data = payload;
    if (data == null) return const WidgetLoadingState();
    final provider = context.read<DashboardProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: data.isEmpty
              ? WidgetEmptyState(
                title: def.title)
              : _extentList(
                  itemCount: data.items.length,
                  extentFor: (index) => index == data.items.length - 1
                      ? _kListTileExtent
                      : _kListTileExtent + _kActivityGap,
                  itemBuilder: (context, index) {
                    final item = data.items[index];
                    // جملهٔ کاملِ بک‌اند (headline) و توضیحِ لاگ (detail)؛
                    // اگر سرورِ قدیمی جمله نفرستاد، همان عنوان و «کاربر · عمل».
                    final subtitle = item.headline.isNotEmpty
                        ? item.detail
                        : [
                            item.user,
                            item.action,
                          ].where((v) => v.isNotEmpty).join(' · ');
                    final tile = ItemListTile(
                      title: item.mainText,
                      subtitle: subtitle,
                      trailing: item.date == null
                          ? notRecorded
                          : DateHelper.toPersianDateTime(item.date!.toLocal()),
                    );
                    if (index == data.items.length - 1) return tile;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: _kActivityGap),
                      child: tile,
                    );
                  },
                ),
        ),
        if (data.pages > 1)
          AdminPaginationBar(
            page: data.page,
            pages: data.pages,
            onPage: (p) => provider.setPage(def.key, p),
            rangeText: 'مجموع: ${faNumber(data.total)}',
          ),
      ],
    );
  }
}

// ============================================================
// 📌 جمع‌بندی سریع — کاشی‌های جملهٔ آماده با عدد و رنگ هشدار
// ============================================================

class _QuickInsightsBody extends StatelessWidget {
  const _QuickInsightsBody({required this.payload, required this.title});

  final QuickInsightsPayload? payload;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (payload == null) return const WidgetLoadingState();
    if (payload!.isEmpty) return WidgetEmptyState(
      title: title);
    return DashboardQuickInsights(items: payload!.items);
  }
}

class _MapBody extends StatelessWidget {
  const _MapBody({required this.payload, required this.provider});

  final MapPayload? payload;
  final DashboardProvider provider;

  @override
  Widget build(BuildContext context) {
    final data = payload;
    if (data == null) return const WidgetLoadingState();
    if (data.isEmpty) return WidgetEmptyState(
      title: 'نقشهٔ موسسه‌ها');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'پوشش داده: ${faPercent(data.coveragePercent)} · '
          'موسسه‌ها: ${faNumber(data.regions.length)} · '
          'مراکز: ${faNumber(data.centers.length)}',
          style: AdminText.soft,
        ),
        Expanded(
          child: DashboardRegionMapCard(
            payload: data,
            onRegion: provider.selectRegion,
            onCenter: provider.narrowToCenter,
            onClear: provider.clearNarrowing,
            selectedRegionId: provider.regionId,
            selectedCenterId: provider.centerId,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 📌 ویت‌های متقاضی — کاشی و ردیف تمپلیت، داده از /customer/
// ============================================================

class _CustomerRowsBody extends StatelessWidget {
  const _CustomerRowsBody({required this.payload, required this.title});

  final CustomerPayload? payload;
  final String title;

  @override
  Widget build(BuildContext context) {
    final data = payload;
    if (data == null) return const WidgetLoadingState();
    if (data.rows.isEmpty) return WidgetEmptyState(
      title: title);
    return ListView.separated(
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      itemCount: data.rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final row = data.rows[index];
        return ItemListTile(
          imagePath: row.imagePath,
          title: row.title,
          subtitle: row.subtitle,
          trailing: row.trailing,
          onTap: _openFor(context, row.route),
        );
      },
    );
  }
}

class _CustomerCardsBody extends StatelessWidget {
  const _CustomerCardsBody({
    required this.payload,
    required this.title,
    this.perRow,
  });

  final CustomerPayload? payload;
  final String title;

  /// تعداد کارت در هر ردیف (شبکهٔ دو‌در‌دو); null یعنی یک ردیف.
  final int? perRow;

  @override
  Widget build(BuildContext context) {
    final data = payload;
    if (data == null) return const WidgetLoadingState();
    if (data.rows.isEmpty) return WidgetEmptyState(
      title: title);
    final tiles = _OverviewTiles(
      perRow: perRow,
      tiles: [
        for (final row in data.rows)
          _Tile(
            key: row.key,
            label: row.title,
            // کارتِ بی‌مقدار (فقط‌ناوبری) اسلات مقدار نمی‌سازد.
            text: row.trailing,
            onTap: _openFor(context, row.route),
          ),
      ],
    );
    if (data.quickActions.isEmpty) return tiles;
    // کیف‌پول/پشتیبانی/پروفایل KPI نیستند: ردیف دسترسی سریع، نه کاشی.
    final grid = Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
      child: tiles,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // اسلات خودساز («cards» در صفحه ارتفاع نمی‌گیرد) «جای‌مانده» ندارد؛
        // Expanded روی ارتفاع بی‌نهایت خودِ layout را می‌شکند.
        final filled = constraints.hasBoundedHeight
            ? Expanded(child: SingleChildScrollView(child: grid))
            : grid;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            filled,
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 8, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final action in data.quickActions)
                    AdminButton(
                      label: action.title,
                      kind: AdminButtonKind.ghost,
                      onPressed: _openFor(context, action.route),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// اسلایدر متقاضی: کارت‌ها کنار هم و افقی اسکرول می‌شوند (نه ردیف جدولی).
/// همان کارت تمپلیت است، فقط در جهت محورِ عرضی.
class _CustomerSliderBody extends StatelessWidget {
  const _CustomerSliderBody({required this.payload, required this.title});

  final CustomerPayload? payload;
  final String title;

  @override
  Widget build(BuildContext context) {
    final data = payload;
    if (data == null) return const WidgetLoadingState();
    if (data.rows.isEmpty) return WidgetEmptyState(
      title: title);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 8,
        vertical: 6,
      ),
      // ارتفاع از خودِ کارت‌ها می‌آید؛ عدد ثابت، کارتِ با متن بلند را سرریز
      // می‌کرد. IntrinsicHeight همهٔ کارت‌ها را هم‌قد نگه می‌دارد.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < data.rows.length; i++)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 10),
                child: _sliderCard(context, data.rows[i], i, isDark),
              ),
          ],
        ),
      ),
    );
  }

  /// یک کارت اسلایدر: همان OverviewTileWidget با پالت تمپلیت.
  Widget _sliderCard(
    BuildContext context,
    CustomerListItem row,
    int index,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 250,
      child: GestureDetector(
        onTap: _openFor(context, row.route),
        child: OverviewTileWidget(
          // هر دو فیلدِ انسانی‌شدهٔ سرور (پیشرفت و تاریخ شمسی) روی کارت؛
          // فیلد خالی اسلات نمی‌سازد و بی‌مقدار کارت فقط عنوان دارد.
          valueText: [
            row.subtitle,
            row.trailing,
          ].where((v) => v.isNotEmpty).join(' · '),
          title: row.title,
          imagePath: row.imagePath,
          iconSize: 48,
          iconRadius: BorderRadius.circular(8),
          tileColor: _tilePalette[index % _tilePalette.length].withValues(
            alpha: isDark ? 0.2 : 1,
          ),
          valueStyle: theme.textTheme.titleMedium?.copyWith(
            color: isDark ? Colors.white : null,
          ),
          titleStyle: theme.textTheme.bodyMedium?.copyWith(
            color: isDark ? Colors.white : null,
          ),
        ),
      ),
    );
  }
}
