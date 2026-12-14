import 'models.dart';

/// In-memory stage for MFA / password second factor.
enum AuthPolicyStage {
  idle,
  awaitOtp,
  awaitPassword,
  awaitPasswordSetup,
  done,
  failed,
}

class AuthPolicyController {
  AuthPolicyStage stage = AuthPolicyStage.idle;
  AuthPolicyChallenge? challenge;
  String? lastError;

  void applyChallenge(AuthPolicyChallenge c) {
    challenge = c;
    lastError = null;
    switch (c.code) {
      case AuthPolicyCode.mfaRequired:
        stage = AuthPolicyStage.awaitOtp;
        break;
      case AuthPolicyCode.passwordRequired:
        stage = AuthPolicyStage.awaitPassword;
        break;
      case AuthPolicyCode.passwordSetupRequired:
        stage = AuthPolicyStage.awaitPasswordSetup;
        break;
      case AuthPolicyCode.fallbackDisabled:
      case AuthPolicyCode.fallbackSessionNotAllowed:
        stage = AuthPolicyStage.failed;
        lastError = c.message;
        break;
    }
  }

  void markDone() {
    stage = AuthPolicyStage.done;
  }

  void markFailed(String message) {
    stage = AuthPolicyStage.failed;
    lastError = message;
  }

  void reset() {
    stage = AuthPolicyStage.idle;
    challenge = null;
    lastError = null;
  }
}
