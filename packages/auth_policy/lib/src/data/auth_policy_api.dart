import 'package:dio/dio.dart';

import '../domain/models.dart';

class AuthPolicyRepository {
  AuthPolicyRepository(this._dio);

  final Dio _dio;
  static const _prefix = 'api/v1/auth-policy';

  Future<void> sendMfa({required String mfaTicket}) async {
    await _dio.post('$_prefix/mfa/send/', data: {'mfa_ticket': mfaTicket});
  }

  Future<AuthPolicyTokens> verifyMfa({
    required String mfaTicket,
    required String code,
  }) async {
    final res = await _dio.post(
      '$_prefix/mfa/verify/',
      data: {'mfa_ticket': mfaTicket, 'code': code},
    );
    return AuthPolicyTokens.fromJson(Map<String, dynamic>.from(res.data as Map));
  }

  Future<AuthPolicyTokens> verifyPassword({
    required String mfaTicket,
    required String password,
  }) async {
    final res = await _dio.post(
      '$_prefix/password/verify/',
      data: {'mfa_ticket': mfaTicket, 'password': password},
    );
    return AuthPolicyTokens.fromJson(Map<String, dynamic>.from(res.data as Map));
  }

  Future<AuthPolicyTokens> setPassword({
    required String mfaTicket,
    required String password,
    required String passwordConfirm,
  }) async {
    final res = await _dio.post(
      '$_prefix/password/set/',
      data: {
        'mfa_ticket': mfaTicket,
        'password': password,
        'password_confirm': passwordConfirm,
      },
    );
    return AuthPolicyTokens.fromJson(Map<String, dynamic>.from(res.data as Map));
  }
}
