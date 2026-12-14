import 'package:dio/dio.dart';

import '../domain/entities.dart';
import '../domain/repositories.dart';

class BookingApiRepository implements BookingRepository {
  BookingApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _scope(int centerId, int regionId) => {
        'center_id': centerId,
        'region_id': regionId,
      };

  Options _opts(String? idempotencyKey) {
    if (idempotencyKey == null || idempotencyKey.isEmpty) {
      return Options();
    }
    return Options(headers: {'Idempotency-Key': idempotencyKey});
  }

  List<dynamic> _list(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is List) {
      return data['data'] as List;
    }
    return const [];
  }

  Map<String, dynamic> _item(Response<dynamic> res) {
    final data = res.data;
    if (data is Map && data['data'] is Map) {
      return Map<String, dynamic>.from(data['data'] as Map);
    }
    return <String, dynamic>{};
  }

  @override
  Future<List<SlotSearchResult>> searchSlots({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  }) async {
    final res = await _dio.post(
      '/api/v1/booking/search/',
      data: body,
      queryParameters: _scope(centerId, regionId),
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => SlotSearchResult.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<BookingData> createHold({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
    String? idempotencyKey,
  }) async {
    final res = await _dio.post(
      '/api/v1/booking/holds/',
      data: body,
      queryParameters: _scope(centerId, regionId),
      options: _opts(idempotencyKey),
    );
    return BookingData.fromJson(_item(res));
  }

  @override
  Future<BookingData> confirmHold(
    int id, {
    required int centerId,
    required int regionId,
    String? idempotencyKey,
  }) async {
    final res = await _dio.post(
      '/api/v1/booking/holds/$id/confirm/',
      data: const {},
      queryParameters: _scope(centerId, regionId),
      options: _opts(idempotencyKey),
    );
    return BookingData.fromJson(_item(res));
  }

  @override
  Future<List<BookingData>> listBookings({
    required int centerId,
    required int regionId,
    String? status,
  }) async {
    final params = <String, dynamic>{..._scope(centerId, regionId)};
    if (status != null && status.isNotEmpty) {
      params['status'] = status;
    }
    final res = await _dio.get(
      '/api/v1/booking/bookings/',
      queryParameters: params,
    );
    return _list(res)
        .whereType<Map>()
        .map((e) => BookingData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<BookingData> getBooking(
    int id, {
    required int centerId,
    required int regionId,
  }) async {
    final res = await _dio.get(
      '/api/v1/booking/bookings/$id/',
      queryParameters: _scope(centerId, regionId),
    );
    return BookingData.fromJson(_item(res));
  }

  @override
  Future<({BookingData booking, PenaltyInfo penalty})> cancelBooking(
    int id, {
    required int centerId,
    required int regionId,
    Map<String, dynamic>? body,
    String? idempotencyKey,
  }) async {
    final res = await _dio.post(
      '/api/v1/booking/bookings/$id/cancel/',
      data: body ?? const {},
      queryParameters: _scope(centerId, regionId),
      options: _opts(idempotencyKey),
    );
    final data = _item(res);
    return (
      booking: BookingData.fromJson(
        Map<String, dynamic>.from(data['booking'] as Map? ?? data),
      ),
      penalty: PenaltyInfo.fromJson(
        Map<String, dynamic>.from(data['penalty'] as Map? ?? const {}),
      ),
    );
  }

  @override
  Future<({BookingData oldBooking, BookingData newBooking, PenaltyInfo penalty})>
      rescheduleBooking(
    int id, {
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
    String? idempotencyKey,
  }) async {
    final res = await _dio.post(
      '/api/v1/booking/bookings/$id/reschedule/',
      data: body,
      queryParameters: _scope(centerId, regionId),
      options: _opts(idempotencyKey),
    );
    final data = _item(res);
    return (
      oldBooking: BookingData.fromJson(
        Map<String, dynamic>.from(data['old_booking'] as Map? ?? const {}),
      ),
      newBooking: BookingData.fromJson(
        Map<String, dynamic>.from(data['new_booking'] as Map? ?? const {}),
      ),
      penalty: PenaltyInfo.fromJson(
        Map<String, dynamic>.from(data['penalty'] as Map? ?? const {}),
      ),
    );
  }

  @override
  Future<({BookingData booking, PenaltyInfo penalty})> markNoShow(
    int id, {
    required int centerId,
    required int regionId,
    Map<String, dynamic>? body,
  }) async {
    final res = await _dio.post(
      '/api/v1/booking/bookings/$id/no-show/',
      data: body ?? const {},
      queryParameters: _scope(centerId, regionId),
    );
    final data = _item(res);
    return (
      booking: BookingData.fromJson(
        Map<String, dynamic>.from(data['booking'] as Map? ?? data),
      ),
      penalty: PenaltyInfo.fromJson(
        Map<String, dynamic>.from(data['penalty'] as Map? ?? const {}),
      ),
    );
  }
}
