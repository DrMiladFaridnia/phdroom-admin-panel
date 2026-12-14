import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/auth_policy/pages/auth_policy_password_setup_view.dart';
import 'package:smart_admin_app/shared/auth_policy/pages/auth_policy_password_view.dart';

void main() {
  Widget wrap(Widget child, {required Size size}) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: child,
      ),
    );
  }

  testWidgets('taban password view mobile', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      wrap(
        const AuthPolicyPasswordView(mfaTicket: 'ticket'),
        size: const Size(390, 844),
      ),
    );
    await tester.pump();
    expect(find.text('تابان'), findsOneWidget);
    expect(find.byKey(const Key('auth_policy_password_field')), findsOneWidget);
  });

  testWidgets('taban password view desktop', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    await tester.pumpWidget(
      wrap(
        const AuthPolicyPasswordView(mfaTicket: 'ticket'),
        size: const Size(1200, 800),
      ),
    );
    await tester.pump();
    expect(find.text('تابان'), findsOneWidget);
  });

  testWidgets('taban password setup mobile+desktop keys', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      wrap(
        const AuthPolicyPasswordSetupView(mfaTicket: 'ticket'),
        size: const Size(390, 844),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('auth_policy_setup_password')), findsOneWidget);
    expect(find.byKey(const Key('auth_policy_setup_confirm')), findsOneWidget);
  });
}
