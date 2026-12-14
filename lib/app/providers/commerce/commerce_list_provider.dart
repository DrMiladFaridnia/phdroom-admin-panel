// lib/app/providers/commerce/commerce_list_provider.dart
// پروایدر مشترک لیست‌های ادمین Commerce â€” صفحه‌بندی، جستجوی debounce،
// بارگذاری مجدد محدود پس از Action (Â§40/#41/#42) و خطای کددار (Â§45/#46).

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class PagedResult<T> {
  final List<T> rows;
  final int count;
  final int totalPages;
  final int page;

  const PagedResult({
    this.rows = const [],
    this.count = 0,
    this.totalPages = 1,
    this.page = 1,
  });
}

enum ListState { idle, loading, ready, error }

class CommerceListProvider<T> extends ChangeNotifier {
  final Future<PagedResult<T>> Function(int page, String? search) fetcher;

  /// جستجو سمت کلاینت روی همان صفحه (وقتی API فیلتر ندارد) یا سمت سرور.
  final bool serverSearch;

  CommerceListProvider({
    required this.fetcher,
    this.serverSearch = false,
  });

  ListState _state = ListState.idle;
  PagedResult<T> _result = const PagedResult();
  String _error = '';
  String _errorCode = '';
  Timer? _debounce;
  String _searchText = '';
  bool _disposed = false;

  ListState get state => _state;
  PagedResult<T> get result => _result;
  List<T> get rows => _result.rows;
  bool get busy => _state == ListState.loading;
  bool get hasError => _state == ListState.error;
  String get error => _error;
  String get errorCode => _errorCode;
  int get totalPages => _result.totalPages;
  int get page => _result.page;
  int get count => _result.count;
  String get searchText => _searchText;

  /// debounce 350ms (Â§41)
  void search(String value) {
    _searchText = value;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      load();
    });
  }

  Future<void> load({int? toPage}) async {
    _state = ListState.loading;
    _error = '';
    _errorCode = '';
    _notify();
    try {
      final target = toPage ?? (serverSearch ? 1 : _result.page);
      final res = await fetcher(target, serverSearch ? _searchText : null);
      _result = res;
      _state = ListState.ready;
    } on CommerceApiException catch (e) {
      _error = e.message;
      _errorCode = e.code;
      _state = ListState.error;
    } catch (e) {
      _error = 'خطای غیرمنتظره در دریافت داده';
      _errorCode = 'UNKNOWN';
      _state = ListState.error;
    }
    _notify();
  }

  /// فقط همین list را refresh کن؛ reload سراسری ممنوع (Â§42)
  Future<void> refresh() => load();

  void setPage(int p) {
    if (p < 1 || p > totalPages) return;
    load(toPage: p);
  }

  /// فیلتر سمت کلاینت روی ردیف‌های بارگذاری‌شده (برای لیست‌های غیرصفحه‌ای).
  void overrideRows(List<T> rows) {
    _result = PagedResult(
      rows: rows, count: rows.length, totalPages: 1, page: 1,
    );
    _state = ListState.ready;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}

// اجرای Action با محافظ double-submit (Â§43/#60) و گزارش کد خطا (Â§45).
class ActionGuard extends ChangeNotifier {
  bool _busy = false;
  String _lastErrorCode = '';
  String _lastError = '';

  bool get busy => _busy;
  String get lastErrorCode => _lastErrorCode;
  String get lastError => _lastError;

  /// true اگر موفق. خطا در lastErrorCode می‌ماند (کد ماشین‌خوان).
  Future<bool> run(Future<void> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _lastErrorCode = '';
    _lastError = '';
    notifyListeners();
    try {
      await action();
      _busy = false;
      notifyListeners();
      return true;
    } on CommerceApiException catch (e) {
      _busy = false;
      _lastErrorCode = e.code;
      _lastError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _busy = false;
      _lastErrorCode = 'UNKNOWN';
      _lastError = 'خطای غیرمنتظره';
      notifyListeners();
      return false;
    }
  }
}
