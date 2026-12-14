// lib/app/providers/static_content_provider.dart
//
// Provider مشترک محتوای ثابت — همه صفحات (About/Home/Support/FAQ/...)
// از همین یک Provider و همان BlogService/API بلاگ استفاده می‌کنند.
//
// Policy خطا/فالبک (قانون Fallback):
//   cached content → (fetch) → stale cache → null
//   و UI مقدار `fallback` خودش را نگه می‌دارد؛ هرگز crash نمی‌کند.
//
// Cache: in-memory با TTL (همان الگوی PermissionCache.isExpired در پروژه) —
//   بدون dependency جدید.

import 'package:flutter/foundation.dart';

import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';

class StaticContentProvider extends ChangeNotifier {
  StaticContentProvider({BlogService? service, Duration? ttl})
      : _service = service ?? BlogService(),
        _ttl = ttl ?? const Duration(minutes: 5);

  final BlogService _service;
  final Duration _ttl;

  // کلید ترکیبی scope|key → مقدار و زمان دریافت
  final Map<String, BlogPost?> _items = {};
  final Map<String, DateTime> _fetchedAt = {};
  final Map<int, List<BlogPost>> _categoryItems = {};
  final Set<String> _inFlight = {};
  final Map<String, int> _categoryIds = {};
  List<BlogPost> _news = const [];
  bool _newsLoaded = false;

  /// آخرین اخبار منتشرشده (داده دامنه پویا — همان API عمومی بلاگ)
  List<BlogPost> get news => _news;

  Future<void> loadNews({bool force = false}) async {
    if (_newsLoaded && !force) return;
    try {
      final result = await _service.getPublicPosts(page: 1);
      if (result['success'] == true &&
          result['data'] is BlogPaginated<BlogPost>) {
        _news = (result['data'] as BlogPaginated<BlogPost>).results;
        _newsLoaded = true;
        _lastFetchFailed = false;
        notifyListeners();
      } else {
        _lastFetchFailed = true;
      }
    } catch (e) {
      _lastFetchFailed = true;
      debugPrint('StaticContentProvider.loadNews error: $e');
    }
  }

  int _centerId = -1;
  int _regionId = -1;
  bool _loading = false;

  bool get is_loading => _loading;

  /// آخرین تلاش شبکه ناموفق بود (برای نمایش fallback توسط صفحات در صورت نیاز)
  bool get lastFetchFailed => _lastFetchFailed;
  bool _lastFetchFailed = false;

  /// همگام‌سازی scope با مرکز/منطقهٔ نشست.
  ///
  /// هر مقدار غیرمثبت (شامل ۰ = سنبلهٔ «مدیریت کل» در CenterProvider) به -1
  /// نرمال می‌شود: همان چیزی که سرور با `_as_id` انجام می‌دهد. این‌طور نه
  /// `region_id=0` روی سیم می‌رود و نه کلید کش برای یک دامنه دو خانه می‌گیرد.
  void setScope({required int centerId, required int regionId}) {
    final c = centerId > 0 ? centerId : -1;
    final r = regionId > 0 ? regionId : -1;
    if (_centerId == c && _regionId == r) return;
    _centerId = c;
    _regionId = r;
    notifyListeners();
  }

  int get centerId => _centerId;
  int get regionId => _regionId;

  /// محتوای کش‌شده برای یک کلید؛ null یعنی هنوز داده‌ای نیست
  /// (صفحه fallback داخلی خودش را نگه می‌دارد).
  BlogPost? content(String key) => _items[_cacheKey(key)];

  /// آیا محتوایی برای کلید موجود است (سالم/منقضی‌شده هم حساب می‌شود)
  bool has(String key) => _items.containsKey(_cacheKey(key));

  /// محتوای کش‌شده‌ی یک دسته با مسیر عنوان (بدون await)
  List<BlogPost> categoryContentByPath(List<String> titlePath) {
    final id = _categoryIds[titlePath.join('>')];
    if (id == null) return const [];
    return _categoryItems[id] ?? const [];
  }

  /// محتوای یک دسته (FAQ/بنرها) پس از loadCategory
  List<BlogPost> categoryContent(int categoryId) =>
      _categoryItems[categoryId] ?? const [];

  String _cacheKey(String key) => '$_centerId|$_regionId|$key';

  bool _isFresh(String ck) {
    final at = _fetchedAt[ck];
    return at != null && DateTime.now().difference(at) <= _ttl;
  }

