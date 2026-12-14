// lib/app/providers/cart_provider.dart
//
// CartProvider — سبد خرید عمومی (دوره + آزمون شخصیت).
//
// اصل معماری: سبد یک State موقت Frontend است؛ هیچ جدول سبد در Backend
// وجود ندارد و قیمت نمایشی اینجا هرگز معتبر نیست — مبلغ نهایی از
// Order Preview سرور (CheckoutProvider) خوانده می‌شود.
//
// مسئولیت: add / remove / contains / clear / restore + persistence سبک +
// بیرون‌زدن آیتمی که کاربر قبلاً خریده (تا دوباره پرداخت نشود).

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_cart_item.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_order_service.dart';

class CartProvider extends ChangeNotifier {
  static const String storageKey = 'commerce_cart_v1';

  /// نمونهٔ زنده‌ی Provider در درخت — برای discard هنگام logout.
  static CartProvider? _live;

  CartProvider({CustomerOrderService? purchases})
      : _purchases = purchases ?? CustomerOrderService() {
    _live = this;
  }

  /// برای پاک‌سازی سبد از آیتم‌هایی که کاربر همین حالا خریده.
  final CustomerOrderService _purchases;

  /// سبد کلیدِ کاربر ندارد؛ با خروج باید از حافظه و SharedPreferences پاک شود
  /// تا حساب بعدی همان قلم‌ها را نبیند (مثل MatchmakingFormStore.discardUnscoped).
  static Future<void> discardUnscoped() async {
    final live = _live;
    if (live != null && live._items.isNotEmpty) {
      live._items = [];
      live.notifyListeners();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }

  List<CommerceCartItem> _items = [];
  Future<void>? _restoreTask;

  List<CommerceCartItem> get items => List.unmodifiable(_items);
  int get itemCount =>
      _items.fold(0, (sum, item) => sum + (item.quantity < 1 ? 1 : item.quantity));
  bool get isEmpty => _items.isEmpty;

  /// تخمین نمایشی — authoritative نیست (قیمت واقعی از Preview سرور).
  int get estimatedSubtotal =>
      _items.fold(0, (sum, i) => sum + i.displayPrice * i.quantity);

  static CartProvider of(BuildContext context, {bool listen = false}) =>
      Provider.of<CartProvider>(context, listen: listen);

  // ============================================================
  // 🔄 Persistence (SharedPreferences — بدون dependency جدید)
  // ============================================================

  /// یک‌بار در راه‌اندازی اپ صدا زده می‌شود؛ سبد با Restart پاک نمی‌شود.
  /// فراخوان‌های هم‌زمان همان Future را می‌گیرند تا چک‌اوت قبل از hydrate
  /// سبد را خالی نبیند (باگ ۴۰).
  Future<void> restore() {
    return _restoreTask ??= _readStorage();
  }

  Future<void> _readStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List<dynamic>;
        final saved = list
            .whereType<Map<String, dynamic>>()
            .map(CommerceCartItem.fromJson)
            .where((i) => i.referenceId > 0 && i.itemType.isNotEmpty)
            .toList();
        // باگ ۵/۲۷ — افزودنِ همزمان با restore نباید با سبدِ دیسک پاک شود.
        if (_items.isEmpty) {
          _items = saved;
        } else {
          final keys = _items.map((i) => i.key).toSet();
          _items = [
            ..._items,
            for (final item in saved)
              if (keys.add(item.key)) item,
          ];
        }
        notifyListeners();
      }
    } catch (_) {
      // سبد خالی بهتر از crash است
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        storageKey,
        jsonEncode(_items.map((i) => i.toJson()).toList()),
      );
    } catch (_) {}
  }

  // ============================================================
  // 🛒 عملیات
  // ============================================================

  CommerceCartItem? find(String itemType, int referenceId) {
    for (final i in _items) {
      if (i.itemType == itemType && i.referenceId == referenceId) return i;
    }
    return null;
  }

  bool contains(String itemType, int referenceId) =>
      find(itemType, referenceId) != null;

  bool isCourseInCart(int courseId) =>
      contains(CommerceCartItem.typeCourse, courseId);

  CommerceCartItem? findCourse(int courseId) =>
      find(CommerceCartItem.typeCourse, courseId);

  CommerceCartItem? findTest(int examId) =>
      find(CommerceCartItem.typeTest, examId);

  bool isTestInCart(int examId) => contains(CommerceCartItem.typeTest, examId);

  /// افزودن — در صورت تکراری بودن False برمی‌گردد ( آیتم duplicate ساخته نمی‌شود).
  bool add(CommerceCartItem item) {
    if (contains(item.itemType, item.referenceId)) return false;
    _items = [..._items, item];
    notifyListeners();
    _persist();
    return true;
  }

  /// افزودن دوره به سبد (سبد نمایشی کاستومر).
  bool addCourse({
    required int courseId,
    required String title,
    String? thumbnail,
    int displayPrice = 0,
  }) {
    return add(
      CommerceCartItem(
        itemType: CommerceCartItem.typeCourse,
        referenceId: courseId,
        title: title,
        thumbnail: thumbnail,
        displayPrice: displayPrice,
      ),
    );
  }

  /// افزودن آزمون به سبد (سبد نمایشی کاستومر).
  bool addTest({
    required int examId,
    required String title,
    String? thumbnail,
    int displayPrice = 0,
  }) {
    return add(
      CommerceCartItem(
        itemType: CommerceCartItem.typeTest,
        referenceId: examId,
        title: title,
        thumbnail: thumbnail,
        displayPrice: displayPrice,
      ),
    );
  }

  void remove(String itemType, int referenceId) {
    final before = _items.length;
    _items = _items
        .where((i) => !(i.itemType == itemType && i.referenceId == referenceId))
        .toList();
    if (_items.length != before) {
      notifyListeners();
      _persist();
    }
  }

  void clear() {
    if (_items.isEmpty) return;
    _items = [];
    notifyListeners();
    _persist();
  }

  /// #73 — بعد از Order موفق فقط آیتم‌های خریداری‌شده حذف می‌شوند.
  void removePurchased(Iterable<CommerceCartItem> purchased) {
    _dropKeys(purchased.map((i) => i.key).toSet());
  }

  /// باگ ۳۷/۴۱ — قلم‌های سفارش PAID از سبد محلی پاک می‌شوند
  /// (بازگشت درگاه به رسید، بدون عبور از چک‌اوت).
  Future<void> removeRefs(Iterable<(String, int)> refs) async {
    await restore();
    for (final (type, id) in refs) {
      if (id <= 0 || type.isEmpty) continue;
      remove(type, id);
    }
  }

  /// آیتم‌هایی که در آخرین پاک‌سازی «قبلاً خریده‌اید» از سبد بیرون رفتند.
  List<CommerceCartItem> _lastPruned = const [];

  /// پیام «از سبد حذف شد» — یک‌بار خوانده و پاک می‌شود (بنر/اسنک صفحه سبد).
  String? takePrunedNotice() {
    if (_lastPruned.isEmpty) return null;
    final names = _lastPruned.take(2).map((i) => i.title).join('، ');
    final more = _lastPruned.length > 2 ? ' و ${_lastPruned.length - 2} مورد دیگر' : '';
    _lastPruned = const [];
    return '$names$more را قبلاً خریده‌اید و از سبد حذف شد.';
  }

  Future<Set<String>>? _ownedInFlight;

  /// کلید «TYPE:ref» آیتم‌هایی که کاربر همین حالا در دسترسی دارد.
  /// هم‌زمانی‌ها یک Request مشترک می‌گیرند؛ مهمان/خطا مجموعهٔ خالی.
  Future<Set<String>> ownedItemKeys() {
    return _ownedInFlight ??= _purchases
        .purchasedItemKeys()
        .whenComplete(() => _ownedInFlight = null);
  }

  /// «قبلاً خریده‌اید» را از سبد بیرون می‌کند و حذف‌شده‌ها را برمی‌گرداند.
  Future<List<CommerceCartItem>> prunePurchased() async {
    final dropped = _dropKeys(await ownedItemKeys());
    if (dropped.isNotEmpty) {
      _lastPruned = dropped;
      notifyListeners();
    }
    return dropped;
  }

  List<CommerceCartItem> _dropKeys(Set<String> keys) {
    if (keys.isEmpty || _items.isEmpty) return const [];
    final dropped = _items.where((i) => keys.contains(i.key)).toList();
    if (dropped.isEmpty) return const [];
    _items = _items.where((i) => !keys.contains(i.key)).toList();
    notifyListeners();
    _persist();
    return dropped;
  }

  /// قیمت نمایشی یک آیتم را با داده سرور همگام می‌کند (مثلاً پس از Preview).
  void syncDisplayPrice(String itemType, int referenceId, int price) {
    final idx = _items.indexWhere(
      (i) => i.itemType == itemType && i.referenceId == referenceId,
    );
    if (idx < 0 || _items[idx].displayPrice == price) return;
    final updated = [..._items];
    updated[idx] = updated[idx].copyWith(displayPrice: price);
    _items = updated;
    notifyListeners();
    _persist();
  }
}
