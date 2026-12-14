import 'package:dio/dio.dart';

import '../../../domain/result.dart';
import '../domain/entities.dart';
import '../domain/repositories.dart';

class CenterBootstrapApiRepository implements CenterBootstrapRepository {
  CenterBootstrapApiRepository(this._dio);

  final Dio _dio;

  Map<String, dynamic> _data(Response<dynamic> res) {
    final body = res.data;
    if (body is Map && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    if (body is Map) return Map<String, dynamic>.from(body);
    return <String, dynamic>{};
  }

  @override
  Future<Result<CenterBootstrapData>> bootstrapByCode(String centerCode) async {
    final code = centerCode.trim().toLowerCase();
    if (code.isEmpty) {
      return const Err(Failure(message: 'center_code required', code: 'missing'));
    }
    try {
      final res = await _dio.get(
        '/api/v1/centers/bootstrap/',
        queryParameters: {'center_code': code},
      );
      return Success(CenterBootstrapData.fromJson(_data(res)));
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final body = e.response?.data;
      var message = 'bootstrap failed';
      if (body is Map && body['message'] is String) {
        message = body['message'] as String;
      }
      return Err(
        Failure(
          message: message,
          code: status == 404 ? 'not_found' : 'http',
          statusCode: status,
        ),
      );
    } catch (e) {
      return Err(Failure(message: e.toString(), code: 'unknown'));
    }
  }
}
