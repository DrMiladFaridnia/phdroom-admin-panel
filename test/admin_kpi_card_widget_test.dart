// test/admin_kpi_card_widget_test.dart
//
// کارت‌های KPI بالای همهٔ جدول‌های ادمین (admin_ui_kit) بازنویسی شدند به
// سبک چهار کارت داشبورد LMS تمپلیت AdminPro: پس‌زمینهٔ رنگی کم‌رنگ،
// عنوان + عدد + یادداشت به‌صورت عمودی، و دایرهٔ آیکون بیرون‌زده از گوشه.
// این تست تضمین می‌کند در عرض دسکتاپ و موبایل بدون سرریز رندر می‌شوند.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

List<AdminKpiData> get _cards => [
  AdminKpiData(
    label: 'کل سفارش‌ها',
    value: '۴۵',
    icon: Icons.shopping_bag_outlined,
    tone: KpiTone.blue,
    note: '+۱۸ نسبت به دیروز',
    onTap: () {},
  ),
  const AdminKpiData(
    label: 'موجودی این صفحه',
    value: '۱۲,۳۴۰,۰۰۰ تومان',
    icon: Icons.payments_outlined,
    tone: KpiTone.green,
  ),
  const AdminKpiData(
    label: 'بدون مقدار',
    value: '',
    icon: Icons.lock_outline_rounded,
    tone: KpiTone.orange,
  ),
  const AdminKpiData(
    label: 'مسدود',
    value: '۰',
    icon: Icons.block_rounded,
    tone: KpiTone.red,
  ),
];

Widget _wrap(double width) => Directionality(
  textDirection: TextDirection.rtl,
  child: MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: AdminKpiRow(cards: _cards),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('چهار کارت KPI در عرض دسکتاپ بدون خطا رندر می‌شوند', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(1488));
    await tester.pumpAndSettle();

    expect(find.byType(AdminKpiCard), findsNWidgets(4));
    expect(find.text('+۱۸ نسبت به دیروز'), findsOneWidget);
    // قاعدهٔ null: مقدار خالی نمایش داده نمی‌شود ولی کارت سرریز هم نمی‌کند.
    expect(find.text('بدون مقدار'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('کارت‌ها در عرض باریک موبایل-دسکتاپ سرریز نمی‌کنند', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(820));
    await tester.pumpAndSettle();

    expect(find.byType(AdminKpiCard), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('کارت با onTap کلیک‌پذیر است', (tester) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    int taps = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: MaterialApp(
          home: Scaffold(
            body: AdminKpiCard(
              data: AdminKpiData(
                label: 'کل سفارش‌ها',
                value: '۴۵',
                icon: Icons.shopping_bag_outlined,
                tone: KpiTone.blue,
                onTap: () => taps++,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AdminKpiCard));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });
}
