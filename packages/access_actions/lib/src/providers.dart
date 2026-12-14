import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

/// Single-code grant. Prefer [canAction] / [ActionCheckerWidgetRefX.canAction]
/// at call sites; this family remains for [ActionGate] and watchers.
final canProvider = Provider.family<bool, String>((ref, code) {
  return ref.watch(actionCheckerProvider).can(code);
});
