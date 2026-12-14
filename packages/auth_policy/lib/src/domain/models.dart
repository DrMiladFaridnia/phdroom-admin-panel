/// Known auth-policy challenge / denial codes from the backend.
enum AuthPolicyCode {
  mfaRequired('mfa_required'),
  passwordRequired('password_required'),
  passwordSetupRequired('password_setup_required'),
  fallbackDisabled('fallback_disabled'),
  fallbackSessionNotAllowed('fallback_session_not_allowed');

  const AuthPolicyCode(this.wire);
  final String wire;

  static AuthPolicyCode? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final v in AuthPolicyCode.values) {
      if (v.wire == raw) return v;
    }
    return null;
  }
}

class AuthPolicyChallenge {
  const AuthPolicyChallenge({
    required this.code,
    this.mfaTicket,
    this.message,
    this.nextStep,
    this.phoneTail,
  });

  final AuthPolicyCode code;
  final String? mfaTicket;
  final String? message;
  /// Backend wire: `password_setup` | `password_verify` | `mfa_otp`.
  final String? nextStep;
  final String? phoneTail;

  bool get needsNavigation =>
      code == AuthPolicyCode.mfaRequired ||
      code == AuthPolicyCode.passwordRequired ||
      code == AuthPolicyCode.passwordSetupRequired;

  String get routePath {
    switch (code) {
      case AuthPolicyCode.mfaRequired:
        return '/auth-policy/mfa';
      case AuthPolicyCode.passwordRequired:
        return '/auth-policy/password';
      case AuthPolicyCode.passwordSetupRequired:
        return '/auth-policy/password-setup';
      case AuthPolicyCode.fallbackDisabled:
      case AuthPolicyCode.fallbackSessionNotAllowed:
        return '';
    }
  }

  factory AuthPolicyChallenge.fromResponseBody(Map<String, dynamic> body) {
    final data = body['data'];
    final map = data is Map ? Map<String, dynamic>.from(data) : body;
    final code = AuthPolicyCode.tryParse(map['code']?.toString()) ??
        AuthPolicyCode.tryParse(body['code']?.toString());
    if (code == null) {
      throw FormatException('Unknown auth policy code in $body');
    }
    return AuthPolicyChallenge(
      code: code,
      mfaTicket: map['mfa_ticket']?.toString(),
      message: body['message']?.toString(),
      nextStep: map['next_step']?.toString(),
      phoneTail: map['phone_tail']?.toString(),
    );
  }

  static AuthPolicyChallenge? tryFromResponseBody(dynamic body) {
    if (body is! Map) return null;
    try {
      return AuthPolicyChallenge.fromResponseBody(
        Map<String, dynamic>.from(body),
      );
    } catch (_) {
      return null;
    }
  }
}

class AuthPolicyTokens {
  const AuthPolicyTokens({required this.access, required this.refresh});
  final String access;
  final String refresh;

  factory AuthPolicyTokens.fromJson(Map<String, dynamic> json) {
    return AuthPolicyTokens(
      access: json['access']?.toString() ?? '',
      refresh: json['refresh']?.toString() ?? '',
    );
  }
}
