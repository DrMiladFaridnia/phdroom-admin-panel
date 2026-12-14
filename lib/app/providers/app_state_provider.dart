// lib/app/providers/app_state_provider.dart

import 'package:flutter/material.dart';

class AppStateProvider extends ChangeNotifier {
  int _centerId = -1;
  int _regionId = 0;
  String _currentPath = '';

  int get centerId => _centerId;
  int get regionId => _regionId;
  String get currentPath => _currentPath;

  void updateContext({
    required int centerId,
    required int regionId,
    String? path,
  }) {
    if (_centerId != centerId || _regionId != regionId) {
      _centerId = centerId;
      _regionId = regionId;
      if (path != null) {
        _currentPath = path;
      }
      notifyListeners();
    }
  }

  void resetContext() {
    _centerId = -1;
    _regionId = 0;
    _currentPath = '';
    notifyListeners();
  }
}
