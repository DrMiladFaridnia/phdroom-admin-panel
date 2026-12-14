// Shared realtime epoch for /calendar-scheduling tabs.
// Mutations bump(); studio + shift grid listen and soft-reload.

import 'package:flutter_riverpod/flutter_riverpod.dart';

class CalendarSyncNotifier extends Notifier<int> {
  @override
  int build() => 0;

  /// Monotonically increase so listeners refetch feed/shifts silently.
  void bump() => state = state + 1;
}

final calendarSyncProvider =
    NotifierProvider<CalendarSyncNotifier, int>(CalendarSyncNotifier.new);
