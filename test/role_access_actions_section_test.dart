import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_menu_access_response.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/menu_permission_table.dart';

class _MenusWithActionsProbe extends StatelessWidget {
  const _MenusWithActionsProbe({required this.actions});

  final List<MenuPermissionItem> actions;

  @override
  Widget build(BuildContext context) {
    const menusChild = Text('MENUS_BODY');
    final orphans =
        actions.where((a) => a.linkedMenuId == null).toList(growable: false);
    if (orphans.isEmpty) return menusChild;
    return Column(
      children: [
        menusChild,
        const Text('اکشن‌های بدون منو'),
        MenuPermissionTable(
          menus: orphans,
          onPermissionChanged: (_, __, ___) {},
        ),
      ],
    );
  }
}

void main() {
  testWidgets('actions section hidden when empty', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: _MenusWithActionsProbe(actions: [])),
      ),
    );
    expect(find.text('MENUS_BODY'), findsOneWidget);
    expect(find.text('اکشن‌های بدون منو'), findsNothing);
  });

  testWidgets('linked actions hide orphan section', (tester) async {
    final actions = [
      MenuPermissionItem(
        menuId: 1,
        title: 'مشاهده لاگ',
        url: 'audit_trail.view_data_access',
        linkedMenuId: 42,
        canView: true,
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: _MenusWithActionsProbe(actions: actions)),
      ),
    );
    expect(find.text('MENUS_BODY'), findsOneWidget);
    expect(find.text('اکشن‌های بدون منو'), findsNothing);
  });

  testWidgets('orphan actions section visible mobile width', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final actions = [
      MenuPermissionItem(
        menuId: 1,
        title: 'مشاهده لاگ',
        url: 'audit_trail.view_data_access',
        canView: true,
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: _MenusWithActionsProbe(actions: actions)),
      ),
    );
    expect(find.text('اکشن‌های بدون منو'), findsOneWidget);
    expect(find.text('مشاهده لاگ'), findsOneWidget);
  });

  testWidgets('orphan actions section visible desktop width', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final actions = [
      MenuPermissionItem(
        menuId: 2,
        title: 'رویداد امنیتی',
        url: 'audit_trail.view_security_events',
        canView: false,
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: _MenusWithActionsProbe(actions: actions)),
      ),
    );
    expect(find.text('اکشن‌های بدون منو'), findsOneWidget);
    expect(find.text('رویداد امنیتی'), findsOneWidget);
  });
}
