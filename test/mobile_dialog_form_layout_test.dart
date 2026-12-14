// test/mobile_dialog_form_layout_test.dart
//
// قانون‌گذاری چیدمانِ فرم در دیالوگ موبایل (ONE-SOURCE کیت شیت):
//  ۱) کیبورد باز که شیت باید بالا بیاید و دکمهٔ CTA زیر کیبورد نماند
//     (از Flutter 3.32 خودِ showModalBottomSheet viewInsets را جبران نمی‌کند).
//  ۲) ارتفاع شیت از فضای دیده‌شده کم شود تا overflow رخ ندهد.
//  ۳) بدنهٔ دیالوگ ادمین روی شیت پدینگِ افقی داشته باشد؛ لیبل به لبهٔ
//     صفحه نچسبد.
//  ۴) MFormRow روی شیت باریک تک‌ستون و روی Modal پهن چندستونه بماند.
//  ۵) trailing (دکمهٔ حذف سطر) روی موبایل زیر فیلدها بماند و عرض
//     فیلدها از شیت بیرون نزند.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

const Size _phone = Size(430, 932);
const double _keyboardH = 300;

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  const files = [
    'IRANYekanX-Thin.ttf',
    'IRANYekanX-UltraLight.ttf',
    'IRANYekanX-Light.ttf',
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-DemiBold.ttf',
    'IRANYekanX-Bold.ttf',
    'IRANYekanX-ExtraBold.ttf',
    'IRANYekanX-Black.ttf',
    'IRANYekanX-Heavy.ttf',
    'IRANYekanX-ExtraBlack.ttf',
  ];
  for (final f in files) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$f'));
  }
  await loader.load();
}

/// میزبانی که با زدن دکمه، دیالوگ را از کیت باز می‌کند.
class _Host extends StatelessWidget {
  const _Host({required this.openLabel, required this.dialog, this.admin = false});

  final String openLabel;
  final WidgetBuilder dialog;
  final bool admin;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () {
                if (admin) {
                  showAdminDialog<void>(
                    ctx,
                    title: 'ویرایش تخفیف',
                    body: dialog(ctx),
                  );
                } else {
                  showMobileDialog<void>(ctx, dialog(ctx));
                }
              },
              child: Text(openLabel),
            ),
          ),
        ),
      ),
    );
  }
}

/// ضبط خطاهای layout (RenderFlex overflow و…) به‌جای پرتاب.
Future<List<Object>> _captureErrors(Future<void> Function() body) async {
  final errors = <Object>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) => errors.add(details.exception);
  try {
    await body();
  } finally {
    FlutterError.onError = previous;
  }
  return errors;
}

Widget _formSheet(int fieldCount) {
  return MobileDialogSheet(
    headerIcon: Icons.edit_outlined,
    title: 'افزودن بخش',
    subtitle: 'فیلدها را پر کنید',
    children: [
      for (int i = 1; i <= fieldCount; i++) ...[
        MDialogTextField(
          controller: TextEditingController(),
          label: 'فیلد $i',
          hint: 'مقدار',
        ),
        const SizedBox(height: 12),
      ],
      MDialogPrimaryButton(label: 'ذخیره', onPressed: () {}),
    ],
  );
}

