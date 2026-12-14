// test/campaign_banner_admin_test.dart
//
// بنر کمپین در ادمین: تصویری که آپلود شده باید در دیالوگ «جزئیات» و در
// پیش‌نمایش فرم ویرایش بار شود (مسیر نسبی /media/ با هاست API کامل می‌شود)،
// و انتخاب تازه باید با جابه‌جایی میان گام‌های ویزارد زنده بماند تا هنگام
// «ایجاد کمپین» واقعاً به سرور برسد.

import 'dart:convert';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/campaigns_admin_dialogs.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

const _bannerPath = '/media/campaigns/banners/2026/09/pub.png';

/// امضای هشت‌بایتی PNG — همان چیزی که در بدنهٔ multipart انتظار داریم.
const _pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

class _FakeAdapter implements HttpClientAdapter {
  final List<RequestOptions> captured = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (requestStream != null) {
      final bytes = await requestStream.fold<List<int>>(
        <int>[],
        (a, c) => a..addAll(c),
      );
      // متنِ خامِ multipart بعداً برای ثابت‌کردن رسیدن بایت‌های تصویر خوانده
      // می‌شود؛ decode کردن آن با utf8 بایت‌ها را از بین می‌برد.
      options.extra['raw'] = bytes;
      options.extra['body'] = utf8.decode(bytes, allowMalformed: true);
    }
    captured.add(options);
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': 200,
        'data': _route(options),
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  dynamic _route(RequestOptions o) {
    final p = o.path;
    if (p.contains('/stages/') && o.method == 'GET') {
      return const <Map<String, dynamic>>[];
    }
    return const {'id': 7, 'code': 'C-7', 'title': 'کمپین'};
  }

  RequestOptions? get bannerUpload =>
      captured.cast<RequestOptions?>().firstWhere(
        (o) => o!.path.endsWith('campaigns/admin/7/banner/'),
        orElse: () => null,
      );
}

/// گالری ساختگی: همان بایت‌های PNG را برمی‌گرداند که یک انتخاب واقعی.
class _FakeImagePicker extends ImagePickerPlatform {
  _FakeImagePicker(this.bytes);

  final Uint8List bytes;
  int calls = 0;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    calls++;
    // در IO همان `path` نام فایل را می‌سازد، پس پسوند واقعی لازم است.
    return XFile.fromData(
      bytes,
      path: 'banner.png',
      name: 'banner.png',
      mimeType: 'image/png',
    );
  }
}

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

Future<void> _open(WidgetTester tester, void Function(BuildContext) op) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(splashFactory: NoSplash.splashFactory),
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
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String label) async {
  final target = find.text(label).first;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

CampaignModel _campaign({String? banner}) => CampaignModel(
  id: 7,
  code: 'AUTUMN',
  title: 'جشن پاییز',
  startsAt: DateTime(2026, 9, 1),
  endsAt: DateTime(2026, 10, 1),
  bannerImage: banner,
);

/// کمپینِ تکرارشده: گام اول با کد/عنوان/بازه پر می‌شود تا ویزارد بدون
/// تقویم به گام «ظاهر و بنر» برسد.
Future<void> _openAtAppearance(WidgetTester tester, CampaignModel base) async {
  await _open(
    tester,
    (c) => showCampaignFormDialog(c, existing: base, duplicate: true).ignore(),
  );
  await _tapText(tester, 'گام بعد');
  await _tapText(tester, 'گام بعد');
  await _tapText(tester, 'گام بعد');
  expect(find.text('تصویر بنر'), findsOneWidget);
}

/// PNG واقعی ۱۲۰۰×۵۰۰ — عرض و نسبتش قواعد بک‌اند را قبول می‌کند.
Future<Uint8List> _pngBytes(WidgetTester tester) async {
  late Uint8List bytes;
  await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(
      const Rect.fromLTWH(0, 0, 1200, 500),
      Paint()..color = const Color(0xFF0A8BC2),
    );
    final image = await recorder.endRecording().toImage(1200, 500);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    bytes = data!.buffer.asUint8List();
  });
  return bytes;
}

Iterable<String> _networkUrls(WidgetTester tester) => tester
    .widgetList<Image>(find.byType(Image))
    .where((i) => i.image is NetworkImage)
    .map((i) => (i.image as NetworkImage).url);

bool _showsMemoryPreview(WidgetTester tester) => tester
    .widgetList<Image>(find.byType(Image))
    .any((i) => i.image is MemoryImage);

