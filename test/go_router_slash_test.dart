import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

// Reproduces how the sidebar navigates: Django menu URLs arrive WITH a
// trailing slash (and a ?token=... query), while every GoRoute is declared
// WITHOUT the trailing slash. We assert whether go_router 17 matches them.
Widget page(String name) => Scaffold(body: Center(child: Text(name)));

void main() {
  testWidgets('bare trailing-slash route matches a no-slash route?', (tester) async {
    final router = GoRouter(
      initialLocation: '/dashboard',
      routes: [
        GoRoute(path: '/dashboard', builder: (c, s) => page('dashboard')),
        GoRoute(path: '/stories', builder: (c, s) => page('stories')),
        GoRoute(
          path: '/wallets/transactions',
          builder: (c, s) => page('wallets_transactions'),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    expect(find.text('dashboard'), findsOneWidget);

    // What the menu would send (trailing slash), no redirect normalization:
    router.go('/stories/');
    await tester.pumpAndSettle();
    final matched = router
        .routerDelegate
        .currentConfiguration
        .matches
        .last
        .matchedLocation;
    debugPrint('AFTER go(/stories/) matchedLocation=$matched');
    final showsStories = tester.widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .contains('stories');
    debugPrint('AFTER go(/stories/) renderedStories=$showsStories '
        'errorPage=${find.text('Page not found')!=null}');
    expect(matched, '/stories',
        reason: 'if go_router does not match trailing slash, this fails');
  });

  testWidgets('token+slash normalized via redirect matches', (tester) async {
    final router = GoRouter(
      initialLocation: '/dashboard',
      redirect: (context, state) {
        final uri = state.uri;
        final qp = Map<String, String>.of(uri.queryParameters)..remove('token');
        final hadToken = uri.queryParameters.containsKey('token');
        var p = uri.path;
        final needsSlash = p.length > 1 && p.endsWith('/');
        if (needsSlash) p = p.substring(0, p.length - 1);
        if (hadToken || needsSlash) {
          return Uri(path: p, queryParameters: qp.isEmpty ? null : qp).toString();
        }
        return null;
      },
      routes: [
        GoRoute(path: '/dashboard', builder: (c, s) => page('dashboard')),
        GoRoute(path: '/stories', builder: (c, s) => page('stories')),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    router.go('/stories/?token=abc');
    await tester.pumpAndSettle();
    final matched = router.routerDelegate.currentConfiguration.matches.last.matchedLocation;
    debugPrint('AFTER go(/stories/?token=abc) matchedLocation=$matched');
    expect(matched, '/stories');
    expect(find.text('stories'), findsOneWidget);
  });

  testWidgets('ShellRoute swaps child between siblings while keeping frame',
      (tester) async {
    final shellKey = GlobalKey<NavigatorState>();
    final rootKey = GlobalKey<NavigatorState>();
    final router = GoRouter(
      navigatorKey: rootKey,
      initialLocation: '/dashboard',
      routes: [
        ShellRoute(
          navigatorKey: shellKey,
          pageBuilder: (context, state, child) =>
              NoTransitionPage(child: Scaffold(
                body: Row(children: [
                  const SizedBox(width: 80, child: Text('SIDEBAR')),
                  Expanded(child: child),
                ]),
              )),
          routes: [
            GoRoute(path: '/dashboard', builder: (c, s) => page('dashboard')),
            GoRoute(path: '/stories', builder: (c, s) => page('stories')),
            GoRoute(
              path: '/wallets/transactions',
              builder: (c, s) => page('wallets_transactions'),
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    expect(find.text('SIDEBAR'), findsOneWidget);
    expect(find.text('dashboard'), findsOneWidget);

    router.go('/stories/'); // menu URL with trailing slash
    await tester.pumpAndSettle();
    expect(find.text('SIDEBAR'), findsOneWidget,
        reason: 'shell frame must persist');
    expect(find.text('stories'), findsOneWidget,
        reason: 'shell child must swap to the new page');
    expect(find.text('dashboard'), findsNothing);
  });
}