void main() {
  setUpAll(_loadVazirmatn);

  Future<void> setPhone(WidgetTester tester, {required bool keyboard}) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = keyboard
        ? FakeViewPadding(bottom: _keyboardH)
        : FakeViewPadding.zero;
    addTearDown(tester.view.reset);
  }

  Future<void> openSheet(WidgetTester tester, WidgetBuilder sheet) async {
    await tester.pumpWidget(_Host(openLabel: 'باز کن', dialog: sheet));
    await tester.tap(find.text('باز کن'));
    await tester.pumpAndSettle();
  }

  testWidgets('کیبورد بسته — شیت تا کف صفحه می‌رسد و overflow ندارد', (
    tester,
  ) async {
    await setPhone(tester, keyboard: false);
    final errors = await _captureErrors(() => openSheet(tester, (_) => _formSheet(3)));
    expect(errors, isEmpty, reason: errors.join('\n'));
    expect(tester.getBottomRight(find.text('ذخیره')).dy, greaterThan(600));
  });

  testWidgets('کیبورد باز — CTA بالای کیبورد می‌ماند', (tester) async {
    await setPhone(tester, keyboard: true);
    final errors = await _captureErrors(() => openSheet(tester, (_) => _formSheet(3)));
    expect(errors, isEmpty, reason: errors.join('\n'));

    // فضای دیده‌شده = ۹۳۲ − ۳۰۰؛ لبهٔ پایین شیت نباید پایین‌تر برود.
    expect(
      tester.getBottomRight(find.text('ذخیره')).dy,
      lessThanOrEqualTo(_phone.height - _keyboardH + 0.5),
    );
    expect(tester.getTopLeft(find.text('افزودن بخش')).dy, greaterThanOrEqualTo(0));
  });

  testWidgets('فرم بلند + کیبورد — شیت از فضای دیده‌شده بزرگ‌تر نمی‌شود', (
    tester,
  ) async {
    await setPhone(tester, keyboard: true);
    final errors = await _captureErrors(() => openSheet(tester, (_) => _formSheet(12)));
    expect(errors, isEmpty, reason: errors.join('\n'));

    // هدر داخل شیت است و اسکرولِ بدنهٔ کیبورد را رد می‌کند؛ هیچ فرزندی
    // نباید زیر کیبورد یا بالای صفحه بیفتد.
    final sheetTop = tester.getTopLeft(find.text('افزودن بخش')).dy;
    expect(sheetTop, greaterThanOrEqualTo(0));
    expect(sheetTop, lessThanOrEqualTo(_phone.height - _keyboardH));
  });

  testWidgets('بدنهٔ دیالوگ ادمین روی شیت به لبه نمی‌چسبد', (tester) async {
    await setPhone(tester, keyboard: false);
    await tester.pumpWidget(
      _Host(
        admin: true,
        openLabel: 'باز کن',
        dialog: (_) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KitTextField(controller: TextEditingController(), label: 'عنوان تخفیف'),
            const SizedBox(height: 10),
            KitTextField(controller: TextEditingController(), label: 'مبلغ تخفیف'),
          ],
        ),
      ),
    );
    await tester.tap(find.text('باز کن'));
    await tester.pumpAndSettle();

    final labelRect = tester.getRect(find.text('عنوان تخفیف'));
    // RTL: لبهٔ راست لیبل باید به‌اندازهٔ pageGap از لبهٔ صفحه فاصله داشته باشد.
    expect(labelRect.right, lessThan(_phone.width - MDialogs.pageGap / 2));
    expect(labelRect.left, greaterThan(MDialogs.pageGap / 2));
  });

  testWidgets('MFormRow — باریک تک‌ستون، پهن چندستونه', (tester) async {
    Widget probe(double width) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: MFormRow(
                  children: [
                    const Text('الف'),
                    const Text('ب'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    tester.view.devicePixelRatio = 1.0;

    tester.view.physicalSize = const Size(430, 932);
    await tester.pumpWidget(probe(320));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('الف')).dy,
        lessThan(tester.getTopLeft(find.text('ب')).dy));

    tester.view.physicalSize = const Size(1200, 932);
    await tester.pumpWidget(probe(700));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('الف')).dy,
        closeTo(tester.getTopLeft(find.text('ب')).dy, 0.5));
    expect(tester.getTopLeft(find.text('ب')).dx,
        lessThan(tester.getTopLeft(find.text('الف')).dx));
  });

  testWidgets('MFormRow + trailing — سطرهای چندفیلدی روی شیت وا نمی‌دهند', (
    tester,
  ) async {
    await setPhone(tester, keyboard: false);
    // ساختار معادل _tierRow کمپین: سه فیلد + دکمهٔ حذف.
    final errors = await _captureErrors(
      () => openSheet(
        tester,
        (_) => MobileDialogSheet(
          headerIcon: Icons.campaign_outlined,
          title: 'پله‌های جایزه',
          subtitle: 'آستانه و جایزه هر پله',
          children: [
            for (int i = 0; i < 3; i++) ...[
              MFormRow(
                crossAxisAlignment: CrossAxisAlignment.end,
                trailing: IconButton(
                  tooltip: 'حذف پله',
                  onPressed: () {},
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                ),
                children: [
                  MDialogTextField(
                    controller: TextEditingController(),
                    label: 'آستانه $i',
                    hint: 'تومان',
                  ),
                  MDialogTextField(
                    controller: TextEditingController(),
                    label: 'نوع جایزه $i',
                    hint: 'انتخاب',
                  ),
                  MDialogTextField(
                    controller: TextEditingController(),
                    label: 'مبلغ $i',
                    hint: 'تومان',
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            MDialogPrimaryButton(label: 'ذخیره', onPressed: () {}),
          ],
        ),
      ),
    );
    expect(errors, isEmpty, reason: errors.join('\n'));

    // موبایل: سه فیلد پشت‌سرهم‌اند (نه سه ستونِ ~۱۰۰pxی)…
    expect(
      tester.getTopLeft(find.text('آستانه 0')).dy,
      lessThan(tester.getTopLeft(find.text('مبلغ 0')).dy),
    );
    // … و عرض هر فیلد داخل شیت می‌ماند.
    final fieldRect = tester.getRect(find.text('آستانه 0'));
    expect(fieldRect.right, lessThanOrEqualTo(_phone.width - MDialogs.pageGap / 2));
    // دکمهٔ حذف زیر فیلدها و چسبیده به انتهای خط (RTL = چپ صفحه).
    expect(
      tester.getTopLeft(find.byTooltip('حذف پله').first).dy,
      greaterThan(tester.getBottomRight(find.text('مبلغ 0')).dy),
    );
  });
}
