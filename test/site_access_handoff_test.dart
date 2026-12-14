import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/core/utils/site_access_handoff.dart';

String _jwt(Map<String, dynamic> payload) {
  final body = base64Url.encode(utf8.encode(jsonEncode(payload)));
  return 'e30.$body.sig';
}

void main() {
  test('بدون نشست قبلی، handoff پذیرفته می‌شود', () {
    expect(
      shouldAcceptSiteHandoff(
        existingAccess: null,
        existingUserType: null,
        incomingAccess: _jwt({'user_id': 4, 'user_type': 'customer'}),
        incomingUserType: 'customer',
      ),
      isTrue,
    );
  });

  test('همان متقاضی می‌تواند توکن تازه‌اش را جایگزین کند', () {
    final token = _jwt({'user_id': 4, 'user_type': 'customer'});
    expect(
      shouldAcceptSiteHandoff(
        existingAccess: token,
        existingUserType: 'customer',
        incomingAccess: _jwt({'user_id': 4, 'user_type': 'customer', 'tv': 2}),
        incomingUserType: 'customer',
      ),
      isTrue,
    );
  });

  test('توکن کاربر دیگر نشست فعلی را عوض نمی‌کند', () {
    expect(
      shouldAcceptSiteHandoff(
        existingAccess: _jwt({'user_id': 4, 'user_type': 'customer'}),
        existingUserType: 'customer',
        incomingAccess: _jwt({'user_id': 9, 'user_type': 'customer'}),
        incomingUserType: 'customer',
      ),
      isFalse,
    );
  });

  test('شناسهٔ یکسان کارمند و متقاضی یکی حساب نمی‌شود', () {
    expect(
      shouldAcceptSiteHandoff(
        existingAccess: _jwt({'user_id': 4, 'token_type': 'access'}),
        existingUserType: 'staff',
        incomingAccess: _jwt({'user_id': 4, 'user_type': 'customer'}),
        incomingUserType: 'customer',
      ),
      isFalse,
    );
  });

  test('توکن ناخوانا وقتی نشست هست پذیرفته نمی‌شود', () {
    expect(
      shouldAcceptSiteHandoff(
        existingAccess: 'not-a-jwt',
        existingUserType: 'customer',
        incomingAccess: _jwt({'user_id': 4, 'user_type': 'customer'}),
        incomingUserType: 'customer',
      ),
      isFalse,
    );
  });
}
