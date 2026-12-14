// test/admin_dialog_mobile_overflow_test.dart
//
// قانونِ سراسری: هیچ دیالوگی روی موبایل نباید ارورِ پیکسل اورفلو بدهد.
// شلِ مشترک (`_AdminMobileSheet`) بدنه را داخل `Flexible` می‌گذارد و
// خودش اسکرول نمی‌کند — پس بدنه‌ای که اسکرول نداشته باشد روی گوشیِ کوتاه
// از شیت بیرون می‌زند. این تست همان مسیرِ پرکاربردِ app را می‌سنجد:
// `showAdminConfirm` (تأییدِ اکشن‌ها، با متنِ بلندِ سرور + فیلدِ دلیل).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';

/// متنِ تأییدِ بلند — همان شکلی که سرور/نامِ رکورد می‌سازد (چند خط).
const _longMessage =
    'این عملیات برگشت‌پذیر نیست و همهٔ کوپن‌های صادرشده در رشتهٔ '
    '«تخفیف نوروز ۱۴۰۵ · ۲۵٪» از دسترس خارج می‌شوند. مصرف‌های انجام‌شده '
    'در کیف پول کاربران باقی می‌ماند و برای بازگشت باید با پشتیبانی فنی '
    'تماس بگیرید؛ شناسهٔ رشته را همراه داشته باشید.';

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  for (final f in const [
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-Bold.ttf',
  ]) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

class _Opener extends StatelessWidget {
  const _Opener({required this.requireReason});

  final bool requireReason;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => showAdminConfirm(
            context,
            title: 'ابطال رشتهٔ صدور',
            message: _longMessage,
            confirmLabel: 'ابطال',
            danger: true,
            requireReason: requireReason,
          ),
          child: const Text('باز کردن تأیید'),
        ),
      ),
    );
  }
}