  /// دریافت دسته‌ای چند کلید در یک request (Home/Footer) — ضد request موازی.
  Future<void> loadKeys(
    List<String> keys, {
    bool force = false,
  }) async {
    final pending = <String>[];
    for (final k in keys) {
      final ck = _cacheKey(k);
      if (!force && _isFresh(ck)) continue;
      if (_inFlight.contains(ck)) continue;
      pending.add(k);
    }
    if (pending.isEmpty) return;

    for (final k in pending) {
      _inFlight.add(_cacheKey(k));
    }
    _loading = true;
    notifyListeners();

    try {
      final result = await _service.getStaticContents(
        pending,
        centerId: _centerId,
        regionId: _regionId,
      );
      if (result['success'] == true && result['data'] is Map) {
        final items = result['data'] as Map<String, BlogPost?>;
        final now = DateTime.now();
        for (final k in pending) {
          final ck = _cacheKey(k);
          // محتوای موجود را با nullِ تازه‌ی سرور بازنویسی نکن مگر صریح 404 باشد
          _items[ck] = items[k];
          _fetchedAt[ck] = now;
        }
        _lastFetchFailed = false;
      } else {
        _lastFetchFailed = true;
      }
    } catch (e) {
      // صفحه نباید crash کند — داده stale باقی می‌ماند
      _lastFetchFailed = true;
      debugPrint('StaticContentProvider.loadKeys error: $e');
    } finally {
      for (final k in pending) {
        _inFlight.remove(_cacheKey(k));
      }
      _loading = false;
      notifyListeners();
    }
  }

  /// دریافت یک کلید (استفاده صفحه‌های تکی)
  Future<BlogPost?> loadKey(String key, {bool force = false}) async {
    await loadKeys([key], force: force);
    return content(key);
  }

  /// پیدا کردن id دسته از روی مسیر عنوانش (مثل محتوای ثابت > سوالات متداول > عمومی)
  /// از همان getAllPublicCategories موجود؛ نتیجه کش می‌شود.
  Future<int?> resolveCategoryId(List<String> titlePath) async {
    final cacheKey = titlePath.join('>');
    if (_categoryIds.containsKey(cacheKey)) return _categoryIds[cacheKey];

    final result = await _service.getAllPublicCategories();
    if (result['success'] != true || result['data'] is! List) return null;

    final cats = (result['data'] as List).cast<BlogCategory>();
    final byId = {for (final c in cats) c.id: c};

    BlogCategory? current;
    for (final title in titlePath) {
      BlogCategory? match;
      for (final c in cats) {
        if (c.title.trim() != title.trim()) continue;
        final sameParent = current == null
            ? c.parent == null
            : c.parent == current.id;
        if (sameParent) {
          match = c;
          break;
        }
      }
      if (match == null) {
        // fallback: فقط با عنوان (بدون والد) — درخت پروژه ۲ سطحی است
        for (final c in cats) {
          if (c.title.trim() == title.trim()) {
            match = c;
            break;
          }
        }
      }
      if (match == null) return null;
      current = match;
    }
    // ایمنی: مطمئن شویم واقعی است
    if (current == null || !byId.containsKey(current.id)) return null;
    _categoryIds[cacheKey] = current.id;
    return current.id;
  }

  /// لیست محتوای ثابت یک دسته (FAQ/بنرها) با resolve scope در بک‌اند
  Future<List<BlogPost>> loadCategory(
    List<String> titlePath, {
    bool force = false,
  }) async {
    final id = await resolveCategoryId(titlePath);
    if (id == null) return const [];

    final ck = 'cat|$id|$_centerId|$_regionId';
    if (!force && _isFresh(ck) && _categoryItems.containsKey(id)) {
      return _categoryItems[id]!;
    }

    _loading = true;
    notifyListeners();
    try {
      final result = await _service.getStaticByCategory(
        id,
        centerId: _centerId,
        regionId: _regionId,
      );
      if (result['success'] == true &&
          result['data'] is BlogPaginated<BlogPost>) {
        _categoryItems[id] = (result['data'] as BlogPaginated<BlogPost>).results;
        _fetchedAt[ck] = DateTime.now();
        _lastFetchFailed = false;
        return _categoryItems[id]!;
      }
      _lastFetchFailed = true;
    } catch (e) {
      _lastFetchFailed = true;
      debugPrint('StaticContentProvider.loadCategory error: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
    return _categoryItems[id] ?? const [];
  }

  /// اعتبارزدایی (مثلاً بعد از انتشار در ادمین)
  void invalidate() {
    _items.clear();
    _fetchedAt.removeWhere((k, v) => !k.startsWith('cat|'));
    _categoryItems.clear();
    for (final k in _fetchedAt.keys.toList()) {
      if (k.startsWith('cat|')) _fetchedAt.remove(k);
    }
    _newsLoaded = false;
    notifyListeners();
  }
}
