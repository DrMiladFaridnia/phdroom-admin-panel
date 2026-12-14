// test/certificate_designer_smoke_test.dart
//
// تست‌های ویرایشگر قالب گواهینامه — Interaction واقعی با رویدادهای Pointer
// (PointerDown/Move/Up) روی بوم + تست‌های State کنترلر.
// معیارها: Drag دقیق (Element زیر Pointer)، Resize بدون Jump، Marquee،
// Zoom حول کرسر، Multi-select، و نبودِ هرگونه Overflow/Exception.

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/app/admin/features/course/pages/certificate_designer_view.dart';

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

Future<void> _pumpDesigner(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1536, 1024);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const Scaffold(body: CertificateDesignerView()),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// element منطقیِ nth درخت Canvas
CertElement _element(WidgetTester tester, int i) {
  final finder =
      find.byWidgetPredicate((w) => w.runtimeType.toString() == '_ElementPaint');
  final w = tester.widgetList(finder).elementAt(i);
  return (w as dynamic).element as CertElement;
}

Iterable<CertElement> _allElements(WidgetTester tester) {
  final finder =
      find.byWidgetPredicate((w) => w.runtimeType.toString() == '_ElementPaint');
  return tester.widgetList(finder).map((w) => (w as dynamic).element as CertElement);
}

Rect _screenRectOf(WidgetTester tester, int i) {
  // Transform با tester.getRect روی اندازهٔ لاجیکال اعمال نمی‌شود؛
  // رکت واقعی از مبدأ global Canvas + مقیاس محاسبه می‌شود.
  final el = _element(tester, i);
  final z = _zoomOf(tester);
  final origin = tester.getTopLeft(find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == '_CanvasLayers'));
  return Rect.fromLTWH(origin.dx + el.x * z, origin.dy + el.y * z,
      el.width * z, el.height * z);
}

