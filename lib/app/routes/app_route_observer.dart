// lib/app/routes/app_route_observer.dart
//
// جدا از main.dart تا app_routes برای RouteObserver به main وابسته نباشد
// (import دایره‌ای روی وب/DDC باعث TypeError روی .instance می‌شد و صفحه سفید).

import 'package:flutter/material.dart';

final RouteObserver<ModalRoute<dynamic>> routeObserver =
    RouteObserver<ModalRoute<dynamic>>();
