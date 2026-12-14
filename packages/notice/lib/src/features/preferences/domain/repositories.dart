import 'entities.dart';

abstract class NotificationPreferenceRepository {
  Future<NotificationPreferenceData> getPreferences();

  Future<NotificationPreferenceData> updatePreferences(
    Map<String, dynamic> body,
  );
}
