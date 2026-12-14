// lib/app/pages/matchmaking/views/marriage_files_list_view.dart
//
// صفحهٔ «لیست ازدواج‌کرده‌ها» — پنل ادمین CRM فارسی RTL
// استایل عین case_files_list_view.dart (مدیریت متقاضی):
//   دسکتاپ: اتمسفر + هیرو + نوار ابزار + کارت‌های شناور با hover
//   موبایل: جستجو + فیلتر (شیت) + کارت‌های عمودی هم‌طرح
// محتوا: دو آواتار، وضعیت ازدواج، مرکز، شمارهٔ زوج، اکشن مشاهده

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/matchmaking/models/marriage_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/services/marriage_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

/// گزینه‌های مرتب‌سازی (سمت‌کلاینت روی ردیف‌های بارگذاری‌شده).
enum MarriageSort {
  newest('newest', 'جدیدترین ازدواج'),
  oldest('oldest', 'قدیمی‌ترین ازدواج'),
  status('status', 'بر اساس وضعیت'),
  husbandName('husband', 'نام آقا (الفبایی)'),
  wifeName('wife', 'نام خانم (الفبایی)');

  const MarriageSort(this.key, this.label);
  final String key;
  final String label;
}

class MarriageFilesListView extends StatefulWidget {
  const MarriageFilesListView({super.key, this.onMarriageTap});

  /// باز کردن داشبورد خانوادهٔ یک زوج (شناسهٔ پروندهٔ زوج)
  final ValueChanged<int>? onMarriageTap;

  static const double mobileBreakpoint = 720;

  @override
  State<MarriageFilesListView> createState() => _MarriageFilesListViewState();
}

