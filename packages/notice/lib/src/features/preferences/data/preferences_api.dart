import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class PreferencesApiRepository implements NotificationPreferenceRepository {
  PreferencesApiRepository(this._dio);

  final Dio _dio;

  static const _path = '/system/notifications/preferences/';

  Map<String, dynamic> _data(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  @override
  Future<NotificationPreferenceData> getPreferences() async {
    final res = await _dio.get(_path);
    return NotificationPreferenceData.fromJson(_data(res));
  }

  @override
  Future<NotificationPreferenceData> updatePreferences(
    Map<String, dynamic> body,
  ) async {
    final res = await _dio.patch(_path, data: body);
    return NotificationPreferenceData.fromJson(_data(res));
  }
}
