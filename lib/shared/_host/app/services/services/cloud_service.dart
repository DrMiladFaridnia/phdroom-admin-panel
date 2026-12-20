// lib/app/services/services/cloud_service.dart

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/region_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/selection_option.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;

class CloudService {
  final Dio _dio = ApiClient().dio;

  // ============================================================
  //  Helper برای پارامترهای center/region
  // ============================================================
  Map<String, String> _centerParams(int centerId, int regionId) => {
    'center_id': centerId.toString(),
    'region_id': regionId.toString(),
  };

  // ============================================================
  //  Helper برای استخراج پیام خطا از DioException
  // ============================================================
  dynamic _extractErrorData(DioException e) {
    if (e.response?.data != null) {
      final data = e.response!.data;
      if (data is Map<String, dynamic>) {
        if (data.containsKey('errors')) {
          return data;
        }
        if (data.containsKey('detail')) {
          return data['detail'];
        }
        if (data.containsKey('message')) {
          return data['message'];
        }
        if (data.containsKey('error')) {
          return data['error'];
        }
        return data;
      }
      return data;
    }
    return e.friendlyMessage;
  }

  // ============================================================
  //  📌 Regions (مناطق)
  // ============================================================

  Future<Map<String, dynamic>> getRegions({
    int page = 1,
    String name = '',
    String status = '',
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = {
        'page': page,
        if (name.isNotEmpty) 'name': name,
        if (status.isNotEmpty) 'status': status,
        ..._centerParams(centerId, regionId),
      };

      final response = await _dio.get(
        'cloud/regions/',
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        final data = response.data;

        List<RegionModel> results = [];

        // ✅ پردازش صحیح پاسخ
        if (data is Map<String, dynamic>) {
          final rawResults = data['results'];

          if (rawResults is List) {
            for (var item in rawResults) {
              try {
                if (item is Map<String, dynamic>) {
                  results.add(RegionModel.fromJson(item));
                }
              } catch (e) {
                print('❌ Error parsing region: $e');
              }
            }
          }
        }

        return {
          'success': true,
          'results': results,
          'count': data['count'] ?? results.length,
          'totalPages': data['total_pages'] ?? 1,
          'currentPage': data['current_page'] ?? 1,
          'hasNext': data['has_next'] ?? false,
          'hasPrevious': data['has_previous'] ?? false,
          'message': data['message'] ?? 'لیست موسسه‌ها با موفقیت دریافت شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در دریافت موسسه‌ها',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<RegionModel?> getRegion(
    int id, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final result = await getRegions(centerId: centerId, regionId: regionId);
      if (result['success']) {
        final regions = result['results'] as List<RegionModel>;
        try {
          return regions.firstWhere((r) => r.id == id);
        } catch (_) {
          return null;
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>> createRegion({
    required Map<String, dynamic> data,
    File? logoFile,
    Uint8List? logoBytes,
    int centerId = -1,
    int regionId = -1,
    bool provisionPhdRoom = false,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final formData = FormData();
      data.forEach((key, value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      });

      if (kIsWeb && logoBytes != null) {
        formData.files.add(
          MapEntry(
            'logo',
            MultipartFile.fromBytes(
              logoBytes,
              filename: 'logo.png',
              contentType: DioMediaType('image', 'png'),
            ),
          ),
        );
      } else if (logoFile != null) {
        formData.files.add(
          MapEntry(
            'logo',
            await MultipartFile.fromFile(
              logoFile.path,
              filename: logoFile.path.split('/').last,
            ),
          ),
        );
      }

      final response = await _dio.post(
        'cloud/regions/create/',
        data: formData,
        queryParameters: {
          ...params,
          if (provisionPhdRoom) 'provision_phdroom': 'true',
        },
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          'success': true,
          'region': RegionModel.fromJson(
            response.data['region'] as Map<String, dynamic>,
          ),
          'message': response.data['message'] ?? 'موسسه با موفقیت ایجاد شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ایجاد موسسه',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> updateRegion({
    required int id,
    required Map<String, dynamic> data,
    File? logoFile,
    Uint8List? logoBytes,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final formData = FormData();
      data.forEach((key, value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      });

      if (kIsWeb && logoBytes != null) {
        formData.files.add(
          MapEntry(
            'logo',
            MultipartFile.fromBytes(
              logoBytes,
              filename: 'logo.png',
              contentType: DioMediaType('image', 'png'),
            ),
          ),
        );
      } else if (logoFile != null) {
        formData.files.add(
          MapEntry(
            'logo',
            await MultipartFile.fromFile(
              logoFile.path,
              filename: logoFile.path.split('/').last,
            ),
          ),
        );
      }

      final response = await _dio.put(
        'cloud/regions/$id/update/',
        data: formData,
        queryParameters: params,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'region': RegionModel.fromJson(
            response.data['region'] as Map<String, dynamic>,
          ),
          'message': response.data['message'] ?? 'موسسه با موفقیت ویرایش شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ویرایش موسسه',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> deleteRegion({
    required int id,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.delete(
        'cloud/regions/$id/delete/',
        queryParameters: params,
      );

      if (response.statusCode == 204 || response.statusCode == 200) {
        return {
          'success': true,
          'message': response.data?['message'] ?? 'موسسه با موفقیت حذف شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در حذف موسسه',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  //  📌 Centers (مراکز)
  // ============================================================

  Future<Map<String, dynamic>> getCenters({
    int page = 1,
    String name = '',
    String status = '',
    int? regionId,
    int centerId = -1,
    int regionContextId = -1,
  }) async {
    try {
      final params = {
        'page': page,
        if (name.isNotEmpty) 'name': name,
        if (status.isNotEmpty) 'status': status,
        if (regionId != null) 'region_id': regionId,
        ..._centerParams(centerId, regionContextId),
      };

      final response = await _dio.get(
        'cloud/centers/',
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        final data = response.data;

        List<CenterModel> results = [];

        if (data is Map<String, dynamic>) {
          final rawResults = data['results'];

          if (rawResults is List) {
            for (var item in rawResults) {
              try {
                if (item is Map<String, dynamic>) {
                  results.add(CenterModel.fromJson(item));
                }
              } catch (e) {
                print('❌ Error parsing center: $e');
              }
            }
          }
        }

        return {
          'success': true,
          'results': results,
          'count': data['count'] ?? results.length,
          'totalPages': data['total_pages'] ?? 1,
          'currentPage': data['current_page'] ?? 1,
          'hasNext': data['has_next'] ?? false,
          'hasPrevious': data['has_previous'] ?? false,
          'region': data['region'],
          'message': data['message'] ?? 'لیست مراکز با موفقیت دریافت شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در دریافت مراکز',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> getRegionCenters({
    required int regionId,
    int page = 1,
    String name = '',
    String status = '',
    int centerId = -1,
    int regionContextId = -1,
  }) async {
    try {
      final params = {
        'page': page,
        if (name.isNotEmpty) 'name': name,
        if (status.isNotEmpty) 'status': status,
        ..._centerParams(centerId, regionContextId),
      };

      final response = await _dio.get(
        'cloud/regions/$regionId/centers/',
        queryParameters: params,
      );

      if (response.statusCode != 200) {
        debugPrint('getRegionCenters unexpected status: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final data = response.data;

        List<CenterModel> results = [];

        var payload = data;
        if (data is Map<String, dynamic>) {
          final inner = data['data'];
          if (inner is Map) {
            payload = Map<String, dynamic>.from(inner);
          }
          final rawResults = inner is List
              ? inner
              : (payload['results'] ?? data['results'] ?? []);
          if (rawResults is List) {
            for (var item in rawResults) {
              try {
                if (item is Map<String, dynamic>) {
                  results.add(CenterModel.fromJson(item));
                }
              } catch (e) {
                print('❌ Error parsing center: $e');
              }
            }
          }
        }

        final meta = payload is Map<String, dynamic> ? payload : data;
        return {
          'success': true,
          'results': results,
          'region': meta is Map ? meta['region'] : null,
          'count': meta is Map ? (meta['count'] ?? results.length) : results.length,
          'totalPages': meta is Map ? (meta['total_pages'] ?? 1) : 1,
          'currentPage': meta is Map ? (meta['current_page'] ?? 1) : 1,
          'hasNext': meta is Map ? (meta['has_next'] ?? false) : false,
          'hasPrevious': meta is Map ? (meta['has_previous'] ?? false) : false,
          'message': data is Map
              ? (data['message'] ?? 'لیست مراکز موسسه با موفقیت دریافت شد')
              : 'لیست مراکز موسسه با موفقیت دریافت شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در دریافت مراکز موسسه',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> createRegionCenter({
    required int regionId,
    required Map<String, dynamic> data,
    File? logoFile,
    Uint8List? logoBytes,
    int centerId = -1,
    int regionContextId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionContextId);

      final formData = FormData();
      data.forEach((key, value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      });

      if (kIsWeb && logoBytes != null) {
        formData.files.add(
          MapEntry(
            'logo',
            MultipartFile.fromBytes(
              logoBytes,
              filename: 'logo.png',
              contentType: DioMediaType('image', 'png'),
            ),
          ),
        );
      } else if (logoFile != null) {
        formData.files.add(
          MapEntry(
            'logo',
            await MultipartFile.fromFile(
              logoFile.path,
              filename: logoFile.path.split('/').last,
            ),
          ),
        );
      }

      final response = await _dio.post(
        'cloud/regions/$regionId/centers/create/',
        data: formData,
        queryParameters: params,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          'success': true,
          'center': CenterModel.fromJson(
            response.data['center'] as Map<String, dynamic>,
          ),
          'message': response.data['message'] ?? 'مرکز با موفقیت ایجاد شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ایجاد مرکز',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> createCenter({
    required Map<String, dynamic> data,
    File? logoFile,
    Uint8List? logoBytes,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final formData = FormData();
      data.forEach((key, value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      });

      if (kIsWeb && logoBytes != null) {
        formData.files.add(
          MapEntry(
            'logo',
            MultipartFile.fromBytes(
              logoBytes,
              filename: 'logo.png',
              contentType: DioMediaType('image', 'png'),
            ),
          ),
        );
      } else if (logoFile != null) {
        formData.files.add(
          MapEntry(
            'logo',
            await MultipartFile.fromFile(
              logoFile.path,
              filename: logoFile.path.split('/').last,
            ),
          ),
        );
      }

      final response = await _dio.post(
        'cloud/centers/create/',
        data: formData,
        queryParameters: params,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          'success': true,
          'center': CenterModel.fromJson(
            response.data['center'] as Map<String, dynamic>,
          ),
          'message': response.data['message'] ?? 'مرکز با موفقیت ایجاد شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ایجاد مرکز',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> updateCenter({
    required int id,
    required Map<String, dynamic> data,
    File? logoFile,
    Uint8List? logoBytes,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final formData = FormData();
      data.forEach((key, value) {
        if (value != null) {
          formData.fields.add(MapEntry(key, value.toString()));
        }
      });

      if (kIsWeb && logoBytes != null) {
        formData.files.add(
          MapEntry(
            'logo',
            MultipartFile.fromBytes(
              logoBytes,
              filename: 'logo.png',
              contentType: DioMediaType('image', 'png'),
            ),
          ),
        );
      } else if (logoFile != null) {
        formData.files.add(
          MapEntry(
            'logo',
            await MultipartFile.fromFile(
              logoFile.path,
              filename: logoFile.path.split('/').last,
            ),
          ),
        );
      }

      final response = await _dio.put(
        'cloud/centers/$id/update/',
        data: formData,
        queryParameters: params,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'center': CenterModel.fromJson(
            response.data['center'] as Map<String, dynamic>,
          ),
          'message': response.data['message'] ?? 'مرکز با موفقیت ویرایش شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ویرایش مرکز',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> deleteCenter({
    required int id,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.delete(
        'cloud/centers/$id/delete/',
        queryParameters: params,
      );

      if (response.statusCode == 204 || response.statusCode == 200) {
        return {
          'success': true,
          'message': response.data?['message'] ?? 'مرکز با موفقیت حذف شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در حذف مرکز',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  //  📌 برند عمومی (نام + لوگو) بر اساس دامنه / مرکز / منطقه
  // ============================================================

  Future<Map<String, dynamic>> fetchPublicBranding({
    String? host,
    int? centerId,
    int? regionId,
  }) async {
    try {
      final query = <String, dynamic>{};
      if (host != null && host.trim().isNotEmpty) {
        query['host'] = host.trim();
      }
      if (centerId != null && centerId > 0) {
        query['center_id'] = centerId;
      }
      if (regionId != null && regionId > 0) {
        query['region_id'] = regionId;
      }
      final response = await _dio.get(
        'cloud/branding/',
        queryParameters: query.isEmpty ? null : query,
      );
      if (response.statusCode == 200 && response.data is Map) {
        final data = Map<String, dynamic>.from(response.data as Map);
        return {
          'success': data['success'] != false,
          'type': data['type']?.toString() ?? 'default',
          'name': data['name']?.toString() ?? AppConfig.appName,
          'logo_url': data['logo_url']?.toString(),
          'primary_color': data['primary_color']?.toString(),
          'center_id': int.tryParse('${data['center_id'] ?? -1}') ?? -1,
          'region_id': int.tryParse('${data['region_id'] ?? -1}') ?? -1,
        };
      }
      return {'success': false, 'error': 'پاسخ نامعتبر برندینگ'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  //  📌 Get Center Options
  // ============================================================

  Future<Map<String, dynamic>> getCenterOptions() async {
    try {
      final List<Map<String, dynamic>> options = [];

      // ✅ دامنهٔ سراسری = موسسه PhdRoom
      options.add({
        'id': -1,
        'region_id': 0,
        'center_id': -1,
        'title': AppConfig.globalInstituteName,
        'type': 'global',
        'primary_color': '#1DA5D2',
        'logo_url': null,
        'role': null,
      });

      // ✅ دریافت مناطق
      final regionsResult = await getRegions(centerId: -1, regionId: 0);
      if (regionsResult['success']) {
        final regions = regionsResult['results'] as List<RegionModel>;

        // ✅ دریافت مراکز همه مناطق به‌صورت موازی
        final centersResults = await Future.wait(
          regions.map(
            (region) => getRegionCenters(
              regionId: region.id,
              centerId: -1,
              regionContextId: 0,
            ),
          ),
        );

        for (var i = 0; i < regions.length; i++) {
          final region = regions[i];
          options.add({
            'id': region.id,
            'region_id': region.id,
            'center_id': -1,
            'title': region.name,
            'type': 'region',
            'primary_color': region.primaryColor,
            'logo_url': region.bestLogoUrl.isEmpty ? null : region.bestLogoUrl,
            'role': null,
          });

          final centersResult = centersResults[i];
          if (centersResult['success']) {
            final centers = centersResult['results'] as List<CenterModel>;
            for (final center in centers) {
              options.add({
                'id': center.id,
                'region_id': region.id,
                'center_id': center.id,
                'title': center.name,
                'type': 'center',
                'primary_color': center.primaryColor,
                'logo_url':
                    center.bestLogoUrl.isEmpty ? null : center.bestLogoUrl,
                'role': null,
              });
            }
          }
        }
      }

      return {
        'success': true,
        'options': options,
        'message': 'گزینه‌ها با موفقیت دریافت شدند',
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  //  📌 Set Center
  // ============================================================

  Future<Map<String, dynamic>> setCenter({
    required int centerId,
    int regionId = -1,
    String? nextUrl,
  }) async {
    try {
      final Map<String, dynamic> data = {
        'center_id': centerId,
        'region_id': regionId,
      };

      if (nextUrl != null && nextUrl.isNotEmpty) {
        data['next_url'] = nextUrl;
      }

      final response = await _dio.post('menus/set-center/', data: data);

      if (response.statusCode == 200) {
        final responseData = response.data;
        return {
          'success': true,
          'center_id': responseData['center_id'] ?? centerId,
          'region_id': responseData['region_id'] ?? regionId,
          'token': responseData['token'],
          'redirect_url': responseData['next_url'],
          'redirect': responseData['redirect'] ?? false,
          'message': responseData['message'] ?? 'مرکز با موفقیت تنظیم شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در تنظیم مرکز',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  //  📌 Modules (ماژول‌ها)
  // ============================================================

  Future<Map<String, dynamic>> getModules({
    int page = 1,
    String search = '',
    String status = '',
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = {
        'page': page,
        if (search.isNotEmpty) 'search': search,
        if (status.isNotEmpty) 'status': status,
        ..._centerParams(centerId, regionId),
      };

      final response = await _dio.get(
        'cloud/modules/',
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        final data = response.data;
        return {
          'success': true,
          'results': data['results'] ?? [],
          'count': data['count'] ?? 0,
          'totalPages': data['total_pages'] ?? 0,
          'currentPage': data['current_page'] ?? 1,
          'hasNext': data['has_next'] ?? false,
          'hasPrevious': data['has_previous'] ?? false,
          'activeCount': data['active_count'] ?? 0,
          'message': data['message'] ?? 'لیست ماژول‌ها با موفقیت دریافت شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در دریافت ماژول‌ها',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> getModuleDetail({
    required int moduleId,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.get(
        'cloud/modules/$moduleId/detail/',
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'module': response.data['module'],
          'assignments': response.data['assignments'],
          'totalCenters': response.data['total_centers'],
          'activeCenters': response.data['active_centers'],
          'message':
              response.data['message'] ?? 'جزئیات ماژول با موفقیت دریافت شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در دریافت جزئیات ماژول',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> createModule({
    required Map<String, dynamic> data,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.post(
        'cloud/modules/create/',
        data: data,
        queryParameters: params,
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          'success': true,
          'module': response.data['module'],
          'message': response.data['message'] ?? 'ماژول با موفقیت ایجاد شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ایجاد ماژول',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> updateModule({
    required int moduleId,
    required Map<String, dynamic> data,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.put(
        'cloud/modules/$moduleId/edit/',
        data: data,
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'module': response.data['module'],
          'message': response.data['message'] ?? 'ماژول با موفقیت ویرایش شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ویرایش ماژول',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> deleteModule({
    required int moduleId,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.delete(
        'cloud/modules/$moduleId/delete/',
        queryParameters: params,
      );

      if (response.statusCode == 204 || response.statusCode == 200) {
        return {
          'success': true,
          'message': response.data?['message'] ?? 'ماژول با موفقیت حذف شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در حذف ماژول',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> toggleModuleStatus({
    required int moduleId,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.post(
        'cloud/modules/$moduleId/toggle-status/',
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message':
              response.data['message'] ?? 'وضعیت ماژول با موفقیت تغییر کرد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در تغییر وضعیت ماژول',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  //  📌 Assignments (اختصاص ماژول به مرکز)
  // ============================================================

  Future<Map<String, dynamic>> getAssignments({
    int page = 1,
    int? moduleId,
    int? centerIdFilter,
    String status = '',
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = {
        'page': page,
        if (moduleId != null) 'module': moduleId,
        if (centerIdFilter != null) 'center': centerIdFilter,
        if (status.isNotEmpty) 'status': status,
        ..._centerParams(centerId, regionId),
      };

      final response = await _dio.get(
        'cloud/assignments/',
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        final data = response.data;
        return {
          'success': true,
          'results': data['results'] ?? [],
          'count': data['count'] ?? 0,
          'totalPages': data['total_pages'] ?? 0,
          'currentPage': data['current_page'] ?? 1,
          'hasNext': data['has_next'] ?? false,
          'hasPrevious': data['has_previous'] ?? false,
          'activeCount': data['active_count'] ?? 0,
          'message': data['message'] ?? 'لیست اختصاص‌ها با موفقیت دریافت شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در دریافت اختصاص‌ها',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> createAssignment({
    required Map<String, dynamic> data,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.post(
        'cloud/assignments/create/',
        data: data,
        queryParameters: params,
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          'success': true,
          'assignment': response.data['assignment'],
          'message': response.data['message'] ?? 'اختصاص با موفقیت ایجاد شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ایجاد اختصاص',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> updateAssignment({
    required int assignmentId,
    required Map<String, dynamic> data,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.put(
        'cloud/assignments/$assignmentId/edit/',
        data: data,
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'assignment': response.data['assignment'],
          'message': response.data['message'] ?? 'اختصاص با موفقیت ویرایش شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ویرایش اختصاص',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> deleteAssignment({
    required int assignmentId,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.delete(
        'cloud/assignments/$assignmentId/delete/',
        queryParameters: params,
      );

      if (response.statusCode == 204 || response.statusCode == 200) {
        return {
          'success': true,
          'message': response.data?['message'] ?? 'اختصاص با موفقیت حذف شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در حذف اختصاص',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> toggleAssignmentStatus({
    required int assignmentId,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.post(
        'cloud/assignments/$assignmentId/toggle-status/',
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message':
              response.data['message'] ?? 'وضعیت اختصاص با موفقیت تغییر کرد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در تغییر وضعیت اختصاص',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> bulkCreateAssignments({
    required List<int> moduleIds,
    required List<int> centerIds,
    bool isActive = true,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.post(
        'cloud/assignments/bulk-create/',
        data: {
          'modules': moduleIds,
          'centers': centerIds,
          'is_active': isActive,
        },
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'createdCount': response.data['created_count'] ?? 0,
          'skippedCount': response.data['skipped_count'] ?? 0,
          'message':
              response.data['message'] ?? 'اختصاص‌ها با موفقیت ایجاد شدند',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ایجاد اختصاص‌های گروهی',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  //  📌 Center Modules (ماژول‌های مرکز)
  // ============================================================

  Future<Map<String, dynamic>> getCenterModules({
    required int centerId,
    int page = 1,
    String search = '',
    String status = '',
    int regionId = -1,
  }) async {
    try {
      final params = {
        'page': page,
        if (search.isNotEmpty) 'search': search,
        if (status.isNotEmpty) 'status': status,
        ..._centerParams(centerId, regionId),
      };

      final response = await _dio.get(
        'cloud/center/$centerId/modules/',
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        final data = response.data;
        return {
          'success': true,
          'center': data['center'],
          'results': data['results'] ?? [],
          'count': data['count'] ?? 0,
          'totalPages': data['total_pages'] ?? 0,
          'currentPage': data['current_page'] ?? 1,
          'hasNext': data['has_next'] ?? false,
          'hasPrevious': data['has_previous'] ?? false,
          'activeCount': data['active_count'] ?? 0,
          'message':
              data['message'] ?? 'لیست ماژول‌های مرکز با موفقیت دریافت شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در دریافت ماژول‌های مرکز',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> getCenterModuleSelection({
    required int centerId,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.get(
        'cloud/center/$centerId/modules/select/',
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'center': response.data['center'],
          'selectableModules': response.data['selectable_modules'] ?? [],
          'activeCount': response.data['active_count'] ?? 0,
          'message':
              response.data['message'] ??
              'لیست ماژول‌های قابل انتخاب با موفقیت دریافت شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در دریافت ماژول‌های قابل انتخاب',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> createCenterModule({
    required int centerId,
    required Map<String, dynamic> data,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.post(
        'cloud/center/$centerId/modules/create/',
        data: data,
        queryParameters: params,
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          'success': true,
          'module': response.data['module'],
          'message':
              response.data['message'] ?? 'ماژول مرکز با موفقیت ایجاد شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ایجاد ماژول مرکز',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> updateCenterModule({
    required int moduleId,
    required Map<String, dynamic> data,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.put(
        'cloud/center/module/$moduleId/edit/',
        data: data,
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'module': response.data['module'],
          'message':
              response.data['message'] ?? 'ماژول مرکز با موفقیت ویرایش شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در ویرایش ماژول مرکز',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> deleteCenterModule({
    required int moduleId,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.delete(
        'cloud/center/module/$moduleId/delete/',
        queryParameters: params,
      );

      if (response.statusCode == 204 || response.statusCode == 200) {
        return {
          'success': true,
          'message': response.data?['message'] ?? 'ماژول مرکز با موفقیت حذف شد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در حذف ماژول مرکز',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> toggleCenterModule({
    required int moduleId,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.post(
        'cloud/center/module/$moduleId/toggle/',
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message':
              response.data['message'] ??
              'وضعیت ماژول مرکز با موفقیت تغییر کرد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در تغییر وضعیت ماژول مرکز',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // lib/app/services/services/cloud_service.dart

  // ============================================================
  //  📌 Set Center Manager
  // ============================================================

  Future<Map<String, dynamic>> setCenterManager({
    required int centerId,
    required int userId,
    int centerContextId = -1,
    int regionContextId = -1,
  }) async {
    try {
      final params = _centerParams(centerContextId, regionContextId);

      final response = await _dio.post(
        'cloud/centers/$centerId/set-manager/',
        data: {'user_id': userId},
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'manager_id': response.data['manager_id'],
          'manager_name': response.data['manager_name'],
          'old_manager_name': response.data['old_manager_name'],
          'old_manager_id': response.data['old_manager_id'],
          'message': response.data['message'] ?? 'مدیر با موفقیت تغییر کرد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در تغییر مدیر',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  //  📌 Set Region Manager
  // ============================================================

  Future<Map<String, dynamic>> setRegionManager({
    required int regionId,
    required int userId,
    int centerContextId = -1,
    int regionContextId = -1,
  }) async {
    try {
      final params = _centerParams(centerContextId, regionContextId);

      final response = await _dio.post(
        'cloud/regions/$regionId/set-manager/',
        data: {'user_id': userId},
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'manager_id': response.data['manager_id'],
          'manager_name': response.data['manager_name'],
          'old_manager_name': response.data['old_manager_name'],
          'old_manager_id': response.data['old_manager_id'],
          'message': response.data['message'] ?? 'مدیر با موفقیت تغییر کرد',
        };
      }
      return {
        'success': false,
        'error': 'خطا در تغییر مدیر',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> getUserAccessibleCenters() async {
    try {
      final response = await _dio.get('cloud/user-accessible-centers/');

      if (response.statusCode == 200) {
        final data = response.data;

        // تبدیل به لیست SelectionOption
        final List<SelectionOption> options = [];
        for (var item in data['options']) {
          options.add(
            SelectionOption(
              id: item['id'],
              regionId: item['region_id'],
              centerId: item['center_id'],
              title: item['title'],
              type: item['type'],
              primaryColor: item['primary_color'],
              role: item['role'],
            ),
          );
        }

        return {
          'success': true,
          'options': options,
          'total': data['total'],
          'hasMultiple': data['has_multiple'],
          'message': data['message'],
        };
      }

      return {'success': false, 'error': 'خطا در دریافت لیست مراکز و موسسه‌ها'};
    } on DioException catch (e) {
      return {'success': false, 'error': _extractErrorData(e)};
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  Future<Map<String, dynamic>> selectCenterModules({
    required int centerId,
    required Map<String, dynamic> selections,
    int regionId = -1,
  }) async {
    try {
      final params = _centerParams(centerId, regionId);

      final response = await _dio.post(
        'cloud/center/$centerId/modules/select/',
        data: selections,
        queryParameters: params,
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'createdCount': response.data['created_count'] ?? 0,
          'updatedCount': response.data['updated_count'] ?? 0,
          'message':
              response.data['message'] ??
              'ماژول‌های مرکز با موفقیت انتخاب شدند',
        };
      }
      return {
        'success': false,
        'error': 'خطا در انتخاب ماژول‌های مرکز',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'error': _extractErrorData(e),
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }
}
