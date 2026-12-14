// Smoke test — entry widget exists and builds without throwing.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/main.dart';

void main() {
  testWidgets('AdminRootApp smoke builds', (WidgetTester tester) async {
    await tester.pumpWidget(const AdminRootApp());
    await tester.pump();
    expect(find.byType(AdminRootApp), findsOneWidget);
  });
}
