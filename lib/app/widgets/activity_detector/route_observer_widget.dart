// lib/app/widgets/activity_detector/route_observer_widget.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/app/services/session_timeout_manager.dart';
import 'package:smart_admin_app/app/routes/app_route_observer.dart';

/// ✅ ویجت برای تشخیص تغییر مسیر و ریست تایمر
class RouteObserverWidget extends StatefulWidget {
  final Widget child;

  const RouteObserverWidget({super.key, required this.child});

  @override
  State<RouteObserverWidget> createState() => _RouteObserverWidgetState();
}

class _RouteObserverWidgetState extends State<RouteObserverWidget>
    with RouteAware {
  // ✅ استفاده از instance
  final SessionTimeoutManager _timeoutManager = SessionTimeoutManager.instance;
  bool _isSubscribed = false;
  String? _currentRoute;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // ✅ ثبت در RouteObserver
    if (!_isSubscribed) {
      final route = ModalRoute.of(context);
      if (route != null) {
        routeObserver.subscribe(this, route);
        _isSubscribed = true;
        _currentRoute = route.settings.name;
        debugPrint(
          '🔵 RouteObserverWidget: Subscribed to route: $_currentRoute',
        );
      }
    }
  }

  @override
  void dispose() {
    // ✅ لغو ثبت
    if (_isSubscribed) {
      routeObserver.unsubscribe(this);
      _isSubscribed = false;
      debugPrint('🔵 RouteObserverWidget: Unsubscribed from route');
    }
    super.dispose();
  }

  @override
  void didPush() {
    // [غیرفعال] auto-logout
    // _resetTimer('Route push to ${_currentRoute ?? 'unknown'}');
  }

  @override
  void didPopNext() {
    // [غیرفعال] auto-logout
    // _resetTimer('Route pop back to ${_currentRoute ?? 'unknown'}');
  }

  @override
  void didPushNext() {
    // ✅ وقتی از این صفحه میریم به صفحه بعد
    debugPrint('🔄 RouteObserverWidget: Pushed next route (no reset needed)');
  }

  @override
  void didPop() {
    // [غیرفعال] auto-logout
    // _resetTimer('Route pop from ${_currentRoute ?? 'unknown'}');
  }

  void _resetTimer(String source) {
    _timeoutManager.resetTimer();
    debugPrint('🔄 RouteObserverWidget: Timer reset by: $source');
    debugPrint(
      '🔄 Remaining time: ${_timeoutManager.getRemainingTime().inSeconds}s',
    );
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
