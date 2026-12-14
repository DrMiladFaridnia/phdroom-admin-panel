// Smoke test برای قطاعات دیالوگ‌های نمایش اطلاعات (dialog_kit):
// KitIconBox / KitSummaryCard / KitSectionCard / KitDetailRow /
// KitValueText / KitHistoryRow / KitStatusBadge — رندر دسکتاپ RTL.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

void main() {
  testWidgets('Info-dialog kit components render correctly', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ردیف کارت خلاصه
                  KitSummaryCard(
                    item: KitSummaryItem(
                      label: 'وضعیت',
                      value: 'فعال',
                      icon: Icons.check_circle_outline_rounded,
                      tint: const Color(0xFFE6F9ED),
                      iconBg: const Color(0xFF16A34A).withValues(alpha: 0.16),
                      iconColor: const Color(0xFF16A34A),
                      dot: const Color(0xFF16A34A),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // کارت بخش با هدر + ردیف‌های جزئیات
                  KitSectionCard(
                    icon: Icons.description_outlined,
                    title: 'اطلاعات اصلی',
                    child: Column(
                      children: [
                        KitDetailRow(
                          label: 'عنوان',
                          value: const KitValueText('نمونه مورد نمایشی'),
                        ),
                        KitDetailRow(
                          label: 'شناسه',
                          value: const KitValueText('ID-458729', ltr: true),
                        ),
                        KitDetailRow(
                          label: 'وضعیت',
                          value: const KitStatusBadge(
                            text: 'فعال',
                            color: Color(0xFF16A34A),
                            background: Color(0xFFE6F9ED),
                          ),
                          divider: false,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ردیف تاریخچه
                  const KitHistoryRow(
                    icon: Icons.edit_rounded,
                    text: 'اطلاعات مورد ویرایش شد.',
                    time: '۱۴۰۳/۱۱/۲۸ - ۱۰:۴۲',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // کارت خلاصه
    expect(find.text('وضعیت'), findsWidgets);
    expect(find.text('فعال'), findsWidgets);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);

    // کارت بخش و ردیف‌ها
    expect(find.text('اطلاعات اصلی'), findsOneWidget);
    expect(find.text('عنوان'), findsOneWidget);
    expect(find.text('نمونه مورد نمایشی'), findsOneWidget);
    expect(find.text('ID-458729'), findsOneWidget);
    expect(find.byIcon(Icons.description_outlined), findsOneWidget);

    // تاریخچه
    expect(find.text('اطلاعات مورد ویرایش شد.'), findsOneWidget);
    expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
  });
}
