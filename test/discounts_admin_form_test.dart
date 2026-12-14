// test/discounts_admin_form_test.dart
//
// رفتار شرطیِ فرم‌های تخفیف (§10.12 / §10.13): نوع و شیوهٔ اعمال اول
// گرفته می‌شوند و فیلدهای وابسته با آن‌ها ظاهر/ناپدید می‌شوند؛ هر فیلد
// انتخابی هم جعبۀ جستجو است، نه چیپ یا متنِ شناسه.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/discounts_admin_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/discounts_admin_issuance.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/discounts_admin_targeting.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';

class _FakeAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _FakeAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      handler(options);
}

ResponseBody _ok(Object data) => ResponseBody.fromString(
      jsonEncode({'success': true, 'status_code': 200, 'message': 'ok', 'data': data}),
      200,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );

void main() {
  final requests = <RequestOptions>[];

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    requests.clear();
    ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
      requests.add(o);
      if (o.path.endsWith('target-kinds/')) {
        return _ok(const {
          'kinds': [
            {'kind': 'COURSE', 'label': 'دوره', 'pickable': true},
          ],
          'categories': [],
        });
      }
      if (o.path.endsWith('taxonomy-options/')) {
        return _ok(const [
          {'value': 1, 'label': 'دورهٔ پایتون'},
          {'value': 2, 'label': 'دورهٔ ریاضی'},
        ]);
      }
      if (o.path.endsWith('audience-options/')) {
        return _ok(const [
          {'value': 41, 'label': 'سارا محمدی · ۰۹۱۲۰۰۰۰۰۰۰'},
        ]);
      }
      if (o.path.endsWith('admin/grants/')) {
        return _ok(const {
          'results': [
            {
              'id': 3,
              'code': 'NWRUZ-AB12CD34',
              'discount': 8,
              'discount_title': 'کد نوروز',
              'ends_at': '2026-12-01T10:00:00Z',
              'is_usable': true,
              'customer': 41,
              'owner': 'سارا محمدی',
              'status': 'ACTIVE',
            },
          ],
          'count': 1,
          'total_pages': 1,
          'current_page': 1,
        });
      }
      return _ok(const {});
    });
  });

  void desktop(WidgetTester tester) {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  Future<void> open(
    WidgetTester tester,
    Future<Object?> Function(BuildContext) op,
  ) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => op(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Finder fieldFor(String label) => find.descendant(
        of: find
            .ancestor(of: find.text(label), matching: find.byType(Column))
            .first,
        matching: find.byType(TextField),
      );

  group('Discount form: type and mode drive the inputs', () {
    testWidgets('opens percent + coupon: code, percent value and ceiling',
        (tester) async {
      desktop(tester);
      await open(tester, (c) => showDiscountFormDialog(c));
      expect(find.text('شیوهٔ اعمال'), findsOneWidget);
      expect(find.text('نوع تخفیف'), findsOneWidget);
      expect(find.text('کد تخفیف'), findsOneWidget);
      expect(find.text('درصد تخفیف'), findsOneWidget);
      expect(find.text('سقف مبلغ تخفیف'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fixed amount hides the ceiling and re-asks the value',
        (tester) async {
      desktop(tester);
      await open(tester, (c) => showDiscountFormDialog(c));
      await tester.enterText(fieldFor('درصد تخفیف'), '20');
      await tester.pump();

      await tester.tap(find.text('مبلغ ثابت'));
      await tester.pumpAndSettle();

      expect(find.text('سقف مبلغ تخفیف'), findsNothing);
      expect(find.text('مبلغ تخفیف'), findsOneWidget);
      // مقدار درصدی قبلی برای مبلغ معنا ندارد و پاک می‌شود.
      expect(tester.widget<TextField>(fieldFor('مبلغ تخفیف')).controller!.text,
          isEmpty);
    });

    testWidgets('automatic discount has no code field', (tester) async {
      desktop(tester);
      await open(tester, (c) => showDiscountFormDialog(c));
      await tester.tap(find.text('خودکار روی سبد'));
      await tester.pumpAndSettle();
      expect(find.text('کد تخفیف'), findsNothing);

      await tester.tap(find.text('کد دار (کوپن)'));
      await tester.pumpAndSettle();
      expect(find.text('کد تخفیف'), findsOneWidget);
    });

    testWidgets('a coded coupon without a code names that field',
        (tester) async {
      desktop(tester);
      await open(tester, (c) => showDiscountFormDialog(c));
      await tester.enterText(fieldFor('عنوان'), 'نوروز');
      await tester.enterText(fieldFor('درصد تخفیف'), '20');
      await tester.pump();
      await tester.tap(find.text('ایجاد'));
      await tester.pumpAndSettle();
      expect(find.text('برای کوپن، کد تخفیف الزامی است'), findsOneWidget);
    });
  });

  group('Target rule editor', () {
    Future<void> editor(WidgetTester tester, List<TargetKind> kinds,
        Map<String, dynamic> rule) async {
      desktop(tester);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 900,
            child: SingleChildScrollView(
              child: TargetRuleEditor(
                kinds: TargetKindsModel(kinds: kinds),
                initial: rule,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    const course = TargetKind(
      kind: 'COURSE',
      label: 'دوره',
      pickable: true,
      options: [TaxonomyOption(value: 7, label: 'دورهٔ هوش مصنوعی')],
    );

    testWidgets('a kind with an option source gets the searchable box',
        (tester) async {
      await editor(tester, const [course], const {
        'include': [
          {'kind': 'COURSE', 'ids': [7]}
        ]
      });
      expect(find.byType(AdminOptionPicker), findsOneWidget);
      expect(find.text('دورهٔ هوش مصنوعی'), findsWidgets);
      expect(find.text('شناسه‌ها، با ویرگول جدا کنید'), findsNothing);
    });

    testWidgets('a kind without an option source still takes ids by hand',
        (tester) async {
      await editor(
        tester,
        const [TargetKind(kind: 'SERVICE', label: 'خدمت')],
        const {
          'include': [
            {'kind': 'SERVICE', 'ids': [3]}
          ]
        },
      );
      expect(find.byType(AdminOptionPicker), findsNothing);
      expect(find.text('شناسه‌ها، با ویرگول جدا کنید'), findsOneWidget);
    });
  });

  group('Issuance form: the same dependency order', () {
    testWidgets('pattern picker comes first and sms body follows the switch',
        (tester) async {
      desktop(tester);
      const coupon = DiscountModel(id: 4, title: 'نوروز', code: 'NOORUZ');
      await open(tester, (c) => showCouponBatchDialog(c, discount: coupon));

      expect(find.byType(AdminOptionPicker), findsWidgets);
      expect(find.text('متن پیامک'), findsOneWidget);

      await tester.tap(find.byType(KitToggle).first);
      await tester.pumpAndSettle();
      expect(find.text('متن پیامک'), findsNothing);
    });

    testWidgets('randomness only exists next to a sample count',
        (tester) async {
      desktop(tester);
      const coupon = DiscountModel(id: 4, title: 'نوروز', code: 'NOORUZ');
      await open(tester, (c) => showCouponBatchDialog(c, discount: coupon));

      expect(find.text('انتخاب تصادفی'), findsNothing);
      await tester.enterText(fieldFor('تعداد مخاطب'), '30');
      await tester.pump();
      expect(find.text('انتخاب تصادفی'), findsOneWidget);
    });
  });

  group('AdminOptionPicker', () {
    testWidgets('searches on the server and returns the chosen rows',
        (tester) async {
      desktop(tester);
      List<TaxonomyOption>? picked;
      var queries = <String>[];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 460,
              child: AdminOptionPicker(
                label: 'دورهٔ مشمول',
                selected: const [],
                onChanged: (rows) => picked = rows,
                load: (q) async {
                  queries.add(q);
                  return [
                    for (final o in const [
                      TaxonomyOption(value: 1, label: 'دورهٔ پایتون'),
                      TaxonomyOption(value: 2, label: 'دورهٔ ریاضی'),
                    ])
                      if (q.isEmpty || o.label.contains(q)) o,
                  ];
                },
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(AdminOptionPicker),
          matching: find.byType(InkWell),
        ),
      );
      await tester.pumpAndSettle();
      expect(queries, ['']);

      await tester.enterText(find.byType(TextField).last, 'ریاضی');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(queries.last, 'ریاضی');

      await tester.tap(find.text('دورهٔ ریاضی').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('ثبت انتخاب'));
      await tester.pumpAndSettle();

      expect(picked?.single.label, 'دورهٔ ریاضی');
      expect(find.text('ثبت انتخاب'), findsNothing);
    });

    testWidgets('single-select closes with the tapped row', (tester) async {
      desktop(tester);
      List<TaxonomyOption>? picked;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 460,
              child: AdminOptionPicker(
                label: 'الگوی تخفیف',
                multiple: false,
                selected: const [],
                onChanged: (rows) => picked = rows,
                staticOptions: const [
                  TaxonomyOption(value: 4, label: 'نوروز'),
                ],
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AdminOptionPicker),
          matching: find.byType(InkWell),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('نوروز').last);
      await tester.pumpAndSettle();

      expect(picked?.single.value, 4);
      expect(find.text('ثبت انتخاب'), findsNothing);
    });
  });

  group('کوپن‌های یک نفر', () {
    Future<void> openPanel(WidgetTester tester) async {
      desktop(tester);
      await open(tester, (c) => showPersonCouponsDialog(c));
    }

    Future<void> pickPerson(WidgetTester tester) async {
      await tester.tap(
        find.descendant(
          of: find.byType(AdminOptionPicker),
          matching: find.byType(InkWell),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('سارا محمدی · ۰۹۱۲۰۰۰۰۰۰۰').last);
      await tester.pumpAndSettle();
    }

    void serveGrant({required bool usable}) {
      ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
        if (o.path.endsWith('audience-options/')) {
          return _ok(const [
            {'value': 41, 'label': 'سارا محمدی · ۰۹۱۲۰۰۰۰۰۰۰'},
          ]);
        }
        return _ok({
          'results': [
            {
              'id': 3,
              'code': 'NWRUZ-AB12CD34',
              'discount': 8,
              'discount_title': 'کد نوروز',
              'ends_at': usable
                  ? '2026-12-01T10:00:00Z'
                  : '2026-01-01T10:00:00Z',
              'is_usable': usable,
              'customer': 41,
              'owner': 'سارا محمدی',
              'status': 'ACTIVE',
            },
          ],
          'count': 1,
          'total_pages': 1,
          'current_page': 1,
        });
      });
    }

    testWidgets('nothing is fetched until a person is picked', (tester) async {
      await openPanel(tester);
      expect(find.text('صاحب کوپن'), findsOneWidget);
      expect(
        find.text('برای دیدن کوپن‌ها یک نفر را انتخاب کنید یا جستجو کنید.'),
        findsOneWidget,
      );
      expect(
        requests.where((o) => o.path.endsWith('admin/grants/')),
        isEmpty,
      );
    });

    testWidgets('the person comes from the searchable picker, not a typed id',
        (tester) async {
      await openPanel(tester);
      await pickPerson(tester);

      final grants = requests
          .where((o) => o.path.endsWith('admin/grants/'))
          .toList();
      expect(
        requests.firstWhere((o) => o.path.endsWith('audience-options/'))
            .queryParameters['key'],
        'customer_ids',
      );
      expect(grants.single.queryParameters['customer'], 41);
      expect(find.text('NWRUZ-AB12CD34'), findsOneWidget);
      expect(find.byIcon(Icons.block_rounded), findsOneWidget);
    });

    testWidgets('an expired code is named, not offered for revoke',
        (tester) async {
      serveGrant(usable: false);
      await openPanel(tester);
      await pickPerson(tester);

      expect(find.text('منقضی'), findsOneWidget);
      expect(find.byIcon(Icons.block_rounded), findsNothing);
    });

    testWidgets('status filter narrows the same query', (tester) async {
      await openPanel(tester);
      await pickPerson(tester);

      await tester.tap(find.text('همه وضعیت‌ها'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('باطل‌شده'));
      await tester.pumpAndSettle();

      final last = requests
          .where((o) => o.path.endsWith('admin/grants/'))
          .last;
      expect(last.queryParameters['status'], 'REVOKED');
      expect(last.queryParameters['customer'], 41);
    });
  });
}
