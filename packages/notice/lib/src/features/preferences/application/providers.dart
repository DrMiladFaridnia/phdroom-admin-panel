import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../crm/application/providers.dart';
import '../data/preferences_api.dart';
import '../domain/repositories.dart';

final notificationPreferencesRepositoryProvider =
    Provider<NotificationPreferenceRepository>((ref) {
  return PreferencesApiRepository(ref.watch(httpClientProvider));
});
