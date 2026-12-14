import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tenancy/tenancy.dart';

import '../domain/repositories.dart';
import 'action_codes.dart';

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  throw UnimplementedError(
    'Override bookingRepositoryProvider with Dio client',
  );
});

final canViewBookingProvider = Provider<bool>((ref) {
  final checker = ref.watch(actionCheckerProvider);
  return checker.can(BookingActions.view) ||
      checker.can(BookingActions.manage);
});

final canManageBookingProvider = Provider<bool>((ref) {
  return ref.watch(actionCheckerProvider).can(BookingActions.manage);
});