Future<void> _openConfirm(
  WidgetTester tester, {
  required bool requireReason,
  Size size = const Size(390, 844),
  double keyboard = 0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  // کیبوردِ باز، فضای دیدِ شیت را می‌خورد — سخت‌ترین حالتِ ارتفاع.
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  addTearDown(tester.view.reset);

  await _loadVazirmatn();
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(splashFactory: NoSplash.splashFactory),
      home: _Opener(requireReason: requireReason),
    ),
  );
  await tester.pump();
  await tester.tap(find.text('باز کردن تأیید'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  expect(find.text('ابطال رشتهٔ صدور'), findsOneWidget);
}

/// تا تهٔ بدنه پایین می‌رود؛ اورفلو معمولاً آن‌جا دیده می‌شود.
Future<void> _scrollToEnd(WidgetTester tester, int times) async {
  final from = Offset(
    tester.view.physicalSize.width / tester.view.devicePixelRatio / 2,
    tester.view.physicalSize.height / tester.view.devicePixelRatio * 0.6,
  );
  for (var i = 0; i < times; i++) {
    await tester.dragFrom(from, const Offset(0, -160));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  group('دیالوگ تأیید روی موبایل — بدون پیکسل اورفلو', () {
    testWidgets('۳۹۰×۸۴۴ با متنِ بلند و دلیلِ اجباری', (tester) async {
      await _openConfirm(tester, requireReason: true);
      await _scrollToEnd(tester, 8);

      // فیلدِ دلیل با اسکرولِ بدنه دیده می‌شود، نه اینکه از شیت بیرون بزند.
      expect(find.text('دلیل'), findsWidgets);
      expect(find.text('ثبت دلیل الزامی است.'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('۳۲۰×۵۶۸ (گوشیِ کوتاه) هم جا می‌شود', (tester) async {
      await _openConfirm(
        tester,
        requireReason: true,
        size: const Size(320, 568),
      );

      // گاردِ خودِ تست: محتوا واقعی‌اً بلندتر از شیت است (بدون اسکرول، قبل
      // از اصلاح همان‌جا پیکسل اورفلو می‌شد)؛ پس پیام باید با اسکرول جابه‌جا
      // شود، نه اینکه بی‌حرکت بماند.
      final before = tester.getTopLeft(find.text(_longMessage)).dy;
      await _scrollToEnd(tester, 10);
      expect(tester.getTopLeft(find.text(_longMessage)).dy, lessThan(before));

      expect(find.text('دلیل'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('کیبوردِ باز + گوشیِ کوتاه', (tester) async {
      await _openConfirm(
        tester,
        requireReason: true,
        size: const Size(390, 844),
        keyboard: 320,
      );
      await _scrollToEnd(tester, 8);

      expect(tester.takeException(), isNull);
    });

    testWidgets('خطای «دلیل الزامی است» ارتفاع نمی‌افزاید و اورفلو نمی‌دهد', (
      tester,
    ) async {
      await _openConfirm(
        tester,
        requireReason: true,
        size: const Size(320, 568),
      );
      await tester.tap(find.text('ابطال').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('ثبت دلیل الزامی است.'), findsOneWidget);
      await _scrollToEnd(tester, 10);
      expect(tester.takeException(), isNull);
    });

    testWidgets('تأییدِ بدون فیلدِ دلیل هم اسکرول می‌شود', (tester) async {
      await _openConfirm(
        tester,
        requireReason: false,
        size: const Size(320, 568),
      );
      await _scrollToEnd(tester, 6);

      expect(tester.takeException(), isNull);
      await tester.tap(find.text('ابطال').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('باز کردن تأیید'), findsOneWidget);
    });
  });

  group('بدنهٔ اسکرول‌شونده در شلِ موبایل — ارتفاع بسته و قابل پیمایش', () {
    testWidgets('لیستِ بلندِ ۴۰ موردی در ۳۲۰×۵۶۸ اورفلو نمی‌گیرد', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await _loadVazirmatn();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(splashFactory: NoSplash.splashFactory),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showAdminDialog<void>(
                    context,
                    title: 'رشته‌های صدور',
                    subtitle: 'فهرستِ بلند با اسکرولِ خودش',
                    icon: Icons.campaign_outlined,
                    body: ListView(
                      padding: const EdgeInsets.all(6),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        for (var i = 1; i <= 40; i++)
                          ListTile(
                            title: Text('رشتهٔ شمارهٔ $i'),
                            subtitle: const Text(
                              'پنجشنبه ۱۴ مهر ۱۴۰۵ · ۳۲۰ نفر',
                            ),
                          ),
                      ],
                    ),
                  ),
                  child: const Text('باز کردن فهرست'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('باز کردن فهرست'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('رشتهٔ شمارهٔ 1'), findsOneWidget);
      await _scrollToEnd(tester, 25);
      // تهٔ فهرست با اسکرولِ خودِ بدنه دیده می‌شود.
      expect(find.text('رشتهٔ شمارهٔ 40'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  // دیالوگ‌هایی که شاخهٔ موبایل ندارند و همین KitModal مرکزی را روی گوشی
  // می‌کشند (ویزارد پلن، انتخاب رویداد…): ردیفِ دکمه‌های عرض‌ثابتِ فوتر روی
  // ۳۲۰px از عرضِ مودال رد می‌شود و اورفلوی افقی می‌گرفت.
  group('فوترِ KitModal روی عرضِ باریک — بدون اورفلوی افقی', () {
    Future<void> openModal(WidgetTester tester, double width) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await _loadVazirmatn();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(splashFactory: NoSplash.splashFactory),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => DialogKit.show<void>(
                    context,
                    (ctx) => KitModal(
                      title: 'ایجاد پلن جدید',
                      onClose: () => Navigator.of(ctx).pop(),
                      body: ListView(
                        padding: const EdgeInsets.all(6),
                        children: [
                          for (var i = 1; i <= 12; i++)
                            ListTile(title: Text('مرحلهٔ $i')),
                        ],
                      ),
                      footer: Row(
                        children: [
                          KitPrimaryButton(
                            label: 'مرحله بعد',
                            width: 160,
                            onPressed: () {},
                          ),
                          const SizedBox(width: 10),
                          KitSecondaryButton(
                            label: 'مرحله قبل',
                            width: 120,
                            onPressed: () {},
                          ),
                          const Spacer(),
                          KitSecondaryButton(
                            label: 'انصراف',
                            width: 105,
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ),
                  ),
                  child: const Text('باز کردن ویزارد'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('باز کردن ویزارد'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('انصراف'), findsOneWidget);
    }

    testWidgets('گوشیِ ۳۲۰px: دکمه‌ها ستونی می‌شوند و اورفلو نمی‌گیرند', (
      tester,
    ) async {
      await openModal(tester, 320);

      // سه دکمه روی هم چیده شده‌اند (نه کنار هم در عرضِ ۲۷۲px).
      final top = tester.getTopLeft(find.text('مرحله بعد')).dy;
      final bottom = tester.getTopLeft(find.text('انصراف')).dy;
      expect(bottom - top, greaterThan(60));
      expect(tester.takeException(), isNull);
    });

    testWidgets('میزِ ۱۵۳۶px: ردیفِ تک‌خطیِ فوتر دست‌نخورده می‌ماند', (
      tester,
    ) async {
      await openModal(tester, 1536);

      final top = tester.getTopLeft(find.text('مرحله بعد')).dy;
      final bottom = tester.getTopLeft(find.text('انصراف')).dy;
      expect((bottom - top).abs(), lessThan(8));
      expect(tester.takeException(), isNull);
    });
  });
}
