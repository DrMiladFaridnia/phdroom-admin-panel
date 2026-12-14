import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';

void main() {
  testWidgets('nested SingleChildScrollView body can scroll to last field', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showAdminDialog<void>(
                  context,
                  title: 'FormTitle',
                  icon: Icons.edit,
                  body: SingleChildScrollView(
                    child: Column(
                      children: [
                        for (var i = 1; i <= 30; i++)
                          SizedBox(height: 40, child: Text('Field$i')),
                      ],
                    ),
                  ),
                  actions: [
                    KitPrimaryButton(label: 'SaveBtn', onPressed: () {}),
                  ],
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Field1'), findsOneWidget);
    final before = tester.getTopLeft(find.text('Field1')).dy;

    await tester.drag(find.text('Field1'), const Offset(0, -800));
    await tester.pumpAndSettle();

    final after = tester.getTopLeft(find.text('Field1')).dy;
    expect(after, lessThan(before), reason: 'body should scroll upward');
    expect(find.text('Field30').hitTestable(), findsWidgets);
    expect(find.text('SaveBtn').hitTestable(), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tall Column body scrolls without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final errors = <Object>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d.exception);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showAdminDialog<void>(
                  context,
                  title: 'TallForm',
                  icon: Icons.edit,
                  body: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 1; i <= 20; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Field$i',
                            style: const TextStyle(fontSize: 18),
                          ),
                        ),
                    ],
                  ),
                  actions: [
                    KitSecondaryButton(label: 'CancelBtn', onPressed: () {}),
                    KitPrimaryButton(label: 'SaveBtn', onPressed: () {}),
                  ],
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('SaveBtn'), findsOneWidget);
    expect(find.text('CancelBtn'), findsOneWidget);
    expect(find.text('Field1'), findsOneWidget);

    final before = tester.getTopLeft(find.text('Field1')).dy;
    await tester.drag(find.text('Field1'), const Offset(0, -600));
    await tester.pumpAndSettle();
    final after = tester.getTopLeft(find.text('Field1')).dy;

    FlutterError.onError = old;
    expect(errors, isEmpty, reason: errors.join('\n'));
    expect(after, lessThan(before));
    expect(find.text('Field20').hitTestable(), findsWidgets);
    expect(find.text('SaveBtn').hitTestable(), findsWidgets);
  });
}