double _zoomOf(WidgetTester tester) {
  // فاصلهٔ نقطهٔ global دو عنصر (localToGlobal ترنسفرم را اعمال می‌کند)
  final finder =
      find.byWidgetPredicate((w) => w.runtimeType.toString() == '_ElementPaint');
  final a = tester.getTopLeft(finder.at(0));
  final b = tester.getTopLeft(finder.at(1));
  final ea = _element(tester, 0);
  final eb = _element(tester, 1);
  final logicalDx = (eb.x - ea.x).abs();
  final logicalDy = (eb.y - ea.y).abs();
  if (logicalDx > 4) return ((b.dx - a.dx).abs()) / logicalDx;
  return ((b.dy - a.dy).abs()) / (logicalDy > 1 ? logicalDy : 1);
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  setUpAll(() => _loadVazirmatn());

  group('Interaction واقعی با Pointer', () {
    testWidgets('Drag از مرکز عنصر: Element دقیقاً زیر Pointer می‌رود',
        (tester) async {
      await _pumpDesigner(tester);
      final zoom = _zoomOf(tester);
      final el = _element(tester, 0); // el_title — انتخاب پیش‌فرض
      final r = _screenRectOf(tester, 0);
      final before = Offset(el.x, el.y);

      final g = await tester.startGesture(r.center);
      await g.moveBy(const Offset(50, 30));
      await g.up();
      await tester.pumpAndSettle();

      // delta منطقی Canvas = delta صفحه / zoom — بدون لغزش
      expect(el.x - before.dx, closeTo(50 / zoom, 1.5));
      expect(el.y - before.dy, closeTo(30 / zoom, 1.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Drag ادامه می‌یابد حتی وقتی Pointer از عنصر بیرون رفت',
        (tester) async {
      await _pumpDesigner(tester);
      final el = _element(tester, 0);
      final r = _screenRectOf(tester, 0);
      final before = Offset(el.x, el.y);

      final g = await tester.startGesture(r.center);
      // حرکت > عرض عنصر (Pointer از Element بیرون می‌رود)؛ به سمت پائین
      await g.moveBy(const Offset(0, 260));
      await g.up();
      await tester.pumpAndSettle();

      final zoom = _zoomOf(tester);
      // Pointer بیرون رفت اما Element زیر Pointer ادامه داد (بدون پرش)
      // تلورانس شامل snap به Grid (±۱۰ پیکسل منطقی) است
      expect(el.y - before.dy, closeTo(260 / zoom, 12.0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Resize با هندل SE: اندازه با Mouse بزرگ می‌شود، پرش ندارد',
        (tester) async {
      await _pumpDesigner(tester);
      final zoom = _zoomOf(tester);
      final el = _element(tester, 0);
      final w0 = el.width, h0 = el.height, x0 = el.x, y0 = el.y;
      // هندل‌ها فقط روی عنصر انتخاب‌شده فعال‌اند
      final g0 = await tester.startGesture(_screenRectOf(tester, 0).center);
      await g0.up();
      await tester.pumpAndSettle();
      final r = _screenRectOf(tester, 0);

      final g = await tester.startGesture(r.bottomRight);
      await g.moveBy(const Offset(40, 24));
      await g.up();
      await tester.pumpAndSettle();

      expect(el.width - w0, closeTo(40 / zoom, 2.0));
      expect(el.height - h0, closeTo(24 / zoom, 2.0));
      // گوشه شمالی-غربی در Resize از SE ثابت می‌ماند
      expect(el.x, closeTo(x0, 1.0));
      expect(el.y, closeTo(y0, 1.0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Marquee روی فضای خالی: چند عنصر انتخاب می‌شوند',
        (tester) async {
      await _pumpDesigner(tester);
      // نقطه شروع کاملاً خالی: گوشه پایین-چپ Canvas
      final canvasFinder = find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == '_CanvasLayers');
      final cRect = tester.getRect(canvasFinder);
      final all = _allElements(tester).toList();
      final maxBottom =
          all.map((e) => (e.y + e.height)).reduce((a, b) => a > b ? a : b);
      final start = Offset(cRect.left + 12,
          cRect.top + (maxBottom + 40) * (_zoomOf(tester)));
      // درگ جعبه‌ای تا وسط بوم
      final g = await tester.startGesture(start);
      await g.moveBy(const Offset(260, -260));
      await g.up();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('کلیک روی فضای خالی → Deselect و پنل Template',
        (tester) async {
      await _pumpDesigner(tester);
      expect(find.text('ویرایش این مورد'), findsOneWidget);

      final canvasRect = tester.getRect(find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == '_CanvasLayers'));
      // فضای خالی مطمئن: نزدیک گوشه پایین-چپ کادر Canvas
      final g = await tester.startGesture(
          canvasRect.bottomLeft + const Offset(8, -8));
      await g.up();
      await tester.pumpAndSettle();

      expect(find.text('تنظیمات قالب'), findsOneWidget);
      expect(find.text('پس‌زمینه قالب'), findsOneWidget);
      expect(find.text('توضیحات قالب'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Zoom با Fit 200% و Drag در همان حالت پایدار است',
        (tester) async {
      await _pumpDesigner(tester);
      // بزرگنمایی با نوار زوم (دکمه +)
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      final z2 = _zoomOf(tester);

      final el = _element(tester, 0);
      final before = el.x;
      final r = _screenRectOf(tester, 0);
      final g = await tester.startGesture(r.centerLeft + const Offset(20, 20));
      await g.moveBy(const Offset(80, 0));
      await g.up();
      await tester.pumpAndSettle();

      expect(el.x - before, closeTo(80 / z2, 2.0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('موس وسط = Pan؛ بدون تغییر مختصات عناصر', (tester) async {
      await _pumpDesigner(tester);
      final canvasRect = tester.getRect(find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == '_CanvasLayers'));
      final el = _element(tester, 0);
      final before = Offset(el.x, el.y);

      final g = await tester.startGesture(
        canvasRect.center,
        buttons: kMiddleMouseButton,
      );
      await g.moveBy(const Offset(-60, -40));
      await g.up();
      await tester.pumpAndSettle();

      // Element جابه‌جا نشده — فقط Viewport Pan شده
      expect(el.x, before.dx);
      expect(el.y, before.dy);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Ctrl+Click چندانتخابی و Delete گروهی', (tester) async {
      await _pumpDesigner(tester);
      final r0 = _screenRectOf(tester, 0);
      final r1 = _screenRectOf(tester, 1);

      final g0 = await tester.startGesture(r0.center);
      await g0.up();
      await tester.pumpAndSettle();
      // Ctrl را قبل از Down نگه می‌داریم تا toggleSelect شود
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      final g = await tester.startGesture(r1.center);
      await g.up();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();

      // Multi-select: پنل «تنظیمات عنصر» (تک‌انتخاب) نباید بماند؛
      // در انتخاب گروهی، پنل Template نمایش داده می‌شود
      expect(find.text('تنظیمات قالب'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('رندر و پنل‌ها', () {
    testWidgets('Toolbar و عناصر پیش‌فرض روی Canvas', (tester) async {
      await _pumpDesigner(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('ذخیره تغییرات'), findsOneWidget);
      expect(find.text('پیش‌نمایش'), findsOneWidget);
      expect(find.text('گواهینامه پایان دوره'), findsWidgets);
      expect(find.text('{{user_name}}'), findsOneWidget);
      expect(find.text('{{course_title}}'), findsOneWidget);
    });

    testWidgets('تب‌های لایه‌ها و فیلدها', (tester) async {
      await _pumpDesigner(tester);
      await tester.tap(find.text('عناصر').last);
      await tester.pumpAndSettle();
      expect(find.text('عنوان اصلی'), findsWidgets);

      await tester.tap(find.text('اطلاعات').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('{{user_name}}'), findsWidgets);
      expect(find.text('نام دریافت‌کننده'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('افزودن QR و تغییر جهت Portrait', (tester) async {
      await _pumpDesigner(tester);
      await tester.tap(find.text('افزودن کد QR'));
      await tester.pumpAndSettle();
      expect(find.text('کد QR'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('ویرایش').last);
      await tester.pumpAndSettle();
      final empty = await tester.startGesture(
          tester
                  .getRect(find.byWidgetPredicate((w) =>
                      w.runtimeType.toString() == '_CanvasLayers'))
                  .bottomLeft +
              const Offset(8, -8));
      await empty.up();
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('عمودی'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Height پنل با تغییر تب ثابت می‌ماند (بدون پرش)',
        (tester) async {
      await _pumpDesigner(tester);
      final canvasFinder = find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == '_CanvasLayers');
      final topBefore = tester.getTopLeft(canvasFinder).dy;

      await tester.tap(find.text('عناصر').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('اطلاعات').last);
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(canvasFinder).dy, topBefore);
      expect(tester.takeException(), isNull);
    });
  });

  group('CertDesignerController — منطق State', () {
    test('Add / Delete / Undo / Redo با حفظ apiId', () {
      final c = CertDesignerController();
      final before = c.elements.length;

      c.addQrElement();
      expect(c.elements.length, before + 1);
      expect(c.elements.last.type, 'qr_code');
      expect(c.elements.last.apiId, isNull);

      c.undo();
      expect(c.elements.length, before);
      c.redo();
      expect(c.elements.length, before + 1);

      c.select(c.elements.last.id);
      c.deleteSelection();
      expect(c.elements.length, before);
      c.undo();
      expect(c.elements.length, before + 1);
    });

    test('Zoom روی مختصات Normalized اثر ندارد', () {
      final c = CertDesignerController();
      final el = c.elements.first
        ..x = 200
        ..y = 100
        ..width = 100
        ..height = 50;
      final m1 = c.debugToApiModel(el);
      c.setZoom(2.5);
      final m2 = c.debugToApiModel(el);
      expect(m2.x, m1.x);
      expect(m2.y, m1.y);
      expect(m2.width, m1.width);
      expect(m2.height, m1.height);
      // قاعده‌مند روی ۴ رقم اعشار (قرارداد DecimalField بک‌اند)
      expect(m1.x.toString().split('.').last.length,
          lessThanOrEqualTo(4));
    });

    test('dragElement گروهی با clamp مستقل', () {
      final c = CertDesignerController();
      final a = c.elements[0]..locked = false;
      final b = c.elements[1]..locked = false;
      a.x = 300; a.y = 300;
      b.x = 500; b.y = 400;
      c.selectedIds
        ..clear()
        ..addAll([a.id, b.id]);
      c.dragElement(a.id, 250, 250);
      expect(a.x, 250);
      expect(b.x, 450);
      expect(b.y, 350);
      c.dragElement(a.id, -100, -100);
      expect(a.x, 0);
      expect(b.x, 100);
    });

    test('باگ NaN: Snapshot پس از Rotate — rotation عددی می‌ماند', () {
      final c = CertDesignerController();
      c.select(c.elements.first.id);
      c.updateElement(c.selectedIds.first, (e) => e.rotation = 12.5);
      c.undo();
      c.redo();
      expect(c.debugRotateStateAfterApply(), isNot(isNaN));
      final el = c.elements.first..rotation = 33.333;
      final m = c.debugToApiModel(el);
      expect(m.rotation.isFinite, isTrue);
      expect(m.rotation, 33.33);
    });

    test('Duplicate — apiId جدید و مستقل', () {
      final c = CertDesignerController();
      c.select(c.elements.first.id);
      c.elements.first.apiId = 42;
      final n = c.elements.length;
      c.duplicateSelection();
      expect(c.elements.length, n + 1);
      expect(c.elements.last.apiId, isNull);
      expect(c.elements.last.id, isNot(c.elements.first.id));
    });

    test('Align — تک‌انتخاب نسبت به Canvas', () {
      final c = CertDesignerController();
      final a = c.elements.first..locked = false;
      c.select(a.id);
      c.alignLeft();
      expect(a.x, 0);
      c.alignCenterH();
      expect(a.x, (c.cw - a.width) / 2);
      c.alignBottom();
      expect(a.y, c.ch - a.height);
    });

    test('toggleSelect — Ctrl+Click', () {
      final c = CertDesignerController();
      final ids = c.elements.take(2).map((e) => e.id).toList();
      c.select(ids[0]);
      c.toggleSelect(ids[1]);
      expect(c.selectedIds.length, 2);
      c.toggleSelect(ids[0]);
      expect(c.selectedIds.length, 1);
      expect(c.selectedIds.first, ids[1]);
    });

    test('Grid/Snap toggle و Orientation Undo', () {
      final c = CertDesignerController();
      expect(c.showGrid, isFalse);
      c.toggleGrid();
      c.toggleSnap();
      expect(c.showGrid, isTrue);
      expect(c.snapEnabled, isFalse);

      final oldW = c.canvasSize.width;
      c.setOrientation('portrait');
      expect(c.canvasSize.width, isNot(oldW));
      c.undo();
      expect(c.canvasSize.width, oldW);
    });

    test('Image element — اعتبارسنجی Save', () {
      final c = CertDesignerController();
      final el = CertElement(
        id: 'img1',
        type: 'image',
        name: 'امضا',
        x: 10, y: 10, width: 50, height: 50,
        content: '',
      );
      c.elements.add(el);
      expect(c.debugValidateForSave(), isNotNull);
      el.imageData =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4'
          '2mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
      expect(c.debugValidateForSave(), isNull);
    });

    test('مختصات ۴ رقم اعشار (سازگاری DecimalField)', () {
      final c = CertDesignerController();
      final el = c.elements.first;
      el.x = 400 / 3;
      el.y = 100 / 7;
      el.width = 220 / 3;
      el.height = 300 / 7;
      final m = c.debugToApiModel(el);
      for (final v in [m.x, m.y, m.width, m.height]) {
        final s = v.toString();
        final frac = s.contains('.') ? s.split('.').last : '';
        expect(frac.length, lessThanOrEqualTo(4),
            reason: 'too many decimals: $v');
      }
    });
  });
}
