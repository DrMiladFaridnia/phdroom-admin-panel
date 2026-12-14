import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

/// Live grant check against [actionCheckerProvider].
///
/// Prefer this (or [ActionCheckerRefX.canAction]) over ad-hoc
/// `ref.watch(actionCheckerProvider).can('…')` so host overrides rebuild
/// after PermissionCache loads — including scopes like «مدیریت کل» /
/// superuser that receive full action sets.
bool canAction(Ref ref, String code) =>
    ref.watch(actionCheckerProvider).can(code);

/// True when any of [codes] is granted.
bool canAnyAction(Ref ref, Iterable<String> codes) {
  final checker = ref.watch(actionCheckerProvider);
  for (final code in codes) {
    if (checker.can(code)) return true;
  }
  return false;
}

/// One-shot read (dialogs / submit handlers). Prefer [canAction] in `build`.
bool readCanAction(Ref ref, String code) =>
    ref.read(actionCheckerProvider).can(code);

/// One-shot any-of read.
bool readCanAnyAction(Ref ref, Iterable<String> codes) {
  final checker = ref.read(actionCheckerProvider);
  for (final code in codes) {
    if (checker.can(code)) return true;
  }
  return false;
}

/// Family: any-of grant for a fixed code list.
final canAnyProvider = Provider.family<bool, List<String>>((ref, codes) {
  return canAnyAction(ref, codes);
});

extension ActionCheckerRefX on Ref {
  bool canAction(String code) => watch(actionCheckerProvider).can(code);

  bool canAnyAction(Iterable<String> codes) {
    final checker = watch(actionCheckerProvider);
    for (final code in codes) {
      if (checker.can(code)) return true;
    }
    return false;
  }

  bool readCanAction(String code) => read(actionCheckerProvider).can(code);

  bool readCanAnyAction(Iterable<String> codes) {
    final checker = read(actionCheckerProvider);
    for (final code in codes) {
      if (checker.can(code)) return true;
    }
    return false;
  }
}

extension ActionCheckerWidgetRefX on WidgetRef {
  bool canAction(String code) => watch(actionCheckerProvider).can(code);

  bool canAnyAction(Iterable<String> codes) {
    final checker = watch(actionCheckerProvider);
    for (final code in codes) {
      if (checker.can(code)) return true;
    }
    return false;
  }

  bool readCanAction(String code) => read(actionCheckerProvider).can(code);

  bool readCanAnyAction(Iterable<String> codes) {
    final checker = read(actionCheckerProvider);
    for (final code in codes) {
      if (checker.can(code)) return true;
    }
    return false;
  }
}