class _MarriageFilesListViewState extends State<MarriageFilesListView> {
  final MarriageService _service = MarriageService();
  final ScrollController _scrollController = ScrollController();
  final ScrollController _desktopScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  List<MarriageRow> _rows = const [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isDisposed = false;
  bool _isInitialized = false;
  bool _scopeWaitStarted = false;
  String? _error;

  int _page = 1;
  int _count = 0;
  bool _hasMore = false;

  String _searchQuery = '';
  String _statusFilter = ''; // '' = همه | active | divorced | annulled
  MarriageSort _sort = MarriageSort.newest;

  static const int _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Provider.of<CenterProvider>(context, listen: true);
    _maybeLoad();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _scrollController.dispose();
    _desktopScrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        _hasMore &&
        !_isLoading &&
        !_isLoadingMore) {
      _load(append: true);
    }
  }

  void _maybeLoad() {
    if (_isDisposed || !mounted || _isInitialized || _scopeWaitStarted) return;
    _scopeWaitStarted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _startLoadWhenScoped());
  }

  /// باگ ۳۱ — تا دامنهٔ واقعی hydrate نشود با center_id=-1 لیست خالی/۴۰۳ نگیر.
  Future<void> _startLoadWhenScoped() async {
    if (_isDisposed || !mounted || _isInitialized) return;
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    final scopeReady = await waitForConcreteCenterScope(context);
    if (_isDisposed || !mounted) return;
    if (!scopeReady) {
      setState(() {
        _isLoading = false;
        _error =
            'دامنهٔ مرکز هنوز آماده نیست. تلاش مجدد بزنید یا نقش/مرکز را از سایدبار انتخاب کنید.';
      });
      _scopeWaitStarted = false;
      return;
    }
    if (_isInitialized) return;
    _isInitialized = true;
    await _load();
  }

  Future<void> _load({int? page, bool append = false}) async {
    if (_isDisposed || !mounted) return;
    final center = Provider.of<CenterProvider>(context, listen: false);
    final target = page ?? (append ? _page + 1 : 1);

    if (append) {
      setState(() => _isLoadingMore = true);
    } else {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    final result = await _service.getMarriages(
      page: target,
      centerId: center.centerId,
      regionId: center.regionId,
      status: _statusFilter,
      search: _searchQuery,
      pageSize: _pageSize,
    );

    if (_isDisposed || !mounted) return;
    setState(() {
      _isLoading = false;
      _isLoadingMore = false;
      if (result['success'] == true) {
        final list = (result['results'] as List).cast<MarriageRow>();
        _rows = append ? [..._rows, ...list] : list;
        _count = (result['count'] as int?) ?? _rows.length;
        _page = target;
        _hasMore = result['hasNext'] == true;
        _error = null;
      } else {
        _error = (result['error'] ?? 'خطا در دریافت اطلاعات').toString();
      }
    });
  }

  void _goToPreviousPage() {
    if (_page <= 1) return;
    _load(page: _page - 1);
    if (_desktopScrollController.hasClients) _desktopScrollController.jumpTo(0);
  }

  void _goToNextPage() {
    if (!_hasMore) return;
    _load(page: _page + 1);
    if (_desktopScrollController.hasClients) _desktopScrollController.jumpTo(0);
  }

  // ============================================================
  // 📌 مرتب‌سازی سمت کلاینت
  // ============================================================

  List<MarriageRow> get _sortedRows {
    final rows = List<MarriageRow>.of(_rows);
    int cmpDate(DateTime? a, DateTime? b) {
      final x = a ?? DateTime(1900);
      final y = b ?? DateTime(1900);
      return x.compareTo(y);
    }

    switch (_sort) {
      case MarriageSort.newest:
        rows.sort((a, b) => cmpDate(b.marriedAt, a.marriedAt));
      case MarriageSort.oldest:
        rows.sort((a, b) => cmpDate(a.marriedAt, b.marriedAt));
      case MarriageSort.status:
        rows.sort((a, b) => a.status.compareTo(b.status));
      case MarriageSort.husbandName:
        rows.sort(
          (a, b) =>
              (a.husband?.lastName ?? '').compareTo(b.husband?.lastName ?? ''),
        );
      case MarriageSort.wifeName:
        rows.sort(
          (a, b) => (a.wife?.lastName ?? '').compareTo(b.wife?.lastName ?? ''),
        );
    }
    return rows;
  }

  void _setSearchQuery(String query) {
    _searchQuery = query.trim();
    _load();
  }

  void _setStatusFilter(String value) {
    setState(() => _statusFilter = value);
    _load();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _statusFilter = '';
      _sort = MarriageSort.newest;
    });
    _load();
  }

  // ============================================================
  // 📱 شیت فیلتر موبایل (اسلاید از پایین)
  // ============================================================

  Future<void> _openMobileFilters() async {
    final result =
        await showModalBottomSheet<({String status, MarriageSort sort})>(
          context: context,
          backgroundColor: context.cardBackground,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          builder: (sheetContext) {
            String status = _statusFilter;
            MarriageSort sort = _sort;
            return StatefulBuilder(
              builder: (context, setSheetState) {
                return SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                    children: [
                      Text(
                        'فیلترها',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: context.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'وضعیت',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: context.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final (key, label) in _kStatusOptions)
                        _SheetOption(
                          label: label,
                          selected: status == key,
                          onTap: () => setSheetState(() => status = key),
                        ),
                      const SizedBox(height: 12),
                      Text(
                        'مرتب‌سازی',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: context.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final s in MarriageSort.values)
                        _SheetOption(
                          label: s.label,
                          selected: sort == s,
                          onTap: () => setSheetState(() => sort = s),
                        ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => setSheetState(() {
                                status = '';
                                sort = MarriageSort.newest;
                              }),
                              icon: const Icon(
                                IconsaxPlusLinear.refresh,
                                size: 18,
                              ),
                              label: const Text('بازنشانی'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => Navigator.of(
                                sheetContext,
                              ).pop((status: status, sort: sort)),
                              icon: const Icon(
                                IconsaxPlusLinear.tick_circle,
                                size: 18,
                              ),
                              label: const Text('اعمال'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
    if (_isDisposed || !mounted || result == null) return;
    setState(() => _sort = result.sort);
    if (result.status != _statusFilter) {
      _statusFilter = result.status;
      _load();
    }
  }

  static const _kStatusOptions = <(String, String)>[
    ('', 'همه'),
    ('active', 'پایدار'),
    ('divorced', 'جدایی'),
    ('annulled', 'فسخ'),
  ];

  // ============================================================
  // 📌 Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    // بدون Scaffold تو در تو — شل خودش Scaffold دارد. Material + expand
    // تا RenderBox بدون size و hit-test (صفحهٔ سفید) پیش نیاید.
    final Color pageBg = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF0B1520)
        : const Color(0xFFF3F8F7);
    return Material(
      color: pageBg,
      child: SizedBox.expand(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isMobile =
                constraints.maxWidth < MarriageFilesListView.mobileBreakpoint;
            return isMobile
                ? _MobileMarriageListView(
                    scrollController: _scrollController,
                    rows: _sortedRows,
                    searchController: _searchController,
                    onSearchChanged: _setSearchQuery,
                    onOpenFilters: _openMobileFilters,
                    onMarriageTap: widget.onMarriageTap,
                    isLoading: _isLoading,
                    isLoadingMore: _isLoadingMore,
                    hasMore: _hasMore,
                    hasRows: _rows.isNotEmpty,
                    error: _error,
                    onRetry: () => _load(),
                    statusFilter: _statusFilter,
                  )
                : _buildDesktop(context);
          },
        ),
      ),
    );
  }

  Widget _buildDesktop(BuildContext context) {
    return CustomScrollView(
      controller: _desktopScrollController,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Toolbar(
                  searchController: _searchController,
                  onSearchChanged: _setSearchQuery,
                  statusFilter: _statusFilter,
                  onStatusChanged: _setStatusFilter,
                  sort: _sort,
                  onSortChanged: (s) => setState(() => _sort = s),
                  onReset: _resetFilters,
                ),
                const SizedBox(height: 18),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          sliver: _buildDesktopListSliver(context),
        ),
      ],
    );
  }

  Widget _buildDesktopListSliver(BuildContext context) {
    final rows = _sortedRows;
    final isLoading = _isLoading && rows.isEmpty;
    final hasError = _error != null && rows.isEmpty;
    final hasFilters =
        _statusFilter.isNotEmpty || _sort != MarriageSort.newest;

    if (isLoading) {
      return const SliverToBoxAdapter(
        child: _EmptyStateBox(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (hasError) {
      return SliverToBoxAdapter(
        child: _EmptyStateBox(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                IconsaxPlusLinear.danger,
                size: 48,
                color: context.error.withValues(alpha: 0.45),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _load(),
                icon: const Icon(IconsaxPlusLinear.refresh, size: 18),
                label: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      );
    }

    if (rows.isEmpty) {
      return SliverToBoxAdapter(
        child: _EmptyStateBox(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                IconsaxPlusLinear.search_status,
                size: 48,
                color: context.onSurfaceVariant.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 12),
              Text(
                'هیچ ازدواج موفقی یافت نشد',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.onSurfaceVariant,
                ),
              ),
              if (hasFilters) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _resetFilters,
                  icon: const Icon(IconsaxPlusLinear.refresh, size: 18),
                  label: const Text('پاک کردن فیلترها'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return SliverMainAxisGroup(
      slivers: [
        SliverList.builder(
          itemCount: rows.length,
          addAutomaticKeepAlives: false,
          addRepaintBoundaries: true,
          itemBuilder: (context, i) => Padding(
            padding: EdgeInsets.only(bottom: i == rows.length - 1 ? 0 : 12),
            child: _DesktopMarriageCard(
              row: rows[i],
              onMarriageTap: widget.onMarriageTap,
            ),
          ),
        ),
        if (_isLoadingMore)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
        SliverToBoxAdapter(
          child: _MarriagePaginationBar(
            total: _count,
            shown: _rows.length,
            page: _page,
            pageSize: _pageSize,
            onPrevious: _goToPreviousPage,
            onNext: _goToNextPage,
          ),
        ),
      ],
    );
  }
}

class _EmptyStateBox extends StatelessWidget {
  const _EmptyStateBox({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 280,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.cardBackground.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.outlineVariant),
      ),
      child: child,
    );
  }
}

class _DesktopMarriageCard extends StatelessWidget {
  const _DesktopMarriageCard({required this.row, this.onMarriageTap});

  final MarriageRow row;
  final ValueChanged<int>? onMarriageTap;

  @override
  Widget build(BuildContext context) {
    final statusFg = _statusColor(context, row.status);
    final statusBg = _statusBg(context, row.status);
    final date = row.marriedAt != null
        ? DateHelper.toPersianDateShort(row.marriedAt!)
        : '—';
    final time = row.marriedAt != null
        ? DateHelper.toPersianTime(row.marriedAt!)
        : '—';
    final coupleCode = row.coupleNumber.trim().isEmpty
        ? '—'
        : NumberHelper.toPersian(row.coupleNumber);
    final wifeName = _personName(row.wife);
    final husbandName = _personName(row.husband);
    final center = (row.centerName ?? '').trim();
    final region = (row.regionName ?? '').trim();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.outlineVariant.withValues(alpha: 0.8),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onMarriageTap != null ? () => onMarriageTap!(row.id) : null,
          child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 5,
                    decoration: BoxDecoration(
                      color: statusFg,
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(20),
                        bottomRight: Radius.circular(20),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: Row(
                              children: [
                                _CoupleAvatars(
                                  husband: row.husband,
                                  wife: row.wife,
                                  size: 52,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '$wifeName و $husbandName',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: context.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'شماره زوج: $coupleCode',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: context.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'عروس: $wifeName · داماد: $husbandName',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: context.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 3,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusBg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: statusFg,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        row.statusLabel.isEmpty
                                            ? '—'
                                            : row.statusLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: statusFg,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '$date  ·  $time',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: context.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 3,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  center.isEmpty ? '—' : center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: context.onSurface,
                                  ),
                                ),
                                if (region.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'موسسه: $region',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: context.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 4),
                                Text(
                                  'پرونده‌ها: ${NumberHelper.toPersian(row.wifeCaseNumber ?? '—')} / ${NumberHelper.toPersian(row.husbandCaseNumber ?? '—')}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: context.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (onMarriageTap != null)
                            Tooltip(
                              message: 'داشبورد خانواده',
                              child: InkWell(
                                onTap: () => onMarriageTap!(row.id),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: context.primary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    IconsaxPlusLinear.eye,
                                    size: 18,
                                    color: context.onPrimary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    );
  }
}

class _MarriagePaginationBar extends StatelessWidget {
  const _MarriagePaginationBar({
    required this.total,
    required this.shown,
    required this.page,
    required this.pageSize,
    this.onPrevious,
    this.onNext,
  });

  final int total;
  final int shown;
  final int page;
  final int pageSize;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final start = total == 0 ? 0 : (page - 1) * pageSize + 1;
    final end = total == 0 ? 0 : (start + shown - 1).clamp(1, total);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.outlineVariant),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              'نمایش ${NumberHelper.toPersian(start)} تا ${NumberHelper.toPersian(end)} از ${NumberHelper.toPersian(total)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.onSurfaceVariant,
              ),
            ),
          ),
          Row(
            children: [
              _PageBtn(
                icon: IconsaxPlusLinear.arrow_right_2,
                onTap: onPrevious,
              ),
              const SizedBox(width: 8),
              _PageBtn(
                icon: IconsaxPlusLinear.arrow_left_2,
                onTap: onNext,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PageBtn extends StatelessWidget {
  const _PageBtn({required this.icon, this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: context.cardBackground,
          border: Border.all(color: context.divider),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: context.onSurface),
      ),
    );
  }
}

// ============================================================
// 🎨 رنگ/برچسب وضعیت
// ============================================================

Color _statusColor(BuildContext context, String status) => switch (status) {
  'active' => context.success,
  'divorced' => context.error,
  'annulled' => context.waiting,
  _ => context.onSurfaceVariant,
};

Color _statusBg(BuildContext context, String status) => switch (status) {
  'active' => context.successContainer,
  'divorced' => context.errorContainer,
  'annulled' => context.waitingContainer,
  _ => context.outlineVariant,
};

// ============================================================
// 🖼 دو آواتار (آقا و خانم)
// ============================================================

class _PersonAvatar extends StatelessWidget {
  const _PersonAvatar({required this.person, required this.size});
  final MarriagePerson? person;
  final double size;

  @override
  Widget build(BuildContext context) {
    final photo = person?.photo;
    final isMale = person?.isMale ?? true;
    final bg = isMale
        ? context.primary.withValues(alpha: 0.14)
        : context.error.withValues(alpha: 0.12);
    final fg = isMale ? context.primary : context.error;
    final name = (person?.fullName ?? '').trim();
    final initial = name.isEmpty ? (isMale ? 'آ' : 'خ') : name.characters.first;
    final genderAsset = isMale
        ? 'assets/images/gender_image/boys.png'
        : 'assets/images/gender_image/girls.png';

    Widget initials() => ColoredBox(
          color: bg,
          child: Center(
            child: Text(
              initial,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: size * 0.38,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ),
        );

    Widget genderImage() => SmartImage.asset(
          genderAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => initials(),
        );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: Border.all(color: context.outlineVariant, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: (photo != null && photo.isNotEmpty)
          ? CachedNetImage(
              photo,
              fit: BoxFit.cover,
              width: size,
              height: size,
              cacheWidth: CachedNetImage.decodePx(context, size),
              cacheHeight: CachedNetImage.decodePx(context, size),
              errorBuilder: (_, _, _) => genderImage(),
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return genderImage();
              },
            )
          : genderImage(),
    );
  }
}

/// دو تصویر جدا: اول خانم، بعد آقا — قبل از نام‌ها.
class _CoupleAvatars extends StatelessWidget {
  const _CoupleAvatars({
    required this.husband,
    required this.wife,
    required this.size,
  });
  final MarriagePerson? husband;
  final MarriagePerson? wife;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PersonAvatar(person: wife, size: size),
        SizedBox(width: size * 0.16),
        _PersonAvatar(person: husband, size: size),
      ],
    );
  }
}

String _personName(MarriagePerson? person) {
  return ('${person?.firstName ?? ''} ${person?.lastName ?? ''}').trim();
}

// ============================================================
// 🛠 نوار ابزار دسکتاپ — عین مدیریت متقاضی
// ============================================================

class _Toolbar extends StatefulWidget {
  const _Toolbar({
    required this.searchController,
    required this.onSearchChanged,
    required this.statusFilter,
    required this.onStatusChanged,
    required this.sort,
    required this.onSortChanged,
    required this.onReset,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final String statusFilter;
  final ValueChanged<String> onStatusChanged;
  final MarriageSort sort;
  final ValueChanged<MarriageSort> onSortChanged;
  final VoidCallback onReset;

  @override
  State<_Toolbar> createState() => _ToolbarState();
}

class _ToolbarState extends State<_Toolbar> {
  bool _expanded = false;

  bool get _hasActiveFilter =>
      widget.statusFilter.isNotEmpty || widget.sort != MarriageSort.newest;

  @override
  Widget build(BuildContext context) {
    final isActive = _expanded || _hasActiveFilter;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardBackground.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.outlineVariant),
      ),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _toggleBtn(context, isActive),
            const SizedBox(width: 10),
            Expanded(
              child: _SearchField(
                controller: widget.searchController,
                onChanged: widget.onSearchChanged,
              ),
            ),
            const SizedBox(width: 10),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: _hasActiveFilter ? 1.0 : 0.45,
              child: GestureDetector(
                onTap: _hasActiveFilter ? widget.onReset : null,
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _hasActiveFilter
                        ? context.error.withValues(alpha: 0.08)
                        : context.cardBackground,
                    border: Border.all(
                      color: _hasActiveFilter
                          ? context.error
                          : context.outlineVariant,
                      width: _hasActiveFilter ? 1.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        IconsaxPlusLinear.refresh,
                        size: 17,
                        color: _hasActiveFilter
                            ? context.error
                            : context.onSurfaceVariant,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'بازنشانی',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _hasActiveFilter
                              ? context.error
                              : context.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: AlignmentDirectional.centerStart,
          child: _expanded
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.cardBackground,
                      border: Border.all(
                        color: context.outlineVariant,
                        width: 1,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SingleDropdown<String>(
                            label: 'وضعیت',
                            value: widget.statusFilter,
                            items: const {
                              '': 'همه',
                              'active': 'پایدار',
                              'divorced': 'جدایی',
                              'annulled': 'فسخ',
                            },
                            onChanged: widget.onStatusChanged,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _SingleDropdown<MarriageSort>(
                            label: 'مرتب‌سازی',
                            value: widget.sort,
                            items: {
                              for (final s in MarriageSort.values) s: s.label,
                            },
                            onChanged: widget.onSortChanged,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
      ),
    );
  }

  Widget _toggleBtn(BuildContext context, bool isActive) {
    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isActive ? context.primaryContainer : context.cardBackground,
          border: Border.all(
            color: isActive ? context.primary : context.outlineVariant,
            width: isActive ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _expanded
                  ? IconsaxPlusLinear.close_circle
                  : IconsaxPlusLinear.filter_search,
              size: 18,
              color: isActive ? context.primary : context.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(
              _expanded ? 'بستن فیلتر' : 'فیلترها',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isActive ? context.primary : context.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------
// 🔎 فیلد جستجو (دسکتاپ) — همان استایل لیست متقاضی‌ها
// ------------------------------------------------

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.right,
      style: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 14,
        color: context.onSurface,
      ),
      decoration: InputDecoration(
        hintText: 'جستجو بر نام زوج یا شناسهٔ زوج...',
        hintStyle: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: context.onSurfaceVariant,
        ),
        prefixIcon: Icon(
          IconsaxPlusLinear.search_normal_1,
          size: 20,
          color: context.onSurfaceVariant,
        ),
        filled: true,
        fillColor: context.cardBackground.withValues(alpha: 0.95),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.primary, width: 1.5),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

/// دراپ‌داون تک‌انتخابی هم‌طرح _FilterDropdown لیست متقاضی‌ها
class _SingleDropdown<T> extends StatelessWidget {
  const _SingleDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final isActive = items.length > 1 && value != null;
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: isActive ? context.primaryContainer : context.cardBackground,
        border: Border.all(
          color: isActive ? context.primary : context.divider,
          width: isActive ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: null,
          isDense: true,
          isExpanded: true,
          dropdownColor: Colors.white,
          items: [
            for (final entry in items.entries)
              DropdownMenuItem<T>(
                value: entry.key,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      entry.key == value
                          ? IconsaxPlusLinear.tick_square
                          : IconsaxPlusLinear.square,
                      size: 16,
                      color: entry.key == value
                          ? context.primary
                          : context.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      entry.value,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        color: context.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          onChanged: (key) {
            if (key != null) onChanged(key);
          },
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.onSurface,
          ),
          icon: Icon(
            IconsaxPlusLinear.arrow_down_1,
            size: 15,
            color: context.onSurfaceVariant,
          ),
          hint: Text(
            items[value] ?? label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
              color: isActive ? context.primary : context.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// 📱 نسخهٔ موبایل — هم‌طرح _MobileCaseFilesView لیست متقاضی‌ها
// ============================================================

class _MobileMarriageListView extends StatelessWidget {
  const _MobileMarriageListView({
    required this.scrollController,
    required this.rows,
    required this.searchController,
    required this.onSearchChanged,
    required this.onOpenFilters,
    this.onMarriageTap,
    required this.isLoading,
    this.isLoadingMore = false,
    this.hasMore = false,
    required this.hasRows,
    this.error,
    this.onRetry,
    required this.statusFilter,
  });

  final ScrollController scrollController;
  final List<MarriageRow> rows;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onOpenFilters;
  final ValueChanged<int>? onMarriageTap;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final bool hasRows;
  final String? error;
  final VoidCallback? onRetry;
  final String statusFilter;

  @override
  Widget build(BuildContext context) {
    final bool loading = isLoading && !hasRows;
    final bool failed = error != null && !hasRows;
    final bool showFooter = (isLoadingMore || hasMore) && rows.isNotEmpty;
    final int tail = loading || failed || rows.isEmpty ? 1 : rows.length;

    return SafeArea(
      child: ListView.builder(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        addAutomaticKeepAlives: false,
        itemCount: 2 + tail + (showFooter ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Row(
              children: [
                Expanded(
                  child: _MobileSearchRow(
                    controller: searchController,
                    onChanged: onSearchChanged,
                  ),
                ),
                const SizedBox(width: 10),
                _MobileFilterButton(
                  active: statusFilter.isNotEmpty,
                  onTap: onOpenFilters,
                ),
              ],
            );
          }
          if (index == 1) return const SizedBox(height: 16);
          final bodyIndex = index - 2;
          if (loading) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 80),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (failed) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    IconsaxPlusLinear.danger,
                    size: 48,
                    color: context.error.withValues(alpha: 0.4),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(IconsaxPlusLinear.refresh, size: 18),
                    label: const Text('تلاش مجدد'),
                  ),
                ],
              ),
            );
          }
          if (rows.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 60),
              child: Center(
                child: Text(
                  'هیچ ازدواج موفقی یافت نشد',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ),
            );
          }
          if (bodyIndex < rows.length) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: _MobileMarriageCard(
                row: rows[bodyIndex],
                onMarriageTap: onMarriageTap,
              ),
            );
          }
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }
}

/// ردیف جستجو (موبایل) — همان ۵۲ پیکسلی لیست متقاضی‌ها
class _MobileSearchRow extends StatelessWidget {
  const _MobileSearchRow({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 14,
          color: context.onSurface,
        ),
        decoration: InputDecoration(
          hintText: 'جستجو بر نام زوج یا شناسهٔ زوج...',
          hintStyle: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.onSurfaceVariant,
          ),
          prefixIcon: Icon(
            IconsaxPlusLinear.search_normal_1,
            size: 20,
            color: context.onSurfaceVariant,
          ),
          filled: true,
          fillColor: context.cardBackground,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: context.divider),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: context.primary, width: 1.5),
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}

/// دکمهٔ «فیلترها» (موبایل)
class _MobileFilterButton extends StatelessWidget {
  const _MobileFilterButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: active ? context.primaryContainer : context.cardBackground,
          border: Border.all(
            color: active ? context.primary : context.divider,
            width: active ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'فیلترها',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: active ? context.primary : context.onSurface,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              IconsaxPlusLinear.filter,
              size: 19,
              color: active ? context.primary : context.onSurface,
            ),
          ],
        ),
      ),
    );
  }
}