bool _containsSequence(List<int> haystack, List<int> needle) {
  for (var i = 0; i + needle.length <= haystack.length; i++) {
    var hit = true;
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) {
        hit = false;
        break;
      }
    }
    if (hit) return true;
  }
  return false;
}

void main() {
  setUpAll(_loadVazirmatn);

  late _FakeAdapter adapter;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    adapter = _FakeAdapter();
    ApiClient().dio.httpClientAdapter = adapter;
  });

  void surface(WidgetTester tester) {
    tester.view.physicalSize = const Size(1536, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  group('نمایش بنرِ ذخیره‌شده در ادمین', () {
    testWidgets('دیالوگ جزئیات، بنر را با هاست API بار می‌کند', (tester) async {
      surface(tester);
      await _open(
        tester,
        (c) => showCampaignDetailsDialog(c, _campaign(banner: _bannerPath)),
      );
      expect(
        _networkUrls(tester),
        contains('${AppConfig.apiBaseUrl}$_bannerPath'),
      );
      expect(
        _networkUrls(tester).any((u) => u.startsWith('/media/')),
        isFalse,
        reason: 'مسیر بی‌هاست هیچ‌وقت بار نمی‌شود',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('فرم ویرایش، بنر فعلی را در گام «ظاهر و بنر» نشان می‌دهد', (
      tester,
    ) async {
      surface(tester);
      await _open(
        tester,
        (c) => showCampaignFormDialog(
          c,
          existing: _campaign(banner: _bannerPath),
        ).ignore(),
      );
      await _tapText(tester, 'گام بعد');
      await _tapText(tester, 'گام بعد');
      await _tapText(tester, 'گام بعد');
      expect(
        _networkUrls(tester),
        contains('${AppConfig.apiBaseUrl}$_bannerPath'),
        reason: 'کمپینِ ویرایشی باید بنرش را در فرم ببیند',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('بی‌بنر: جای تصویر شکسته، راهنمای انتخاب می‌ماند', (
      tester,
    ) async {
      surface(tester);
      await _openAtAppearance(tester, _campaign());
      expect(_networkUrls(tester), isEmpty);
      expect(find.text('انتخاب تصویر از گالری'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('زنده‌ماندن انتخاب بنر در ویزارد', () {
    testWidgets('انتخاب بنر با برگشت به گام اول و بازگشت گم نمی‌شود', (
      tester,
    ) async {
      surface(tester);
      final png = await _pngBytes(tester);
      final picker = _FakeImagePicker(png);
      ImagePickerPlatform.instance = picker;

      await _openAtAppearance(tester, _campaign());
      final pickBox = find.text('انتخاب تصویر از گالری');
      await tester.scrollUntilVisible(
        pickBox,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(pickBox);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(pickBox);
        // رمزگشایی ابعاد تصویر به حلقهٔ رویداد واقعی نیاز دارد، پس انتظار
        // همان‌جا انجام می‌شود نه با delay ثابت.
        for (var i = 0; i < 60 && !_showsMemoryPreview(tester); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 25));
          await tester.pump();
        }
      });
      await tester.pumpAndSettle();
      expect(picker.calls, 1);
      expect(_showsMemoryPreview(tester), isTrue);
      expect(find.text('حذف انتخاب'), findsOneWidget);

      // کاربر برای ویرایش کد به گام اول می‌رود و دوباره برمی‌گردد.
      await _tapText(tester, 'مشخصات');
      expect(find.text('کد کمپین'), findsOneWidget);
      await _tapText(tester, 'گام بعد');
      await _tapText(tester, 'گام بعد');
      await _tapText(tester, 'گام بعد');

      expect(
        _showsMemoryPreview(tester),
        isTrue,
        reason: 'انتخاب بنر باید در والدِ ویزارد نگه داشته شود',
      );

      await _tapText(tester, 'ایجاد کمپین');
      await tester.pumpAndSettle();

      final upload = adapter.bannerUpload;
      expect(upload, isNotNull, reason: 'بی‌صدا رد کردن آپلود یعنی بنر گم شده');
      expect(upload!.method, 'POST');
      final body = upload.extra['raw'] as List<int>;
      expect(utf8.decode(body, allowMalformed: true), contains('banner_image'));
      expect(
        _containsSequence(body, _pngSignature),
        isTrue,
        reason: 'بدنهٔ multipart باید همان PNG انتخابی باشد',
      );
      expect(body.length, greaterThan(png.length));
      expect(tester.takeException(), isNull);
    });
  });
}
