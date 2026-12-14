import 'domain/models.dart';

/// Host registers a navigator so AuthService can route without importing go_router pages.
typedef AuthPolicyNavigate = void Function(AuthPolicyChallenge challenge);

class AuthPolicyHost {
  static AuthPolicyNavigate? navigate;

  /// Last challenge (for pages that read extra-less deep links).
  static AuthPolicyChallenge? pending;

  static void emit(AuthPolicyChallenge challenge) {
    pending = challenge;
    navigate?.call(challenge);
  }

  static void clearPending() {
    pending = null;
  }
}
