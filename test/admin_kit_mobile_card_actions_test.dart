// test/admin_kit_mobile_card_actions_test.dart
//
// کیت ادمین (admin_ui_kit) در حالت موبایل:
//   • کارت‌های KPI در موبایل نمایش داده نمی‌شوند و صفحه یک اسکرول عمودی
//     واحد روی پس‌زمینهٔ اسکافولد است (بدون کادر سفید، حاشیهٔ ۱۶).
//   • فیلتربار = سرچ + چیپ «فیلتر»؛ بقیهٔ کنترل‌ها فقط داخل شیت باز می‌شوند.
//   • دکمهٔ اصلی (ایجاد) قرصیِ شناور پایین صفحه می‌شود (ثبت در فاز
//     layout + commit پایانِ فریم)؛ در دسکتاپ همان‌جا در فیلتربار می‌ماند.
//   • عملیاتِ ردیف با آیکن‌دکمهٔ خام نمایش داده نمی‌شوند: اولین اکشنِ
//     غیرحذفی قرصِ خطیِ فوتر کارت می‌شود و همهٔ اکشن‌ها در منوی
//     سه‌نقطه (زیرِ بجِ وضعیت، بالا-چپ کارت) می‌مانند؛ `row.image` در
//     سرِ کارت کنار عنوان نمایش داده می‌شود.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

