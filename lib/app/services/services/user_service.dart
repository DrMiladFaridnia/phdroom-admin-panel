// lib/app/services/services/user_service.dart

import 'package:dio/dio.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'dart:convert'; // ✅ برای jsonEncode

class UserService {
  final Dio _dio = ApiClient().dio;

  // ============================================================
  // 📌 Helper برای استخراج پیام خطا از DioException
  // ============================================================
  /// envelope بک‌اند همیشه `errors: null` دارد؛ نباید به توست «null» برسد.
  bool _isBlankErrorText(Object? value) {
    if (value == null) return true;
    final text = value.toString().trim();
    if (text.isEmpty) return true;
    final lower = text.toLowerCase();
    return lower == 'null' || lower == 'none' || lower == 'nil';
  }

  String _coerceErrorText(Object? value, {String fallback = 'خطا در عملیات'}) {
    if (_isBlankErrorText(value)) return fallback;
    if (value is String) return value.trim();
    if (value is Map) {
      return _extractFirstErrorMessage(
        value,
        message: value['message'] ?? value['detail'],
      );
    }
    return value.toString().trim();
  }

  dynamic _extractErrorData(DioException e) {
    final apiErr = e.error;
    if (apiErr is ApiError && !_isBlankErrorText(apiErr.message)) {
      if (apiErr.errors != null && apiErr.errors!.isNotEmpty) {
        return <String, dynamic>{
          'message': apiErr.message,
          'errors': apiErr.errors,
        };
      }
      return apiErr.message;
    }

    final raw = e.response?.data;
    if (raw is Map) {
      final data = Map<String, dynamic>.from(raw);
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        return data;
      }
      for (final key in const ['message', 'detail', 'error']) {
        final value = data[key];
        if (!_isBlankErrorText(value)) return value.toString().trim();
      }
      if (!_isBlankErrorText(errors)) return errors;
    } else if (!_isBlankErrorText(raw)) {
      return raw.toString().trim();
    }
    return e.friendlyMessage;
  }

  /// استخراج اولین پیام خطا از Map خطاها.
  ///
  /// بک‌اند ظرفیت‌ها را به شکل `errors: {'code': ...}` + `message` فارسی
  /// می‌فرستد؛ بی‌`message` این تابع همان کد انگلیسی را روی توست می‌برد.
  String _extractFirstErrorMessage(Map errors, {Object? message}) {
    return CommerceErrorHandler.formErrorText(
      message,
      errors,
      fallback: 'خطا در عملیات',
    );
  }

  /// استخراج پیام خطا از پاسخ سرور
  String _extractErrorMessage(dynamic responseData) {
    if (responseData == null) return 'خطا در عملیات';

    if (responseData is Map<String, dynamic>) {
      // ✅ بررسی errors (ساختار DRF)
      if (responseData.containsKey('errors')) {
        final errors = responseData['errors'];
        if (errors is Map) {
          // اولین خطا را پیدا کن
          for (var entry in errors.entries) {
            final value = entry.value;
            if (value is List && value.isNotEmpty) {
              return value.first.toString();
            }
            if (value is String && value.trim().isNotEmpty) {
              return value;
            }
          }
          return errors.toString();
        }
        if (errors is List && errors.isNotEmpty) {
          return errors.first.toString();
        }
        return errors.toString();
      }

      // ✅ بررسی detail
      if (responseData.containsKey('detail')) {
        return responseData['detail'].toString();
      }

      // ✅ بررسی message
      if (responseData.containsKey('message')) {
        return responseData['message'].toString();
      }

      // ✅ بررسی error
      if (responseData.containsKey('error')) {
        return responseData['error'].toString();
      }

      // ✅ بررسی فیلدهای خاص (name, email, phone_number, ...)
      for (var entry in responseData.entries) {
        final value = entry.value;
        if (value is List && value.isNotEmpty) {
          return value.first.toString();
        }
        if (value is String && value.trim().isNotEmpty) {
          return value;
        }
      }
    }

    return responseData.toString();
  }

  // ============================================================
  // 📌 دریافت لیست کاربران
  // ============================================================
  Future<Map<String, dynamic>> getUsers({
    int page = 1,
    String query = '',
    int centerId = -1,
    int regionId = -1,
    int pageSize = 10,
    CancelToken? cancelToken,
    Duration? receiveTimeout,
  }) async {
    try {
      final response = await _dio.get(
        '/accounts/users/',
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          if (query.isNotEmpty) 'q': query,
          'center_id': centerId,
          'region_id': regionId,
        },
        cancelToken: cancelToken,
        options: receiveTimeout == null
            ? null
            : Options(receiveTimeout: receiveTimeout),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        final results = (data['results'] as List).map((json) {
          if (!json.containsKey('role_display')) {
            json['role_display'] = '—';
          }
          return UserModel.fromJson(json);
        }).toList();

        return {
          'success': true,
          'results': results,
          'count': data['count'] ?? 0,
          'totalPages': data['total_pages'] ?? 1,
          'currentPage': data['current_page'] ?? 1,
          'hasNext': data['has_next'] ?? false,
          'hasPrevious': data['has_previous'] ?? false,
        };
      }
      return {
        'success': false,
        'error': 'خطا در دریافت کاربران',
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
  // 📌 بررسی کد ملی
  // ============================================================
  Future<Map<String, dynamic>> checkNationalCode(
    String nationalCode, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final response = await _dio.post(
        '/accounts/users/check-national-code/',
        data: {'national_code': nationalCode},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {
        'success': false,
        'error': response.data?['message'] ?? 'خطا در بررسی کد ملی',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      final errorData = _extractErrorData(e);

      if (errorData is Map<String, dynamic> &&
          errorData.containsKey('errors')) {
        return {
          'success': false,
          'error': errorData,
          'errors': errorData['errors'],
          'statusCode': e.response?.statusCode,
        };
      }

      return {
        'success': false,
        'error': errorData,
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 دریافت اطلاعات کامل کاربر برای فرم ویرایش
  // ============================================================
  Future<Map<String, dynamic>> getUserDetail(
    int id, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final response = await _dio.get(
        '/accounts/users/$id/edit/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        final raw = response.data;
        final data = (raw is Map && raw.containsKey('data'))
            ? raw['data']
            : raw;
        return {'success': true, 'data': data};
      }
      return {
        'success': false,
        'error': 'خطا در دریافت اطلاعات کاربر',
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
  // 📌 دریافت اطلاعات یک کاربر (ساده)
  // ============================================================
  Future<UserModel?> getUser(
    int id, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final result = await getUserDetail(
        id,
        centerId: centerId,
        regionId: regionId,
      );
      if (result['success'] && result['data'] != null) {
        return UserModel.fromJson(result['data']);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ============================================================
  // 📌 ایجاد کاربر جدید (با آواتار)
  // ============================================================
  Future<Map<String, dynamic>> createUser(
    Map<String, dynamic> data, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final formData = FormData();

      data.forEach((key, value) {
        if (key == 'avatar' || key == 'resume_file' || value == null) return;
        if (key == 'specialties' || key == 'branch_ids' || key == 'roles') {
          if (value is List && value.isNotEmpty) {
            for (final item in value) {
              formData.fields.add(MapEntry(key, item.toString()));
            }
          }
          return;
        }
        formData.fields.add(MapEntry(key, value.toString()));
      });

      final avatar = data['avatar'];
      if (avatar != null) {
        if (avatar is File) {
          formData.files.add(
            MapEntry('avatar', await MultipartFile.fromFile(avatar.path)),
          );
        } else if (avatar is Uint8List) {
          formData.files.add(
            MapEntry(
              'avatar',
              MultipartFile.fromBytes(avatar, filename: 'avatar.png'),
            ),
          );
        }
      }

      final resume = data['resume_file'];
      if (resume != null) {
        try {
          final path = (resume as dynamic).path as String?;
          final bytes = (resume as dynamic).bytes as Uint8List?;
          final name = ((resume as dynamic).name as String?) ?? 'resume.bin';
          if (resume is File) {
            formData.files.add(
              MapEntry('resume_file', await MultipartFile.fromFile(resume.path)),
            );
          } else if (path != null && path.isNotEmpty) {
            formData.files.add(
              MapEntry(
                'resume_file',
                await MultipartFile.fromFile(path, filename: name),
              ),
            );
          } else if (bytes != null) {
            formData.files.add(
              MapEntry(
                'resume_file',
                MultipartFile.fromBytes(bytes, filename: name),
              ),
            );
          }
        } catch (_) {}
      }

      final response = await _dio.post(
        '/accounts/users/create/',
        data: formData,
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          'success': true,
          'user': UserModel.fromJson(response.data),
          'message': response.data['detail'] ?? 'کاربر با موفقیت ایجاد شد',
        };
      }
      return {
        'success': false,
        'error': _extractErrorMessage(response.data),
        'errors': response.data?['errors'],
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      final errorData = _extractErrorData(e);

      if (errorData is Map<String, dynamic>) {
        if (errorData.containsKey('errors')) {
          final errors = errorData['errors'];
          if (errors is Map) {
            return {
              'success': false,
              'error': _extractFirstErrorMessage(
                errors,
                message: errorData['message'],
              ),
              'errors': errors,
              'statusCode': e.response?.statusCode,
            };
          }
          return {
            'success': false,
            'error': errors.toString(),
            'errors': errors,
            'statusCode': e.response?.statusCode,
          };
        }
        if (errorData.containsKey('detail')) {
          return {
            'success': false,
            'error': errorData['detail'].toString(),
            'statusCode': e.response?.statusCode,
          };
        }
        if (errorData.containsKey('message')) {
          return {
            'success': false,
            'error': errorData['message'].toString(),
            'statusCode': e.response?.statusCode,
          };
        }
        return {
          'success': false,
          'error': errorData.toString(),
          'data': errorData,
          'statusCode': e.response?.statusCode,
        };
      }

      return {
        'success': false,
        'error': errorData?.toString() ?? 'خطا در ایجاد کاربر',
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 ویرایش کاربر (با آواتار)
  // ============================================================
  Future<Map<String, dynamic>> updateUser(
    int id,
    Map<String, dynamic> data, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      // ✅ لاگ برای دیباگ
      print('===== شروع ویرایش کاربر =====');
      print('User ID: $id');
      print('centerId: $centerId, regionId: $regionId');
      print('داده‌های ارسالی:');
      data.forEach((key, value) {
        if (key == 'avatar' || key == 'resume_file') {
          print('  $key: [FILE] (${value.runtimeType})');
        } else {
          print('  $key: $value (${value.runtimeType})');
        }
      });
      print('==================================');

      final formData = FormData();

      data.forEach((key, value) {
        if (key != 'avatar' && key != 'resume_file') {
          if (value != null) {
            // ✅ roles باید به صورت چند فیلد جدا با کلید یکسان ارسال شود
            // نه یک رشته‌ی JSON، چون ListField در DRF برای
            // multipart/form-data از QueryDict.getlist() استفاده می‌کند
            // و یک رشته‌ی JSON تکی را نمی‌تواند به لیست اعداد تبدیل کند
            // (باعث خطای "A valid integer is required" می‌شود).
            if (key == 'roles' ||
                key == 'specialties' ||
                key == 'branch_ids') {
              if (value is List && value.isNotEmpty) {
                for (final item in value) {
                  formData.fields.add(MapEntry(key, item.toString()));
                }
                print('✅ $key به صورت فیلدهای جدا ارسال شد: $value');
              } else if (key == 'specialties' || key == 'branch_ids') {
                // Explicit empty list → send nothing; serializer leaves unset.
                print('✅ $key خالی است، هیچ فیلدی ارسال نمی‌شود');
              } else {
                // roles خالی: بک‌اند وقتی کلید نباشد → []
                print('✅ roles خالی است، هیچ فیلدی ارسال نمی‌شود');
              }
            } else {
              formData.fields.add(MapEntry(key, value.toString()));
            }
          } else {
            print('⚠️ فیلد $key null است و ارسال نمی‌شود');
          }
        }
      });

      final avatar = data['avatar'];
      if (avatar != null) {
        if (avatar is File) {
          formData.files.add(
            MapEntry('avatar', await MultipartFile.fromFile(avatar.path)),
          );
          print('✅ آواتار از فایل اضافه شد');
        } else if (avatar is Uint8List) {
          formData.files.add(
            MapEntry(
              'avatar',
              MultipartFile.fromBytes(avatar, filename: 'avatar.png'),
            ),
          );
          print('✅ آواتار از bytes اضافه شد');
        }
      }

      final resume = data['resume_file'];
      if (resume != null) {
        if (resume is File) {
          formData.files.add(
            MapEntry('resume_file', await MultipartFile.fromFile(resume.path)),
          );
        } else if (resume is Uint8List) {
          formData.files.add(
            MapEntry(
              'resume_file',
              MultipartFile.fromBytes(resume, filename: 'resume.bin'),
            ),
          );
        } else {
          // PlatformFile از file_picker
          try {
            final path = (resume as dynamic).path as String?;
            final bytes = (resume as dynamic).bytes as Uint8List?;
            final name = ((resume as dynamic).name as String?) ?? 'resume.bin';
            if (path != null && path.isNotEmpty) {
              formData.files.add(
                MapEntry('resume_file', await MultipartFile.fromFile(path, filename: name)),
              );
            } else if (bytes != null) {
              formData.files.add(
                MapEntry(
                  'resume_file',
                  MultipartFile.fromBytes(bytes, filename: name),
                ),
              );
            }
          } catch (_) {}
        }
      }

      print('✅ درخواست به سرور ارسال می‌شود...');
      final response = await _dio.put(
        '/accounts/users/$id/edit/',
        data: formData,
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      print('✅ پاسخ از سرور: statusCode=${response.statusCode}');
      print('پاسخ: ${response.data}');

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': response.data['detail'] ?? 'کاربر با موفقیت ویرایش شد',
        };
      }

      return {
        'success': false,
        'error': _extractErrorMessage(response.data),
        'errors': response.data?['errors'],
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      print('❌ خطای Dio:');
      print('  statusCode: ${e.response?.statusCode}');
      print('  data: ${e.response?.data}');
      print('  message: ${e.message}');

      final errorData = _extractErrorData(e);

      if (errorData is Map<String, dynamic>) {
        if (errorData.containsKey('errors')) {
          final errors = errorData['errors'];
          if (errors is Map) {
            return {
              'success': false,
              'error': _extractFirstErrorMessage(
                errors,
                message: errorData['message'],
              ),
              'errors': errors,
              'statusCode': e.response?.statusCode,
            };
          }
          return {
            'success': false,
            'error': errors.toString(),
            'errors': errors,
            'statusCode': e.response?.statusCode,
          };
        }
        if (errorData.containsKey('detail')) {
          return {
            'success': false,
            'error': errorData['detail'].toString(),
            'statusCode': e.response?.statusCode,
          };
        }
        if (errorData.containsKey('message')) {
          return {
            'success': false,
            'error': errorData['message'].toString(),
            'statusCode': e.response?.statusCode,
          };
        }
        return {
          'success': false,
          'error': errorData.toString(),
          'data': errorData,
          'statusCode': e.response?.statusCode,
        };
      }

      return {
        'success': false,
        'error': errorData?.toString() ?? 'خطا در ویرایش کاربر',
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      print('❌ خطای غیرمنتظره: $e');
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 تغییر رمز کاربر
  // ============================================================
  Future<Map<String, dynamic>> changePassword(
    int id,
    String password1,
    String password2, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final response = await _dio.post(
        '/accounts/users/$id/password/',
        data: {'password1': password1, 'password2': password2},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': response.data['detail'] ?? 'رمز با موفقیت تغییر کرد',
        };
      }
      return {
        'success': false,
        'error': _extractErrorMessage(response.data),
        'errors': response.data?['errors'],
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      final errorData = _extractErrorData(e);

      if (errorData is Map<String, dynamic>) {
        if (errorData.containsKey('errors')) {
          final errors = errorData['errors'];
          if (errors is Map) {
            return {
              'success': false,
              'error': _extractFirstErrorMessage(
                errors,
                message: errorData['message'],
              ),
              'errors': errors,
              'statusCode': e.response?.statusCode,
            };
          }
          return {
            'success': false,
            'error': errors.toString(),
            'errors': errors,
            'statusCode': e.response?.statusCode,
          };
        }
        if (errorData.containsKey('detail')) {
          return {
            'success': false,
            'error': errorData['detail'].toString(),
            'statusCode': e.response?.statusCode,
          };
        }
        if (errorData.containsKey('message')) {
          return {
            'success': false,
            'error': errorData['message'].toString(),
            'statusCode': e.response?.statusCode,
          };
        }
        return {
          'success': false,
          'error': errorData.toString(),
          'data': errorData,
          'statusCode': e.response?.statusCode,
        };
      }

      return {
        'success': false,
        'error': errorData?.toString() ?? 'خطا در تغییر رمز',
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 حذف کاربر
  // ============================================================
  Future<Map<String, dynamic>> deleteUser(
    int id, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final response = await _dio.delete(
        '/accounts/users/$id/delete/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        final body = response.data;
        final msg = body is Map
            ? (body['message'] ?? body['detail'])
            : null;
        return {
          'success': true,
          'message': _coerceErrorText(msg, fallback: 'کاربر با موفقیت حذف شد'),
        };
      }

      return {
        'success': false,
        'error': 'خطا در حذف کاربر (کد وضعیت: ${response.statusCode})',
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      // success=false از اینترسپتور به‌صورت DioException می‌آید
      final errorData = _extractErrorData(e);
      return {
        'success': false,
        'error': _coerceErrorText(errorData, fallback: 'خطا در حذف کاربر'),
        if (errorData is Map && errorData['errors'] is Map)
          'errors': errorData['errors'],
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره در حذف کاربر'};
    }
  }

  // ============================================================
  // 📌 افزودن نقش به کاربر
  // ============================================================
  Future<Map<String, dynamic>> addUserRole(
    String nationalCode,
    int roleId, {
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final response = await _dio.post(
        '/accounts/users/add-role/',
        data: {'national_code': nationalCode, 'role_id': roleId},
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        final responseData = data['data'] ?? data;

        if (responseData['need_selection'] == true) {
          return {
            'success': true,
            'need_selection': true,
            'mode': responseData['mode'] ?? 'center',
            'national_code': responseData['national_code'] ?? nationalCode,
            'role_id': responseData['role_id'] ?? roleId,
            'user_id': responseData['user_id'],
            'message':
                responseData['message'] ?? 'لطفاً مرکز/موسسه را انتخاب کنید',
          };
        }

        return {
          'success': true,
          'message': data['detail'] ?? 'نقش با موفقیت اضافه شد',
        };
      }
      return {
        'success': false,
        'error': _extractErrorMessage(response.data),
        'errors': response.data?['errors'],
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      final errorData = _extractErrorData(e);

      if (errorData is Map<String, dynamic>) {
        if (errorData.containsKey('errors')) {
          final errors = errorData['errors'];
          if (errors is Map) {
            return {
              'success': false,
              'error': _extractFirstErrorMessage(
                errors,
                message: errorData['message'],
              ),
              'errors': errors,
              'statusCode': e.response?.statusCode,
            };
          }
          return {
            'success': false,
            'error': errors.toString(),
            'errors': errors,
            'statusCode': e.response?.statusCode,
          };
        }
        if (errorData.containsKey('detail')) {
          return {
            'success': false,
            'error': errorData['detail'].toString(),
            'statusCode': e.response?.statusCode,
          };
        }
        if (errorData.containsKey('message')) {
          return {
            'success': false,
            'error': errorData['message'].toString(),
            'statusCode': e.response?.statusCode,
          };
        }
        return {
          'success': false,
          'error': errorData.toString(),
          'data': errorData,
          'statusCode': e.response?.statusCode,
        };
      }

      return {
        'success': false,
        'error': errorData?.toString() ?? 'خطا در افزودن نقش',
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // ============================================================
  // 📌 ذخیره نقش با مرکز/منطقه
  // ============================================================
  Future<Map<String, dynamic>> saveRoleWithCenter({
    required String mode,
    required String nationalCode,
    required int roleId,
    required int userId,
    int? selectedRegion,
    int? selectedCenter,
    int centerId = -1,
    int regionId = -1,
  }) async {
    try {
      final data = {
        'mode': mode,
        'national_code': nationalCode,
        'role_id': roleId,
        'user_id': userId,
        if (selectedRegion != null) 'selected_region': selectedRegion,
        if (selectedCenter != null) 'selected_center': selectedCenter,
      };

      final response = await _dio.post(
        '/accounts/users/save-role-center/',
        data: data,
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': response.data['detail'] ?? 'نقش با موفقیت اضافه شد',
        };
      }
      return {
        'success': false,
        'error': _extractErrorMessage(response.data),
        'errors': response.data?['errors'],
        'statusCode': response.statusCode,
      };
    } on DioException catch (e) {
      final errorData = _extractErrorData(e);

      if (errorData is Map<String, dynamic>) {
        if (errorData.containsKey('errors')) {
          final errors = errorData['errors'];
          if (errors is Map) {
            return {
              'success': false,
              'error': _extractFirstErrorMessage(
                errors,
                message: errorData['message'],
              ),
              'errors': errors,
              'statusCode': e.response?.statusCode,
            };
          }
          return {
            'success': false,
            'error': errors.toString(),
            'errors': errors,
            'statusCode': e.response?.statusCode,
          };
        }
        if (errorData.containsKey('detail')) {
          return {
            'success': false,
            'error': errorData['detail'].toString(),
            'statusCode': e.response?.statusCode,
          };
        }
        if (errorData.containsKey('message')) {
          return {
            'success': false,
            'error': errorData['message'].toString(),
            'statusCode': e.response?.statusCode,
          };
        }
        return {
          'success': false,
          'error': errorData.toString(),
          'data': errorData,
          'statusCode': e.response?.statusCode,
        };
      }

      return {
        'success': false,
        'error': errorData?.toString() ?? 'خطا در ذخیره نقش',
        'statusCode': e.response?.statusCode,
      };
    } catch (e) {
      return {'success': false, 'error': 'خطای غیرمنتظره: ${e.toString()}'};
    }
  }

  // lib/app/services/services/user_service.dart

  // ============================================================
  // 📌 دریافت نقش‌های یک کاربر خاص
  // ============================================================
  Future<List<RoleModel>> getUserRoles(int userId) async {
    try {
      final response = await _dio.get('/accounts/users/$userId/roles/');

      if (response.statusCode == 200) {
        final data = response.data;
        // اگر پاسخ به صورت { "results": [...] } باشد
        if (data is Map && data.containsKey('results')) {
          final results = data['results'] as List;
          return results.map((json) => RoleModel.fromJson(json)).toList();
        }
        // اگر پاسخ مستقیم لیست باشد
        if (data is List) {
          return data.map((json) => RoleModel.fromJson(json)).toList();
        }
        return [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // ============================================================
  // 📌 دریافت کاربران بر اساس نقش (برای دیالوگ تغییر مسئول)
  // `roleId` اختیاری است: اگر نقشِ متصل به گردش‌کارِ همین پرونده
  // (WorkflowStep.role) معلوم باشد، به‌جای `role` کد سراسری، همان شناسه
  // دقیق فرستاده می‌شود تا فهرست کاندیداها با نقشِ انتخاب‌شده در
  // ورک‌فلو همان پرونده هم‌راستا بماند.
  // ============================================================
  Future<Map<String, dynamic>> getUsersByRole({
    String? role,
    int? roleId,
    required int centerId,
    required int regionId,
  }) async {
    try {
      final response = await _dio.get(
        '/accounts/users/by-role/',
        queryParameters: {
          if (role != null) 'role': role,
          if (roleId != null) 'role_id': roleId,
          'center_id': centerId,
          'region_id': regionId,
          'is_active': true,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        final results = (data['results'] as List)
            .map((json) => UserModel.fromJson(json))
            .toList();

        return {'success': true, 'users': results, 'count': data['count'] ?? 0};
      }

      return {
        'success': false,
        'error': 'خطا در دریافت کاربران',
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
  // 📌 دریافت اطلاعات کاربر جاری
  // ============================================================
  Future<Map<String, dynamic>> getCurrentUser() async {
    try {
      final response = await _dio.get('/accounts/users/me/');
      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {
        'success': false,
        'error': 'خطا در دریافت اطلاعات کاربر',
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
