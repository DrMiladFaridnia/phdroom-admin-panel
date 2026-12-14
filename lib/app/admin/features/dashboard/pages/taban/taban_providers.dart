// هر بخش یک خانوادهٔ AsyncNotifier دارد؛ تازه‌سازی نرم هر ۶۰ ثانیه
// و با هر تغییر calendarSyncProvider، بدون پاک کردن دادهٔ قبلی.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/calendar_sync_provider.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_dashboard_api.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_models.dart';

abstract final class TabanActions {
  static const operations = 'dashboard.taban.operations.view';
  static const clinical = 'dashboard.taban.clinical.view';
  static const finance = 'dashboard.taban.finance.view';
  static const targetEdit = 'dashboard.taban.target.edit';
  static const booking = 'booking.manage';
}

final tabanDashboardApiProvider = Provider<TabanDashboardApi>((ref) {
  return TabanDashboardApi();
});

mixin TabanAutoRefresh<T> on AutoDisposeFamilyAsyncNotifier<T, TabanScope> {
  int _ticket = 0;
  var _alive = true;

  void bindAutoRefresh() {
    _alive = true;
    final timer = Timer.periodic(const Duration(seconds: 60), (_) {
      unawaited(refresh());
    });
    ref.onDispose(() {
      _alive = false;
      timer.cancel();
    });
    ref.listen<int>(calendarSyncProvider, (prev, next) {
      if (prev == next) return;
      Future<void>.microtask(() {
        if (_alive) unawaited(refresh());
      });
    });
  }

  Future<T> fetch();

  void _assign(AsyncValue<T> value) {
    if (!_alive) return;
    state = value;
  }

  Future<void> refresh() async {
    if (!_alive) return;
    final ticket = ++_ticket;
    final previous = state;
    _assign(AsyncLoading<T>().copyWithPrevious(previous));
    final next = await AsyncValue.guard(fetch);
    if (!_alive || ticket != _ticket) return;
    if (next.hasError && previous.hasValue) {
      _assign(AsyncData<T>(previous.requireValue));
      return;
    }
    _assign(next);
  }
}

class TabanOpsNotifier
    extends AutoDisposeFamilyAsyncNotifier<TabanOperations, TabanScope>
    with TabanAutoRefresh<TabanOperations> {
  @override
  Future<TabanOperations> build(TabanScope arg) {
    bindAutoRefresh();
    return fetch();
  }

  @override
  Future<TabanOperations> fetch() {
    return ref.read(tabanDashboardApiProvider).fetchOperations(arg);
  }
}

class TabanClinicalNotifier
    extends AutoDisposeFamilyAsyncNotifier<TabanClinical, TabanScope>
    with TabanAutoRefresh<TabanClinical> {
  @override
  Future<TabanClinical> build(TabanScope arg) {
    bindAutoRefresh();
    return fetch();
  }

  @override
  Future<TabanClinical> fetch() {
    return ref.read(tabanDashboardApiProvider).fetchClinical(arg);
  }
}

class TabanFinanceNotifier
    extends AutoDisposeFamilyAsyncNotifier<TabanFinance, TabanScope>
    with TabanAutoRefresh<TabanFinance> {
  @override
  Future<TabanFinance> build(TabanScope arg) {
    bindAutoRefresh();
    return fetch();
  }

  @override
  Future<TabanFinance> fetch() {
    return ref.read(tabanDashboardApiProvider).fetchFinance(arg);
  }
}

final tabanOpsProvider = AsyncNotifierProvider.family
    .autoDispose<TabanOpsNotifier, TabanOperations, TabanScope>(
      TabanOpsNotifier.new,
    );

final tabanClinicalProvider = AsyncNotifierProvider.family
    .autoDispose<TabanClinicalNotifier, TabanClinical, TabanScope>(
      TabanClinicalNotifier.new,
    );

final tabanFinanceProvider = AsyncNotifierProvider.family
    .autoDispose<TabanFinanceNotifier, TabanFinance, TabanScope>(
      TabanFinanceNotifier.new,
    );
