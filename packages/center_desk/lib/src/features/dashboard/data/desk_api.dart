import "package:dio/dio.dart";

import "../domain/entities.dart";
import "../domain/repositories.dart";

class DeskApiRepository implements DeskRepository {
  DeskApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(
    int centerId,
    int regionId, {
    int days = 7,
    int? providerId,
  }) {
    final q = <String, dynamic>{
      "center_id": centerId,
      "region_id": regionId,
      "days": days,
    };
    if (providerId != null && providerId > 0) {
      q["provider_id"] = providerId;
    }
    return q;
  }

  Map<String, dynamic> _data(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data["data"] is Map) {
      return Map<String, dynamic>.from(data["data"] as Map);
    }
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  @override
  Future<DeskDashboardSnapshot> fetchDashboard({
    required int centerId,
    required int regionId,
    int days = 7,
    int? providerId,
  }) async {
    final res = await _dio.get(
      "/api/v1/desk/dashboard/",
      queryParameters: _scope(
        centerId,
        regionId,
        days: days,
        providerId: providerId,
      ),
    );
    return DeskDashboardSnapshot.fromJson(_data(res));
  }
}
