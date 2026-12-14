// Stub: full MeetingFeedbackGateView lived under the customer app; route path kept.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MeetingFeedbackGateView extends StatelessWidget {
  const MeetingFeedbackGateView({super.key, this.meetingId});

  final int? meetingId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('بازخورد جلسه در اپ ادمین در دسترس نیست'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go('/authentication/signin'),
              child: const Text('بازگشت'),
            ),
          ],
        ),
      ),
    );
  }
}
