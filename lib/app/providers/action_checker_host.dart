import 'package:access_actions/access_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

/// Host checker updated from PermissionCacheProvider (no second fetch).
final hostActionChecker = MutableActionChecker();

/// Bumped on every [MutableActionChecker.replace] so Riverpod dependents
/// rebuild. Returning the same checker instance after invalidateSelf does
/// NOT notify watchers (identical ==), which left pages like centers/plans
/// stuck on «مجوز ندارید» after permissions loaded.
final actionCheckerEpochProvider = StateProvider<int>((ref) => 0);

/// Riverpod override: new [CachedActionChecker] snapshot per epoch.
Override hostActionCheckerOverride() {
  return actionCheckerProvider.overrideWith((ref) {
    ref.watch(actionCheckerEpochProvider);
    void onChange() {
      ref.read(actionCheckerEpochProvider.notifier).state++;
    }

    hostActionChecker.addListener(onChange);
    ref.onDispose(() => hostActionChecker.removeListener(onChange));
    return CachedActionChecker.fromCodes(hostActionChecker.codes);
  });
}
