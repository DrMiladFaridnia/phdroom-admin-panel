// lib/app/services/services/comment/comment_service.dart
//
// ResponseInterceptor پوشش {success,data} را باز می‌کند؛ پس response.data
// مستقیماً payload است (لیست / آبجکت)، نه کل envelope.

import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/response_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/comments/models/comment/comment_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class CommentService {
  final ApiClient _apiClient = ApiClient();

  static const String _base = '/api/v1/comments';

  List<CommentItem> _parseList(dynamic raw) {
    final list = <CommentItem>[];
    final source = raw is Map ? raw['data'] ?? raw['results'] : raw;
    if (source is List) {
      for (final item in source) {
        if (item is Map<String, dynamic>) {
          list.add(CommentItem.fromJson(item));
        } else if (item is Map) {
          list.add(CommentItem.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return list;
  }

  ContentLikeState? _parseLike(dynamic raw) {
    final map = raw is Map<String, dynamic>
        ? raw
        : raw is Map
            ? Map<String, dynamic>.from(raw)
            : null;
    if (map == null) return null;
    final payload = map['data'] is Map
        ? Map<String, dynamic>.from(map['data'] as Map)
        : map;
    if (!payload.containsKey('liked') && !payload.containsKey('likes_count')) {
      return null;
    }
    return ContentLikeState.fromJson(payload);
  }

  CommentItem? _parseComment(dynamic raw) {
    final map = raw is Map<String, dynamic>
        ? raw
        : raw is Map
            ? Map<String, dynamic>.from(raw)
            : null;
    if (map == null) return null;
    final payload = map['data'] is Map
        ? Map<String, dynamic>.from(map['data'] as Map)
        : map;
    if (!payload.containsKey('id') || !payload.containsKey('comment')) {
      return null;
    }
    return CommentItem.fromJson(payload);
  }

  Future<Map<String, dynamic>> listApproved({
    required String moduleName,
    required int targetId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/',
        queryParameters: {
          'module_name': moduleName,
          'target_id': targetId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': _parseList(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> likeState({
    required String moduleName,
    required int targetId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/likes/',
        queryParameters: {
          'module_name': moduleName,
          'target_id': targetId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        final state = _parseLike(data);
        if (state != null) return {'success': true, 'data': state};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> toggleLike({
    required String moduleName,
    required int targetId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/likes/toggle/',
        data: {
          'module_name': moduleName,
          'target_id': targetId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        final state = _parseLike(data);
        if (state != null) {
          return {
            'success': true,
            'data': state,
            'message': ResponseHelper.getMessage(data),
          };
        }
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  ContentBookmarkState? _parseBookmarkState(dynamic raw) {
    final map = raw is Map<String, dynamic>
        ? raw
        : raw is Map
            ? Map<String, dynamic>.from(raw)
            : null;
    if (map == null) return null;
    final payload = map['data'] is Map
        ? Map<String, dynamic>.from(map['data'] as Map)
        : map;
    if (!payload.containsKey('saved') && !payload.containsKey('target_id')) {
      return null;
    }
    return ContentBookmarkState.fromJson(payload);
  }

  List<ContentBookmarkItem> _parseBookmarks(dynamic raw) {
    final list = <ContentBookmarkItem>[];
    final source = raw is Map ? (raw['data'] ?? raw['results'] ?? raw) : raw;
    if (source is List) {
      for (final item in source) {
        if (item is Map<String, dynamic>) {
          list.add(ContentBookmarkItem.fromJson(item));
        } else if (item is Map) {
          list.add(
            ContentBookmarkItem.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    return list;
  }

  Future<Map<String, dynamic>> listBookmarks({String? moduleName}) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/bookmarks/',
        queryParameters: {
          if (moduleName != null && moduleName.isNotEmpty)
            'module_name': moduleName,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {'success': true, 'data': _parseBookmarks(data)};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> bookmarkState({
    required String moduleName,
    required int targetId,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/bookmarks/state/',
        queryParameters: {
          'module_name': moduleName,
          'target_id': targetId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        final state = _parseBookmarkState(data);
        if (state != null) return {'success': true, 'data': state};
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> toggleBookmark({
    required String moduleName,
    required int targetId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/bookmarks/toggle/',
        data: {
          'module_name': moduleName,
          'target_id': targetId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        final state = _parseBookmarkState(data);
        if (state != null) {
          return {
            'success': true,
            'data': state,
            'message': ResponseHelper.getMessage(data),
          };
        }
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> create({
    required String moduleName,
    required int targetId,
    required String comment,
    int? parentId,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        '$_base/',
        data: {
          'module_name': moduleName,
          'target_id': targetId,
          'comment': comment,
          if (parentId != null) 'parent_id': parentId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {
          'success': true,
          'data': _parseComment(data),
          'message': ResponseHelper.getMessage(data),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> adminList({
    String? moduleName,
    String? status,
    int? targetId,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final response = await _apiClient.dio.get(
        '$_base/admin/',
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          if (moduleName != null && moduleName.isNotEmpty)
            'module_name': moduleName,
          if (status != null && status.isNotEmpty) 'status': status,
          if (targetId != null) 'target_id': targetId,
        },
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        final map = data is Map<String, dynamic>
            ? data
            : data is Map
                ? Map<String, dynamic>.from(data)
                : <String, dynamic>{};
        final results = _parseList(map['results'] ?? map);
        return {
          'success': true,
          'data': results,
          'count': map['count'] ?? results.length,
          'total_pages': map['total_pages'] ?? 1,
          'current_page': map['current_page'] ?? page,
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> setStatus({
    required int commentId,
    required String status,
  }) async {
    try {
      final response = await _apiClient.dio.patch(
        '$_base/admin/$commentId/status/',
        data: {'status': status},
      );
      final data = response.data;
      if (ResponseHelper.isSuccess(data)) {
        return {
          'success': true,
          'data': _parseComment(data),
          'message': ResponseHelper.getMessage(data),
        };
      }
      return {'success': false, 'error': ResponseHelper.getMessage(data)};
    } on DioException catch (e) {
      return _fail(e);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Map<String, dynamic> _fail(DioException e) {
    final apiError = e.apiError;
    final message = apiError?.getFirstErrorMessage() ?? 'خطا در ارتباط با سرور';
    return {'success': false, 'error': message, 'message': message};
  }
}
