import 'package:access_actions/access_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenancy/tenancy.dart';

void main() {
  test('adapter reads actions', () {
    expect(
      UserPermissionsActionsAdapter.codesFromRaw({'actions': ['a.one']}),
      {'a.one'},
    );
  });

  test('CachedActionChecker', () {
    final c = CachedActionChecker.fromCodes(['x.y']);
    expect(c.can('x.y'), isTrue);
    expect(c.can('nope'), isFalse);
  });

  testWidgets('MutableActionChecker notifies after replace', (tester) async {
    final c = MutableActionChecker();
    var ticks = 0;
    c.addListener(() => ticks++);
    expect(c.can('subscriptions.manage_center_plans'), isFalse);
    expect(c.codes, isEmpty);
    c.replace(['subscriptions.manage_center_plans', 'centers.view']);
    expect(c.can('subscriptions.manage_center_plans'), isTrue);
    expect(c.can('centers.view'), isTrue);
    expect(c.codes, {'subscriptions.manage_center_plans', 'centers.view'});
    await tester.pump(); // flush scheduleMicrotask
    expect(ticks, 1);
  });

  test('repository rows', () {
    const repo = AccessActionsRepository();
    final rows = repo.roleActionRows({
      'actions': [
        {
          'code': 'audit_trail.view_data_access',
          'title': 't',
          'module': 'audit_trail',
          'data_class': 'admin',
          'allowed': true,
        },
      ],
    });
    expect(rows.single.code, 'audit_trail.view_data_access');
  });

  testWidgets('ActionGate', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          actionCheckerProvider.overrideWithValue(
            CachedActionChecker.fromCodes(['ok']),
          ),
        ],
        child: const MaterialApp(
          home: ActionGate(code: 'ok', child: Text('YES')),
        ),
      ),
    );
    expect(find.text('YES'), findsOneWidget);
  });

  test('canAction / canAnyAction helpers', () {
    final container = ProviderContainer(
      overrides: [
        actionCheckerProvider.overrideWithValue(
          CachedActionChecker.fromCodes(['a.one', 'b.two']),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(
      container.read(Provider((ref) => canAction(ref, 'a.one'))),
      isTrue,
    );
    expect(
      container.read(Provider((ref) => canAction(ref, 'missing'))),
      isFalse,
    );
    expect(
      container.read(
        Provider((ref) => canAnyAction(ref, ['missing', 'b.two'])),
      ),
      isTrue,
    );
    expect(
      container.read(Provider((ref) => canAnyAction(ref, ['missing']))),
      isFalse,
    );
    expect(container.read(canAnyProvider(['a.one', 'x'])), isTrue);
  });
}
