import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:tenancy/tenancy.dart';

import 'user_permissions_adapter.dart';

class CachedActionChecker implements ActionChecker {
  CachedActionChecker(this._codes);

  factory CachedActionChecker.fromRaw(Map<String, dynamic>? data) {
    return CachedActionChecker(UserPermissionsActionsAdapter.codesFromRaw(data));
  }

  factory CachedActionChecker.fromCodes(Iterable<String> codes) {
    return CachedActionChecker(UserPermissionsActionsAdapter.codesFromList(codes));
  }

  final Set<String> _codes;

  @override
  bool can(String code) => _codes.contains(code);
}

/// Host-side checker filled by PermissionCacheProvider.
///
/// Extends [ChangeNotifier] so Riverpod can re-run `can*` providers after
/// [replace] — otherwise the first empty-boot `false` stays cached forever
/// (e.g. Superuser on Taban seeing «مجوز مدیریت پلن مرکز را ندارید»).
class MutableActionChecker extends ChangeNotifier implements ActionChecker {
  Set<String> _codes = {};

  /// Snapshot for Riverpod (new [CachedActionChecker] per epoch).
  Set<String> get codes => Set<String>.unmodifiable(_codes);

  void replace(Iterable<String> codes) {
    final next = UserPermissionsActionsAdapter.codesFromList(codes);
    if (setEquals(_codes, next)) return;
    _codes = next;
    // Defer so Riverpod listeners do not mutate mid-notify.
    scheduleMicrotask(notifyListeners);
  }

  @override
  bool can(String code) => _codes.contains(code);
}