final _kpis = [
  AdminKpiData(
    label: 'کل سفارش‌ها',
    value: '۴۵',
    icon: Icons.shopping_bag_outlined,
    tone: KpiTone.blue,
    note: '+۱۸ نسبت به دیروز',
  ),
  const AdminKpiData(
    label: 'موجودی',
    value: '۱۲,۳۴۰,۰۰۰',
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

Widget _page(
  Size size,
  List<String> tapped, {
  bool desktop = false,
  bool withCreate = false,
}) {
  return MaterialApp(
    home: SizedBox(
      width: size.width,
      height: size.height,
      child: AdminPage(
        kpis: _kpis,
        filter: AdminFilterBar(
          narrow: !desktop,
          children: [
            SizedBox(
              width: desktop ? 320 : 200,
              child: AdminSearchField(controller: TextEditingController()),
            ),
            if (withCreate)
              AdminButton(
                label: 'ایجاد تخفیف',
                onPressed: () => tapped.add('create'),
              ),
          ],
        ),
        child: AdminTableBox(
          page: 1,
          pages: 3,
          onPage: (_) {},
          rangeText: 'نمایش ۱ تا ۲ از ۶ مورد',
          columns: const [
            AdminColumn('عنوان', flex: 2),
            AdminColumn('وضعیت', flex: 1),
            AdminColumn(
              'عملیات',
              flex: 2,
              alignment: AlignmentDirectional.center,
            ),
          ],
          rows: [
            for (var i = 1; i <= 3; i++)
              AdminRowData(
                mobile: [
                  AdminMobileField('عنوان', 'ردیف $i'),
                  AdminMobileField('وضعیت', 'فعال'),
                ],
                cells: [
                  Text('ردیف $i', style: adminCellStyle()),
                  Text('فعال', style: adminCellStyle()),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AdminRowActionIcon(
                        icon: Icons.edit_rounded,
                        tooltip: 'ویرایش',
                        onTap: () => tapped.add('edit$i'),
                      ),
                      const SizedBox(width: 5),
                      AdminRowActionIcon(
                        icon: Icons.delete_rounded,
                        tooltip: 'حذف',
                        isDelete: true,
                        onTap: () => tapped.add('del$i'),
                      ),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('موبایل: KPIها نمایش داده نمی‌شوند و همه‌چیز در یک اسکرول عمودی', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final tapped = <String>[];
    await tester.pumpWidget(_page(const Size(360, 740), tapped));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // کارت‌های KPI در موبایل اصلاً ساخته نمی‌شوند.
    expect(find.byType(AdminKpiRow), findsNothing);
    expect(find.text('کل سفارش‌ها'), findsNothing);

    // اسکرول عمودی واحدِ صفحه.
    expect(
      find.descendant(
        of: find.byType(AdminPage),
        matching: find.byWidgetPredicate(
          (w) => w is SingleChildScrollView && w.scrollDirection == Axis.vertical,
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('موبایل: دکمه‌های ردیف زیر منوی سه‌نقطهٔ کارت می‌روند', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final tapped = <String>[];
    await tester.pumpWidget(_page(const Size(360, 740), tapped));
    await tester.pumpAndSettle();

    // یک سه‌نقطه به‌ازای هر کارت، و هیچ آیکن‌دکمهٔ سطری روی کارت‌ها.
    expect(find.byType(AdminCardMenuButton), findsNWidgets(3));
    expect(find.byType(AdminRowActionIcon), findsNothing);

    // فوتر هر کارت: قرصِ خطیِ اولین اکشن (ویرایش) — بدون آیکن‌دکمهٔ خام.
    expect(find.text('ویرایش'), findsNWidgets(3));

    await tester.tap(find.byType(AdminCardMenuButton).first);
    await tester.pumpAndSettle();

    // منوی سه‌نقطه همهٔ اکشن‌ها را نگه می‌دارد (۳ دکمه فوتر + آیتم منو).
    expect(find.text('ویرایش'), findsNWidgets(4));
    expect(find.text('حذف'), findsOneWidget);

    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    expect(tapped, ['del1']);
    expect(find.byType(AdminCardMenuButton), findsNWidgets(3));
  });

  testWidgets('موبایل: فیلد دست‌ساز «عملیات» هم به سه‌نقطه تبدیل می‌شود', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final tapped = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 360,
          height: 740,
          child: AdminPage(
            child: AdminTableBox(
              columns: const [AdminColumn('عنوان'), AdminColumn('عملیات')],
              rows: [
                AdminRowData(
                  mobile: [
                    const AdminMobileField('عنوان', 'خبر اول'),
                    const AdminMobileField('وضعیت', 'منتشر شده'),
                    AdminMobileField(
                      'عملیات',
                      Wrap(
                        spacing: 6,
                        children: [
                          AdminRowActionIcon(
                            icon: Icons.edit_rounded,
                            tooltip: 'ویرایش',
                            onTap: () => tapped.add('edit'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  cells: [
                    Text('خبر اول', style: adminCellStyle()),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AdminRowActionIcon(
                          icon: Icons.edit_rounded,
                          tooltip: 'ویرایش',
                          onTap: () => tapped.add('edit'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(AdminCardMenuButton), findsOneWidget);
    // سطرِ «عملیات» داخل کارت حذف شده (دکمه‌ها به منوی سه‌نقطه رفته‌اند).
    expect(find.text('عملیات'), findsNothing);

    await tester.tap(find.byType(AdminCardMenuButton));
    await tester.pumpAndSettle();
    // «ویرایش» هم در فوتر کارت هست و هم آیتمِ منو؛ آیتمِ منو آخر است.
    await tester.tap(find.text('ویرایش').last);
    await tester.pumpAndSettle();

    expect(tapped, ['edit']);
  });

  testWidgets('دسکتاپ: همان آیکن‌دکمه‌های همیشگی، بدون سه‌نقطه', (tester) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final tapped = <String>[];
    await tester.pumpWidget(
      _page(const Size(1536, 1024), tapped, desktop: true),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(AdminRowActionIcon), findsNWidgets(6));
    expect(find.byType(AdminCardMenuButton), findsNothing);
  });

  testWidgets('موبایل: دکمهٔ ایجاد پایین صفحه شناور است و کار می‌کند', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final tapped = <String>[];
    await tester.pumpWidget(
      _page(const Size(360, 740), tapped, withCreate: true),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('ایجاد تخفیف'), findsOneWidget);

    // دکمه داخل اسکرول عمودی نیست؛ در نوار شناورِ پایین نشسته است.
    final scroller = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.vertical,
    );
    expect(
      find.descendant(
        of: scroller,
        matching: find.text('ایجاد تخفیف'),
      ),
      findsNothing,
    );

    // پایین صفحه: مرکز دکمه از نیمهٔ ارتفاع پایین‌تر است.
    final pill = tester.getRect(find.text('ایجاد تخفیف'));
    expect(pill.center.dy, greaterThan(740 / 2));

    await tester.tap(find.text('ایجاد تخفیف'));
    await tester.pumpAndSettle();
    expect(tapped, ['create']);
  });

  testWidgets('دسکتاپ: دکمهٔ ایجاد همان‌جا در فیلتربار می‌ماند', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final tapped = <String>[];
    await tester.pumpWidget(
      _page(const Size(1536, 1024), tapped, desktop: true, withCreate: true),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('ایجاد تخفیف'), findsOneWidget);

    await tester.tap(find.text('ایجاد تخفیف'));
    await tester.pumpAndSettle();
    expect(tapped, ['create']);
  });

  testWidgets('موبایل: فیلتربار فقط سرچ + چیپ «فیلتر»؛ بقیه داخل شیت', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final tapped = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 360,
          height: 740,
          child: AdminPage(
            filter: AdminFilterBar(
              narrow: true,
              children: [
                SizedBox(
                  width: 280,
                  child: AdminSearchField(
                    controller: TextEditingController(),
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: AdminDropdown<String>(
                    value: 'all',
                    items: const [('all', 'همه وضعیت‌ها'), ('on', 'فعال')],
                    onChanged: (_) {},
                  ),
                ),
                AdminButton(
                  label: 'پاک کردن',
                  icon: Icons.filter_alt_off_rounded,
                  kind: AdminButtonKind.ghost,
                  onPressed: () => tapped.add('clear'),
                ),
              ],
            ),
            child: AdminTableBox(
              columns: const [AdminColumn('عنوان')],
              rows: [
                AdminRowData(
                  mobile: const [AdminMobileField('عنوان', 'ردیف ۱')],
                  cells: [Text('ردیف ۱', style: adminCellStyle())],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // روی صفحه هیچ کنترلی جز سرچ و چیپ فیلتر دیده نمی‌شود.
    expect(find.text('فیلتر'), findsOneWidget);
    expect(find.text('همه وضعیت‌ها'), findsNothing);
    expect(find.text('پاک کردن'), findsNothing);

    await tester.tap(find.text('فیلتر'));
    await tester.pumpAndSettle();

    // شیت که باز شد، همهٔ کنترل‌ها داخلش‌اند و کار می‌کنند.
    expect(find.text('همه وضعیت‌ها'), findsOneWidget);
    expect(find.text('پاک کردن'), findsOneWidget);

    await tester.tap(find.text('پاک کردن'));
    await tester.pumpAndSettle();
    expect(tapped, ['clear']);
  });

  testWidgets('موبایل: تصویر در سرِ کارت و سه‌نقطه هم‌راستای عنوان', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final tapped = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 360,
          height: 740,
          child: AdminPage(
            child: AdminTableBox(
              columns: const [
                AdminColumn('تصویر'),
                AdminColumn('عنوان'),
                AdminColumn('عملیات'),
              ],
              rows: [
                AdminRowData(
                  image: const _FakeThumb(),
                  mobile: const [AdminMobileField('عنوان', 'خبر اول')],
                  cells: [
                    const _FakeThumb(),
                    Text('خبر اول', style: adminCellStyle()),
                    AdminRowActionIcon(
                      icon: Icons.edit_rounded,
                      tooltip: 'ویرایش',
                      onTap: () => tapped.add('edit'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    final thumb = tester.getRect(find.byType(_FakeThumb).first);
    final title = tester.getRect(find.text('خبر اول'));
    final menu = tester.getRect(find.byType(AdminCardMenuButton));

    // سه‌نقطه بالا-چپ و در راستای سطرِ عنوان است (نه وسطِ ارتفاع کارت).
    expect((menu.center.dy - title.center.dy).abs(), lessThan(16.0));
    // تصویر در سرِ کارت، کنارِ عنوان (RTL: عنوان سمتِ چپِ تصویر).
    expect(thumb.height, greaterThan(40.0));
    expect(title.right, lessThanOrEqualTo(thumb.left + 1.0));

    // منوی سه‌نقطه همان اکشن‌های ردیف را دارد (آیتمِ منو آخر است).
    await tester.tap(find.byType(AdminCardMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ویرایش').last);
    await tester.pumpAndSettle();
    expect(tapped, ['edit']);
  });
}

class _FakeThumb extends StatelessWidget {
  const _FakeThumb();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 112,
    height: 65,
    child: ColoredBox(color: Color(0xFF112233)),
  );
}
