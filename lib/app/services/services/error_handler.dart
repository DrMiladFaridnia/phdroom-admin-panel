// lib/app/services/error_handler.dart

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';

class ErrorHandler {
  static final ErrorHandler _instance = ErrorHandler._internal();
  factory ErrorHandler() => _instance;
  ErrorHandler._internal();

  void handleError(
    BuildContext context,
    dynamic error, {
    String? fallbackMessage,
  }) {
    final messages = _extractAllErrorMessages(error);

    if (messages.isNotEmpty) {
      for (var msg in messages) {
        ToastService().showError(context, msg);
      }
    } else {
      ToastService().showError(
        context,
        fallbackMessage ?? 'خطا در انجام عملیات',
      );
    }
  }

  List<String> _extractAllErrorMessages(dynamic error) {
    final List<String> results = [];

    if (error == null) return results;

    if (error is Map<String, dynamic>) {
      if (error.containsKey('errors')) {
        final errors = error['errors'];
        results.addAll(_extractFromErrors(errors));
        if (results.isNotEmpty) return results;
      }

      if (error.containsKey('detail')) {
        final detail = error['detail'];
        if (detail is String && detail.isNotEmpty) {
          results.add(detail);
          return results;
        }
        if (detail is List) {
          for (var item in detail) {
            if (item is String && item.isNotEmpty) {
              results.add(item);
            } else if (item != null) {
              results.add(item.toString());
            }
          }
          return results;
        }
      }

      if (error.containsKey('message')) {
        final message = error['message'];
        if (message is String && message.isNotEmpty) {
          results.add(message);
          return results;
        }
        if (message is List) {
          for (var item in message) {
            if (item is String && item.isNotEmpty) {
              results.add(item);
            } else if (item != null) {
              results.add(item.toString());
            }
          }
          return results;
        }
      }

      if (error.containsKey('error')) {
        final err = error['error'];
        if (err is String && err.isNotEmpty) {
          results.add(err);
          return results;
        }
        if (err is List) {
          for (var item in err) {
            if (item is String && item.isNotEmpty) {
              results.add(item);
            } else if (item != null) {
              results.add(item.toString());
            }
          }
          return results;
        }
      }

      if (error.containsKey('non_field_errors')) {
        final nonFieldErrors = error['non_field_errors'];
        if (nonFieldErrors is List) {
          for (var item in nonFieldErrors) {
            if (item is String && item.isNotEmpty) {
              results.add(item);
            } else if (item != null) {
              results.add(item.toString());
            }
          }
          return results;
        }
        if (nonFieldErrors is String && nonFieldErrors.isNotEmpty) {
          results.add(nonFieldErrors);
          return results;
        }
      }

      final possibleKeys = [
        'status_code',
        'statusCode',
        'error_message',
        'errorMessage',
        'msg',
      ];
      for (var key in possibleKeys) {
        if (error.containsKey(key)) {
          final value = error[key];
          if (value is String && value.isNotEmpty) {
            results.add(value);
            return results;
          }
          if (value is List) {
            for (var item in value) {
              if (item is String && item.isNotEmpty) {
                results.add(item);
              } else if (item != null) {
                results.add(item.toString());
              }
            }
            return results;
          }
        }
      }

      for (var key in error.keys) {
        final value = error[key];
        if (value is String && value.isNotEmpty && value.length > 3) {
          results.add(value);
          return results;
        }
      }

      results.add(error.toString());
      return results;
    }

    if (error is List) {
      for (var item in error) {
        if (item is String && item.isNotEmpty) {
          results.add(item);
        } else if (item is Map) {
          results.addAll(_extractAllErrorMessages(item));
        } else if (item != null) {
          results.add(item.toString());
        }
      }
      return results;
    }

    if (error is String) {
      if (error.contains('\n')) {
        final lines = error.split('\n');
        for (var line in lines) {
          final trimmed = line.trim();
          if (trimmed.isNotEmpty) {
            final cleaned = trimmed.replaceFirst(RegExp(r'^[•\-]\s*'), '');
            results.add(cleaned);
          }
        }
        return results;
      }

      if (error.contains('•')) {
        final parts = error.split('•');
        for (var part in parts) {
          final trimmed = part.trim();
          if (trimmed.isNotEmpty) {
            results.add(trimmed);
          }
        }
        return results;
      }

      results.add(error);
      return results;
    }

    if (error.toString().contains('DioException')) {
      try {
        final response = error.response;
        if (response != null && response.data != null) {
          return _extractAllErrorMessages(response.data);
        }
      } catch (_) {}
      results.add('خطا در ارتباط با سرور');
      return results;
    }

    if (error != null) {
      results.add(error.toString());
    }

    return results;
  }

  List<String> _extractFromErrors(dynamic errors) {
    final List<String> results = [];

    if (errors == null) return results;

    if (errors is Map) {
      errors.forEach((key, value) {
        if (value is List) {
          for (var item in value) {
            if (item is String && item.isNotEmpty) {
              results.add(item);
            } else if (item != null) {
              results.add(item.toString());
            }
          }
        } else if (value is String) {
          if (value.isNotEmpty) {
            results.add(value);
          }
        } else if (value is Map) {
          results.addAll(_extractFromErrors(value));
        } else if (value != null) {
          results.add(value.toString());
        }
      });
      return results;
    }

    if (errors is List) {
      for (var item in errors) {
        if (item is String && item.isNotEmpty) {
          results.add(item);
        } else if (item is Map) {
          results.addAll(_extractFromErrors(item));
        } else if (item != null) {
          results.add(item.toString());
        }
      }
      return results;
    }

    if (errors is String && errors.isNotEmpty) {
      if (errors.contains('\n')) {
        final lines = errors.split('\n');
        for (var line in lines) {
          final trimmed = line.trim();
          if (trimmed.isNotEmpty) {
            results.add(trimmed);
          }
        }
        return results;
      }
      results.add(errors);
      return results;
    }

    if (errors != null) {
      results.add(errors.toString());
    }

    return results;
  }

  bool hasErrors(dynamic error) {
    if (error is Map<String, dynamic>) {
      return error.containsKey('errors') && error['errors'] != null;
    }
    return false;
  }

  int getErrorCount(dynamic error) {
    final messages = _extractAllErrorMessages(error);
    return messages.length;
  }
}
