import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/core/utils/notification_navigation.dart';

void main() {
  Future<BuildContext> pumpCtx(WidgetTester tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    return ctx;
  }

  group('resolveNotificationRoute', () {
    testWidgets('support ticket deep link', (tester) async {
      final ctx = await pumpCtx(tester);
      final route = resolveNotificationRoute(
        ctx,
        {
          'payload': {'kind': 'support_ticket', 'ticket_id': 12},
        },
        customerScope: true,
      );
      expect(route, '/customer-dashboard/private-chat?ticketId=12');
    });

    testWidgets('course opens its detail even if deep_link is the list', (
      tester,
    ) async {
      final ctx = await pumpCtx(tester);
      final route = resolveNotificationRoute(
        ctx,
        {
          'deep_link': '/customer-dashboard/courses?courseId=5',
          'payload': {'kind': 'course', 'course_id': 5},
        },
        customerScope: true,
      );
      expect(route, '/customer-dashboard/course-details?courseId=5');
    });

    testWidgets('legacy course deep_link without payload still opens detail', (
      tester,
    ) async {
      final ctx = await pumpCtx(tester);
      final route = resolveNotificationRoute(
        ctx,
        {'deep_link': '/customer-dashboard/courses?courseId=8'},
        customerScope: true,
      );
      expect(route, '/customer-dashboard/course-details?courseId=8');
    });

    testWidgets('story opens that story on home', (tester) async {
      final ctx = await pumpCtx(tester);
      final route = resolveNotificationRoute(
        ctx,
        {
          'deep_link': '/customer-dashboard/smart-home',
          'payload': {'kind': 'story', 'story_id': 4},
        },
        customerScope: true,
      );
      expect(route, '/customer-dashboard/smart-home?storyId=4');
    });

    testWidgets('matchmaking case for customer', (tester) async {
      final ctx = await pumpCtx(tester);
      final route = resolveNotificationRoute(
        ctx,
        {
          'payload': {'kind': 'matchmaking_case', 'case_id': 7},
        },
        customerScope: true,
      );
      expect(route, '/customer-dashboard/my-case');
    });

    testWidgets('news kind', (tester) async {
      final ctx = await pumpCtx(tester);
      final route = resolveNotificationRoute(
        ctx,
        {
          'payload': {'kind': 'news', 'news_id': 3},
        },
        customerScope: true,
      );
      expect(route, '/customer-dashboard/blog-detail?postId=3');
    });
  });
}