/// گزینه ردیفی داخل شیت فیلتر
class _SheetOption extends StatelessWidget {
  const _SheetOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Row(
          children: [
            Icon(
              selected
                  ? IconsaxPlusLinear.tick_square
                  : IconsaxPlusLinear.square,
              size: 18,
              color: selected ? context.primary : context.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? context.primary : context.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// کارت زوج (موبایل) — هم‌طرح _MobileCaseCard مدیریت متقاضیان:
/// نوار وضعیت + هدر + شبکهٔ اطلاعات مفید (کد زوج، پرونده‌ها، مرکز) + اکشن.
class _MobileMarriageCard extends StatelessWidget {
  const _MobileMarriageCard({required this.row, this.onMarriageTap});

  final MarriageRow row;
  final ValueChanged<int>? onMarriageTap;

  @override
  Widget build(BuildContext context) {
    final date = row.marriedAt != null
        ? DateHelper.toPersianDateShort(row.marriedAt!)
        : '—';
    final time = row.marriedAt != null
        ? DateHelper.toPersianTime(row.marriedAt!)
        : '—';
    final fg = _statusColor(context, row.status);
    final bg = _statusBg(context, row.status);
    final wifeName = _personName(row.wife);
    final husbandName = _personName(row.husband);
    final coupleCode = row.coupleNumber.trim().isEmpty
        ? '—'
        : NumberHelper.toPersian(row.coupleNumber);

    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: context.outlineVariant.withValues(alpha: 0.85),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 4,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [fg, fg.withValues(alpha: 0.35)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CoupleAvatars(
                      husband: row.husband,
                      wife: row.wife,
                      size: 48,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            onTap: onMarriageTap == null
                                ? null
                                : () => onMarriageTap!(row.id),
                            borderRadius: BorderRadius.circular(6),
                            child: Text(
                              '$wifeName و $husbandName',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: context.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'شماره زوج: $coupleCode',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$date · $time',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        row.statusLabel.isEmpty ? '—' : row.statusLabel,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.primary.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: context.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _MarriageFact(
                              label: 'عروس',
                              value: wifeName,
                              sub: (row.wife?.code ?? '').trim().isEmpty
                                  ? null
                                  : 'کد ${NumberHelper.toPersian(row.wife!.code)}',
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 52,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            color: context.divider,
                          ),
                          Expanded(
                            child: _MarriageFact(
                              label: 'داماد',
                              value: husbandName,
                              sub: (row.husband?.code ?? '').trim().isEmpty
                                  ? null
                                  : 'کد ${NumberHelper.toPersian(row.husband!.code)}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Divider(height: 1, color: context.divider),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _MarriageFact(
                              label: 'پرونده خانم',
                              value: (row.wifeCaseNumber ?? '').trim().isEmpty
                                  ? '—'
                                  : NumberHelper.toPersian(
                                      row.wifeCaseNumber!,
                                    ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 44,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            color: context.divider,
                          ),
                          Expanded(
                            child: _MarriageFact(
                              label: 'پرونده آقا',
                              value:
                                  (row.husbandCaseNumber ?? '').trim().isEmpty
                                      ? '—'
                                      : NumberHelper.toPersian(
                                          row.husbandCaseNumber!,
                                        ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MarriageFact(
                        label: 'مرکز',
                        value: (row.centerName ?? '').trim().isEmpty
                            ? '—'
                            : row.centerName!.trim(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MarriageFact(
                        label: 'موسسه',
                        value: (row.regionName ?? '').trim().isEmpty
                            ? '—'
                            : row.regionName!.trim(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: onMarriageTap != null
                      ? () => onMarriageTap!(row.id)
                      : null,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: context.primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'مشاهده پروندهٔ زوج',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: context.onPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          IconsaxPlusLinear.arrow_left,
                          size: 17,
                          color: context.onPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MarriageFact extends StatelessWidget {
  const _MarriageFact({
    required this.label,
    required this.value,
    this.sub,
  });

  final String label;
  final String value;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value.isEmpty ? '—' : value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: context.onSurface,
          ),
        ),
        if (sub != null && sub!.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            sub!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: context.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

