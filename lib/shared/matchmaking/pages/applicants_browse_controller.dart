// lib/app/pages/customer/applicants_browse_controller.dart
//
// وضعیت مشترک مرورگر متقاضیان بین طرح دسکتاپ و موبایل:
//  - بارگذاری اسکیما (رجیستری فیلترهای جنسیت‌آگاه)
//  - بارگذاری صفحه‌بندی‌شدهٔ لیست جنس مخالف با فیلترها
//  - موبایل: لود تدریجی (هر ۲۰ مورد) با append
// هیچ دادهٔ هویتی از بک‌اند نمی‌آید — بک‌اند حذف کرده است.

import 'package:flutter/foundation.dart';

import 'package:smart_admin_app/shared/matchmaking/services/applicant_browse_service.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/applicants_browse_models.dart';

class ApplicantsBrowseController extends ChangeNotifier {
  ApplicantsBrowseController();

  final ApplicantBrowseService _service = ApplicantBrowseService();

  ApplicantsSchema? schema;
  final ApplicantsFilterValues values = ApplicantsFilterValues();

  /// جستجوی متنی امن (کد/شهر/استان/رشتهٔ تحصیلی/شغل/علایق) — بدون نام.
  String keyword = '';

  List<ApplicantRow> items = const [];
  bool loading = true;
  bool loadingMore = false;
  String? error;

  int page = 1;
  int pageSize = 20;
  int totalPages = 1;
  bool hasNext = false;
  bool hasPrevious = false;
  int count = 0;

  /// سطح اشتراک اعمال‌شده روی ستون‌های لیست: full | essential | summary
  String level = 'full';

  int get activeFilterCount => values.activeCount;

  Future<void> start() async {
    loading = true;
    error = null;
    notifyListeners();

    final s = await _service.schema();
    if (s['success'] == true) {
      schema = ApplicantsSchema.fromJson(
        Map<String, dynamic>.from(s['data'] as Map),
      );
      level = schema!.level;
    } else {
      error = '${s['error'] ?? 'خطا در دریافت فیلترها'}';
      loading = false;
      notifyListeners();
      return;
    }
    await reload();
  }

  Future<void> reload({bool append = false}) async {
    if (append) {
      if (loading || loadingMore || !hasNext) return;
      loadingMore = true;
      notifyListeners();
    } else {
      loading = true;
      error = null;
      notifyListeners();
    }

    final query = values.toQuery();
    final kw = keyword.trim();
    if (kw.isNotEmpty) query['q'] = kw;

    final r = await _service.list(query: query, page: page, pageSize: pageSize);
    if (r['success'] == true) {
      final d = Map<String, dynamic>.from(r['data'] as Map);
      final next = (d['items'] as List? ?? const [])
          .map((e) => ApplicantRow.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      items = append ? [...items, ...next] : next;
      count = int.tryParse('${d['count'] ?? 0}') ?? 0;
      totalPages = int.tryParse('${d['total_pages'] ?? 1}') ?? 1;
      hasNext = d['has_next'] == true;
      hasPrevious = d['has_previous'] == true;
      level = '${d['level'] ?? level}';
      error = null;
    } else {
      error = '${r['error'] ?? 'خطا در دریافت لیست متقاضیان'}';
      if (!append) {
        items = const [];
        count = 0;
        totalPages = 1;
        hasNext = false;
        hasPrevious = false;
      } else if (page > 1) {
        page -= 1;
      }
    }
    loading = false;
    loadingMore = false;
    notifyListeners();
  }

  void applyFilters() {
    page = 1;
    reload();
  }

  /// شمارندهٔ زندهٔ شیت فیلتر موبایل — همان درخواست لیست با page_size=1
  /// تا «مشاهده N متقاضی» مثل پنل پرونده‌ها از سرور حساب شود.
  Future<int?> countWith(ApplicantsFilterValues v, {String? search}) async {
    final query = v.toQuery();
    final kw = (search ?? keyword).trim();
    if (kw.isNotEmpty) query['q'] = kw;
    final r = await _service.list(query: query, page: 1, pageSize: 1);
    if (r['success'] == true) {
      final d = Map<String, dynamic>.from(r['data'] as Map);
      return int.tryParse('${d['count'] ?? 0}');
    }
    return null;
  }

  /// جستجوی متنی (دبیس از سمت ویو) — همان مسیر امن `q` در بک‌اند.
  void setSearch(String value) {
    keyword = value.trim();
    page = 1;
    reload();
  }

  void clearAll() {
    values.clear();
    keyword = '';
    page = 1;
    reload();
  }

  void goToPage(int p) {
    if (p < 1 || (p == page && !loading)) return;
    page = p;
    reload();
  }

  Future<void> loadMore() async {
    if (loading || loadingMore || !hasNext) return;
    page += 1;
    await reload(append: true);
  }
}
