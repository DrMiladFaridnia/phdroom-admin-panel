import 'dart:convert';

/// نشست موجود را با توکن داخل URL عوض نکن، مگر همان کاربر باشد
/// یا هنوز نشستی ذخیره نشده باشد.
bool shouldAcceptSiteHandoff({
  required String? existingAccess,
  required String? existingUserType,
  required String incomingAccess,
  required String? incomingUserType,
}) {
  final existing = existingAccess?.trim() ?? '';
  if (existing.isEmpty) return true;
  final current = authSubject(existing, existingUserType);
  final incoming = authSubject(incomingAccess, incomingUserType);
  if (current == null || incoming == null) return false;
  return current == incoming;
}

/// `user_type:user_id` از payload توکن، بدون بررسی امضا.
String? authSubject(String token, String? hint) {
  final payload = decodeJwtPayload(token);
  if (payload == null) return null;
  final id = payload['user_id'] ?? payload['userId'] ?? payload['sub'];
  if (id == null) return null;
  final type = (payload['user_type'] ?? hint ?? '').toString();
  return '$type:${id.toString()}';
}

Map<String, dynamic>? decodeJwtPayload(String token) {
  final parts = token.split('.');
  if (parts.length < 2 || parts[1].isEmpty) return null;
  try {
    var segment = parts[1];
    final mod = segment.length % 4;
    if (mod != 0) {
      segment += '=' * (4 - mod);
    }
    final json = jsonDecode(utf8.decode(base64Url.decode(segment)));
    if (json is Map) return Map<String, dynamic>.from(json);
  } catch (_) {
    return null;
  }
  return null;
}
