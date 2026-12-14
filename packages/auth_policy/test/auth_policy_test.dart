import 'package:auth_policy/auth_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthPolicyCode', () {
    test('parses known wires', () {
      expect(
        AuthPolicyCode.tryParse('mfa_required'),
        AuthPolicyCode.mfaRequired,
      );
      expect(
        AuthPolicyCode.tryParse('password_setup_required'),
        AuthPolicyCode.passwordSetupRequired,
      );
      expect(AuthPolicyCode.tryParse('nope'), isNull);
    });
  });

  group('AuthPolicyChallenge', () {
    test('fromResponseBody reads nested data', () {
      final c = AuthPolicyChallenge.fromResponseBody({
        'success': false,
        'message': 'نیاز به OTP',
        'data': {'code': 'mfa_required', 'mfa_ticket': 't1'},
      });
      expect(c.code, AuthPolicyCode.mfaRequired);
      expect(c.mfaTicket, 't1');
      expect(c.routePath, '/auth-policy/mfa');
      expect(c.needsNavigation, isTrue);
    });

    test('fallback_disabled does not navigate', () {
      final c = AuthPolicyChallenge.tryFromResponseBody({
        'data': {'code': 'fallback_disabled'},
        'message': 'بسته',
      });
      expect(c, isNotNull);
      expect(c!.needsNavigation, isFalse);
    });
  });

  group('AuthPolicyController', () {
    test('stages follow codes', () {
      final ctrl = AuthPolicyController();
      ctrl.applyChallenge(
        const AuthPolicyChallenge(
          code: AuthPolicyCode.passwordRequired,
          mfaTicket: 'x',
        ),
      );
      expect(ctrl.stage, AuthPolicyStage.awaitPassword);
      ctrl.markDone();
      expect(ctrl.stage, AuthPolicyStage.done);
      ctrl.reset();
      expect(ctrl.stage, AuthPolicyStage.idle);
    });
  });
}
