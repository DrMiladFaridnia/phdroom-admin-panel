// test/simple_story_flows_test.dart
//
// پنج جریانِ خواسته‌شده در اسپک، از صفحهٔ نخستِ «ادیتور ساده» تا «انتشار» —
// روی پوستهٔ واقعی (`SimpleStoryEditorView`) و با کنترل‌کنندهٔ مشترک، یعنی
// همان مسیری که کاربر می‌رود: انتخاب رسانه → بوم → نوار شش‌اقدامی → «بعدی» →
// سه بخشِ انتشار → زدنِ دکمه.
//
// قانونِ این تست‌ها «قراردادِ روی سیم» است: چیزی که ثابت می‌شود بدنهٔ درخواستی
// است که سرور می‌بیند (کلیدهای `editor_state`، واژگان مخاطب، مقصدِ لینک)، نه
// متنِ روی صفحه. سرور از `story_fixture.dart` می‌آید که آینهٔ `stories/api` است.
//
// دو نکتهٔ فنی:
// • آپلود و هر نوشتنِ شبکه‌ای داخل `tester.runAsync` انجام می‌شود؛ `XFile` روی
//   IO فایل واقعی می‌نویسد و در منطقهٔ fake-async تمام نمی‌شود.
// • `/access/roles/` پوششِ پروژه ندارد (رجیستریِ خامِ DRF است)، پس `_Router`
//   همان یک مسیر را بی‌غلاف برمی‌گرداند — مثلِ سرویس واقعی.

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_canvas.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_editor_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_media.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_toolbar.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/dialog/dialog_service.dart';
import 'package:smart_admin_app/shared/story/widgets/story_engine/story_engine.dart' show StoryCanvas;

import 'story_fixture.dart';

const Size _phone = Size(390, 844);

/// امضای هشت‌بایتی PNG/MP4 — سرورِ فیک محتوا را نمی‌خواند، اندازه را می‌سنجد.
const List<int> _bytes = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

late StoryFakeApi _server;
final List<StoryEditorController> _editors = <StoryEditorController>[];

/// ناوبرِ ریشه — `ToastService` overlay را از `DialogService().overlayState`
/// می‌گیرد، یعنی از همین key. بی‌ثبت‌کردنِ آن، هیچ اعلانی روی صفحه نمی‌نشیند
/// و تستِ متنِ اعلان (مثل مانعِ انتشارِ سرور) هرگز چیزی نمی‌یابد.
final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();

// ---------------------------------------------------------------------------
//  زیرساخت
// ---------------------------------------------------------------------------

class _FakeImagePicker extends ImagePickerPlatform {
  String? imagePath;
  String? videoPath;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    if (imagePath == null) return null;
    return XFile.fromData(
      Uint8List.fromList(_bytes),
      path: imagePath,
      name: imagePath,
      mimeType: 'image/png',
    );
  }

  @override
  Future<XFile?> getVideo({
    required ImageSource source,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    Duration? maxDuration,
  }) async {
    if (videoPath == null) return null;
    return XFile.fromData(
      Uint8List.fromList(_bytes),
      path: videoPath,
      name: videoPath,
      mimeType: 'video/mp4',
    );
  }
}

/// سرورِ استوری + بدنهٔ خامِ رجیستری‌هایی که پوشش {success,data} ندارند.
class _Router implements HttpClientAdapter {
  _Router(this.api, this.raw);

  final StoryFakeApi api;
  final Map<String, Object?> raw;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    for (final entry in raw.entries) {
      if (options.path.endsWith(entry.key)) {
        return Future.value(
          ResponseBody.fromString(
            jsonEncode(entry.value),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          ),
        );
      }
    }
    return api.handle(options, requestStream);
  }
}

void _mountWrites({int storyId = 12}) {
  _server.mount('GET meta/', Stub(metaPayload()));
  _server.mount('POST admin/stories/', Stub(storyRow(id: storyId, version: 1)));
  _server.mount(
    'PATCH admin/stories/:id/',
    Stub(storyRow(id: storyId, version: 2)),
  );
  _server.mount(
    'POST admin/stories/:id/items/',
    // سرور همان چیزی را که ذخیره کرده برمی‌گرداند؛ ادیتور پاسخ را می‌بلعد،
    // پس بی‌echo بودنِ `media_start_ms`/`duration` پنجره‌های ویدیو را محلاً
    // صفر می‌کند و تستِ تقسیم را گمراه می‌کند.
    Stub(
      itemRow(id: 90, storyId: storyId, storyVersion: 2),
      echoKeys: ['media_start_ms', 'duration', 'item_type'],
    ),
  );
  _server.mount('POST admin/stories/:id/uploads/', Stub(uploadPayload()));
  _server.mount(
    'GET admin/stories/:id/publish-check/',
    Stub(publishCheckPayload(publishable: true, blockers: const [])),
  );
  _server.mount(
    'POST admin/stories/:id/publish/',
    Stub(
      storyRow(
        id: storyId,
        version: 3,
        status: 'PUBLISHED',
        statusLabel: 'منتشرشده',
        effectiveStatus: 'PUBLISHED',
      ),
    ),
  );
  _server.mount(
    'POST admin/stories/:id/schedule/',
    Stub(
      storyRow(
        id: storyId,
        version: 3,
        status: 'SCHEDULED',
        statusLabel: 'زمان‌بندی‌شده',
        effectiveStatus: 'SCHEDULED',
      ),
    ),
  );
  _server.mount('DELETE admin/stories/:id/', Stub(const {}));
}

Future<void> _loadVazirmatn() async {
  final loader = FontLoader('Vazirmatn');
  for (final file in const [
    'IRANYekanX-Thin.ttf',
    'IRANYekanX-Light.ttf',
    'IRANYekanX-Regular.ttf',
    'IRANYekanX-Medium.ttf',
    'IRANYekanX-DemiBold.ttf',
    'IRANYekanX-Bold.ttf',
  ]) {
    loader.addFont(rootBundle.load('fonts/vazirmatn/$file'));
  }
  await loader.load();
}

/// پوستهٔ ادیتور ساده روی اندازهٔ خواسته‌شده؛ RTL در `builder` تا مسیرهای
/// تازه‌افتاده (صفحهٔ انتشار) هم راست‌به‌چپ بمانند.
Future<void> _pumpEditor(
  WidgetTester tester, {
  int? storyId,
  int? templateId,
  Size size = _phone,
  bool withToasts = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  if (withToasts) DialogService().setNavigatorKey(_navKey);
  // قلمرو بالای `MaterialApp` است: «بعدی» صفحهٔ انتشار را روی ناوبرِ ریشه
  // می‌فرستد و آن صفحه باید همان provider را ببیند.
  await tester.pumpWidget(
    ChangeNotifierProvider<CenterProvider>(
      create: (_) => CenterProvider(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: withToasts ? _navKey : null,
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: SimpleStoryEditorView(storyId: storyId, templateId: templateId),
      ),
    ),
  );
  await _flush(tester);
}

/// چند بار پمپ با زمانِ جلو‌رفته + یک مکث واقعی: زنجیرهٔ dio بی‌زمانِ fake
/// جلو نمی‌رود، و `XFile` روی IO فایل واقعی می‌نویسد.
Future<void> _flush(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// کنترل‌کنندهٔ واقعیِ روی صفحه — از خودِ بوم خوانده می‌شود، نه از فیکِ جدا.
StoryEditorController _editor(WidgetTester tester) {
  final canvas = tester.widget<SimpleStoryCanvas>(
    find.byType(SimpleStoryCanvas),
  );
  final editor = canvas.editor;
  _editors.add(editor);
  return editor;
}

/// ضربه + عبور از کاری که شبکه می‌رود (آپلود/ذخیره/انتشار).
Future<void> _tapNetwork(WidgetTester tester, Finder target) async {
  await tester.runAsync(() async {
    await tester.tap(target, warnIfMissed: false);
    await Future<void>.delayed(const Duration(milliseconds: 60));
  });
  await _flush(tester);
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.tap(target, warnIfMissed: false);
  await _flush(tester);
}

Finder _tool(String label) => find
    .descendant(
      of: find.byType(SimpleStoryActionBar),
      matching: find.text(label),
    )
    .first;

/// ابزار پایین را با callback واقعی می‌زند — دکمهٔ رسانه یکی شده و
/// برچسب‌های «تصویر/ویدیو» فقط برای یافتن هستند، نه هدف لمس جدا.
Future<void> _tapTool(
  WidgetTester tester,
  String label, {
  bool network = false,
}) async {
  final bar = tester.widget<SimpleStoryActionBar>(
    find.byType(SimpleStoryActionBar),
  );
  void run() {
    switch (label) {
      case 'تصویر':
        bar.onImage?.call();
      case 'ویدیو':
        bar.onVideo?.call();
      case 'متن':
        bar.onText();
      case 'لینک':
        bar.onLink();
      default:
        throw ArgumentError('ابزار ناشناخته: $label');
    }
  }

  if (network) {
    await tester.runAsync(() async {
      run();
      await Future<void>.delayed(const Duration(milliseconds: 60));
    });
  } else {
    run();
  }
  await _flush(tester);
}

/// ضربه روی ناحیهٔ خالیِ بوم — هم عنصر را از انتخاب خارج می‌کند هم
/// ویرایشِ درجا را می‌بندد. عکسِ لایه حاشیهٔ کمی دارد؛ ضربه نزدیک لبهٔ
/// بالا روی فضای خالی می‌نشیند (نه روی خودِ تصویر/متن).
Future<void> _tapEmptyCanvas(WidgetTester tester) async {
  final canvas = tester.getRect(find.byType(SimpleStoryCanvas));
  await tester.tapAt(
    Offset(canvas.center.dx, canvas.top + canvas.height * 0.985),
  );
  await _flush(tester);
}

/// فیلدِ متنیِ داخلِ یک `EditorTextField` (با `key`ی که پوسته می‌گذارد) —
/// `find.text(برچسب)` فقط برچسب را می‌یابد و برای `enterText` قابل نیست.
Finder _linkField(WidgetTester tester, Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(TextField));

/// «Aa» بی‌دیالوگ: کادر روی بوم می‌نشیند، مکان‌نما داخلش است، نوشتن همان‌جا
/// زنده به سند می‌نویسد و ضربه روی فضای خالی تمامش می‌کند.
Future<void> _writeOnCanvas(WidgetTester tester, String text) async {
  await _tapTool(tester, 'متن');
  expect(
    find.byType(TextField),
    findsOneWidget,
    reason: 'کادرِ نوشتنِ درجا روی بوم باز نشد',
  );
  await tester.enterText(find.byType(TextField), text);
  await _flush(tester);
  // بستن ویرایش با از‌دست‌دادن فوکوس؛ بعد ضربهٔ فضای خالی برای از‌انتخاب‌خارج.
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await _flush(tester);
  FocusManager.instance.primaryFocus?.unfocus();
  await _flush(tester);
  await _tapEmptyCanvas(tester);
  expect(find.byType(TextField), findsNothing);
  // اگر عکسِ لایه‌ای کل قاب را پوشانده باشد، ضربه ممکن است همان را
  // انتخاب کند؛ از‌انتخاب‌خارجِ صریح همان هدفِ تست است.
  final canvas = tester.widget<SimpleStoryCanvas>(find.byType(SimpleStoryCanvas));
  canvas.editor.selectLayer(null);
  await _flush(tester);
}

/// اعلان‌های نگهبان تایمرِ پنهان‌شدن دارند؛ تا وقتشان نرسد تست با
/// «Timer is still pending» می‌شکند (پیام‌های بلند تا ~۹ ثانیه می‌مانند).
Future<void> _drainToasts(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 15));
  await _flush(tester);
}

RequestOptions? _requestWhere(bool Function(RequestOptions) test) {
  for (final call in _server.calls.reversed) {
    if (test(call)) return call;
  }
  return null;
}

/// بدنهٔ `POST admin/stories/:id/items/` — یعنی همان `editor_state` که سرور
/// می‌گیرد.
Map<String, dynamic> _lastItemPayload() {
  final call = _requestWhere(
    (o) => o.method == 'POST' && o.path.endsWith('/items/'),
  );
  expect(call, isNotNull, reason: 'اسلایدی به سرور نرفت');
  return _server.bodyOf(call!);
}

Map<String, dynamic> get _lastDoc {
  final state = _lastItemPayload()['editor_state'];
  expect(state, isA<Map<String, dynamic>>());
  return Map<String, dynamic>.from(state as Map);
}

/// بدنهٔ همهٔ نوشتن‌های سربرگ — نخستین ذخیرهٔ استوریِ تازه `POST admin/stories/`
/// است و بعدی‌ها `PATCH`؛ قرارداد یکی است: کلیدِ سربرگ به سرور برسد.
List<Map<String, dynamic>> _headerWrites() => [
  for (final call in _server.calls.where(
    (o) =>
        o.path.contains('/admin/stories/') &&
        (o.method == 'PATCH' ||
            (o.method == 'POST' && o.path.endsWith('/admin/stories/'))),
  ))
    _server.bodyOf(call),
];

bool _headerSent(String key, Object? value) =>
    _headerWrites().any((body) => body[key] == value);

// ---------------------------------------------------------------------------
//  گارد «اسکیمای دوم نداریم» — از stories/validators.py
// ---------------------------------------------------------------------------

const Set<String> _docKeys = {
  'schema_version',
  'canvas',
  'layers',
  'transition',
  'video_edit',
};
const Set<String> _canvasKeys = {'width', 'height', 'background', 'safe_area'};
const Set<String> _backgroundKeys = {
  'type',
  'color',
  'src',
  'asset_id',
  'opacity',
  'blur',
};
const Set<String> _baseLayerKeys = {
  'id',
  'type',
  'x',
  'y',
  'width',
  'height',
  'rotation',
  'opacity',
  'z_index',
  'visible',
  'locked',
};
const Map<String, Set<String>> _layerExtraKeys = {
  'TEXT': {
    'text',
    'font_family',
    'font_size',
    'font_weight',
    'bold',
    'italic',
    'underline',
    'color',
    'background_color',
    'background_opacity',
    'align',
    'direction',
    'line_height',
    'letter_spacing',
    'auto_size',
    'shadow',
    'stroke_color',
    'stroke_width',
    'border_radius',
    'scale',
    'appear_ms',
    'disappear_ms',
  },
  'IMAGE': {
    'src',
    'asset_id',
    'fit',
    'flip_x',
    'flip_y',
    'brightness',
    'contrast',
    'saturate',
    'border_radius',
    'mask_shape',
    'scale',
  },
  'STICKER': {'src', 'asset_id', 'scale', 'fit', 'border_radius', 'label'},
  'EMOJI': {'char'},
  'SHAPE': {'shape', 'fill', 'stroke_color', 'stroke_width', 'border_radius'},
  'CTA': {
    'label',
    'target_type',
    'target_id',
    'target_value',
    'style',
    'icon',
    'enabled',
  },
  'LINK': {
    'label',
    'url',
    'style',
    'target_type',
    'target_id',
    'target_value',
    'icon',
    'enabled',
  },
  'POLL': {'question', 'options', 'show_results', 'multi', 'poll'},
  'QUIZ': {'question', 'options', 'correct_index', 'show_results', 'quiz'},
  'MENTION': {'entity_type', 'entity_id', 'label'},
  'LOCATION': {'label', 'latitude', 'longitude'},
  'COUNTDOWN': {'label', 'ends_at'},
};

void _expectStandardEditorState(
  Map<String, dynamic> doc,
  StoryEditorController editor,
) {
  expect(
    doc.keys.toSet().difference(_docKeys),
    isEmpty,
    reason: 'ادیتور ساده کلید تازه‌ای بیرون از قرارداد `editor_state` نوشت',
  );
  // نسخه از `meta/` می‌آید، نه از ثابتِ خودِ ادمین.
  expect(doc['schema_version'], editor.meta?.schemaVersion);
  final canvas = Map<String, dynamic>.from(doc['canvas'] as Map);
  expect(
    canvas.keys.toSet().difference(_canvasKeys),
    isEmpty,
    reason: 'ساختار بوم از قرارداد سرور بیرون زد',
  );
  final background = canvas['background'];
  if (background is Map) {
    expect(
      background.keys.toSet().difference(_backgroundKeys),
      isEmpty,
      reason: 'پس‌زمینه کلید ناشناخته دارد',
    );
  }
  for (final layer in (_docLayers(doc))) {
    final type = '${layer['type']}';
    final allowed = {..._baseLayerKeys, ...(_layerExtraKeys[type] ?? const {})};
    expect(
      layer.keys.toSet().difference(allowed),
      isEmpty,
      reason: 'لایهٔ $type کلیدی دارد که سرور در آن نوع نمی‌پذیرد',
    );
    for (final key in const ['x', 'y', 'width', 'height']) {
      final value = layer[key];
      if (value is num) {
        expect(
          value.toDouble(),
          inInclusiveRange(0, 1.5),
          reason: '$key باید نرمال‌شده باشد، نه پیکسلِ بوم',
        );
      }
    }
  }
}

List<Map<String, dynamic>> _docLayers(Map<String, dynamic> doc) => [
  for (final row in (doc['layers'] as List? ?? const []))
    Map<String, dynamic>.from(row as Map),
];

// ---------------------------------------------------------------------------

void main() {
  late _FakeImagePicker picker;

  setUpAll(_loadVazirmatn);

  setUp(() {
    picker = _FakeImagePicker();
    ImagePickerPlatform.instance = picker;
    // سنجش مدتِ ویدیو پلیرِ واقعی می‌خواهد؛ در `flutter_test` هرگز تمام
    // نمی‌شود، پس تست خودش عدد می‌دهد (بی‌این، اسلاید ویدیویی هرگز ساخته
    // نمی‌شد).
    simpleStoryVideoDurationProbe = (_) async => null;
    _server = StoryFakeApi()..install();
    ApiClient().dio.httpClientAdapter = _Router(_server, {
      '/access/roles/': {
        'results': [
          {'id': 7, 'name': 'کارشناس ازدواج', 'code': 'MATCHMAKER'},
          {'id': 9, 'name': 'پشتیبان', 'code': 'SUPPORT'},
        ],
        'count': 2,
        'total_pages': 1,
        'current_page': 1,
      },
    });
    _mountWrites();
  });

  tearDown(() {
    for (final editor in _editors) {
      editor.dispose();
    }
    _editors.clear();
    // سینگلتون‌ها بین تست‌ها زنده می‌مانند: اعلانِ تستِ قبلا نباید به
    // تستِ بعدی برسد، و تایمر/اَنتريِ باز هم «Timer is still pending» می‌دهد.
    DialogService().setNavigatorKey(GlobalKey<NavigatorState>());
    ToastService().dispose();
  });

  group('جریان‌های پنج‌گانهٔ اسپک', () {
    testWidgets('۱ — عکس → متن → همه کاربران → انتشار', (tester) async {
      picker.imagePath = 'poster.png';
      await _pumpEditor(tester);
      expect(find.text('افزودن ماجرا'), findsOneWidget);

      await _tap(tester, find.text('نگارخانه'));
      expect(find.byType(SimpleStoryCanvas), findsOneWidget);
      final editor = _editor(tester);
      expect(editor.slides.single.itemType, 'IMAGE');
      expect(editor.slides.single.imageUrl, 'https://cdn.test/media/full.png');

      await _writeOnCanvas(tester, 'تخفیف نوروزی');
      expect(
        editor.slides.single.layers.any((row) => row['text'] == 'تخفیف نوروزی'),
        isTrue,
      );
      // ضربه روی فضای خالی، عنصر را از انتخاب خارج می‌کند.
      expect(editor.selectedLayerId, isNull);

      await _tapNetwork(tester, find.text('تمام'));

      final published = _server.call('POST admin/stories/:id/publish/');
      expect(published, isNotNull);
      final doc = _lastDoc;
      expect(
        _docLayers(doc).singleWhere((row) => row['type'] == 'TEXT')['text'],
        'تخفیف نوروزی',
      );
      _expectStandardEditorState(doc, editor);
      _editors.clear();
    });

    testWidgets('۲ — استوری متنی → ویرایش متن → متقاضیان → انتشار', (
      tester,
    ) async {
      await _pumpEditor(tester);
      expect(find.text('افزودن ماجرا'), findsOneWidget);

      await _tap(tester, find.text('ماجرای متنی'));
      expect(find.byType(SimpleStoryCanvas), findsOneWidget);
      final editor = _editor(tester);
      expect(editor.slides.single.itemType, 'TEXT');

      await _writeOnCanvas(tester, 'ثبت‌نام باز شد');
      expect(
        editor.slides.single.layers.any(
          (row) => row['text'] == 'ثبت‌نام باز شد',
        ),
        isTrue,
      );

      // مخاطب از دیالوگِ تنظیمات (پیش از ادیتور) می‌آید؛ این‌جا همان وضعیتِ
      // کنترل‌کننده گذاشته می‌شود تا بدنهٔ سربرگ سنجیده شود.
      editor.setAudienceType('CUSTOMERS');
      await _flush(tester);
      await _tapNetwork(tester, find.text('تمام'));

      expect(_server.to('POST admin/stories/:id/publish/'), isNotEmpty);
      expect(
        _headerSent('audience_type', 'CUSTOMERS'),
        isTrue,
        reason: 'مخاطب به هیچ درخواستِ سربرگ نرفت',
      );
      final payload = _lastItemPayload();
      expect(payload['item_type'], 'TEXT');
      expect(
        _docLayers(
          _lastDoc,
        ).singleWhere((row) => row['type'] == 'TEXT')['text'],
        'ثبت‌نام باز شد',
      );
      _expectStandardEditorState(_lastDoc, editor);
      _editors.clear();
    });

    testWidgets('۳ — ویدیو → متن → انتشار (مدت ثابت ۳۰ ثانیه)', (tester) async {
      picker.videoPath = 'clip.mp4';
      await _pumpEditor(tester);
      await _tap(tester, find.text('ویدیو'));

      final editor = _editor(tester);
      final slide = editor.slides.single;
      expect(slide.itemType, 'VIDEO');
      expect(slide.videoUrl, 'https://cdn.test/media/full.png');
      // مدت اسلایدِ ساده همیشه ثابت ۳۰ ثانیه است؛ «بیشتر» و کشوییِ مدت حذف‌اند.
      // (مدتِ ویدیو این‌جا سنجیده *نمی‌شود* — تستِ تقسیم پایین.)
      expect(slide.durationMs, 30000);
      expect(slide.mediaStartMs, 0);
      expect(find.text('بیشتر'), findsNothing);
      expect(find.text('مدت نمایش این اسلاید'), findsNothing);

      await _writeOnCanvas(tester, 'زیرنویس ویدیو');

      await _tapNetwork(tester, find.text('تمام'));
      final payload = _lastItemPayload();
      expect(payload['item_type'], 'VIDEO');
      expect(payload['duration'], 30000);
      expect(payload['media_start_ms'], 0);
      _expectStandardEditorState(_lastDoc, editor);
      _editors.clear();
    });

    testWidgets('۴ — عکس → لینک (فقط عنوان و نشانی) → متقاضیان → انتشار', (
      tester,
    ) async {
      picker.imagePath = 'course.png';

      await _pumpEditor(tester);
      await _tap(tester, find.text('نگارخانه'));
      await _tapTool(tester, 'لینک', network: true);

      final editor = _editor(tester);
      // شیتِ لینک فقط دو چیز می‌گیرد: عنوان و نشانی اینترنتی.
      expect(find.text('عنوان دکمه'), findsOneWidget);
      expect(find.text('نشانی اینترنتی'), findsOneWidget);
      expect(
        find.text('کاربر بعد از لمس این لینک به کجا برود؟'),
        findsNothing,
        reason: 'انتخابگرِ مقصدِ رکوردی حذف شد',
      );
      await tester.enterText(
        _linkField(tester, const ValueKey('link-title')),
        'مشاهدهٔ دوره',
      );
      await tester.enterText(
        _linkField(tester, const ValueKey('link-url')),
        'https://example.com/course',
      );
      await _flush(tester);

      // نوشتن تنها با دکمهٔ «افزودن» روی اسلاید می‌نشیند، نه با هر ضربهٔ کلید.
      expect(editor.slides.single.cta.label, isEmpty);
      expect(
        find.text('افزودن'),
        findsOneWidget,
        reason: 'دکمهٔ افزودنِ لینک ساخته نشد',
      );
      await _tap(tester, find.text('افزودن'));

      // لینک به CTA خودِ اسلاید می‌رود (دکمهٔ پایینِ استوری در نمایش).
      expect(editor.slides.single.cta.label, 'مشاهدهٔ دوره');
      expect(editor.slides.single.cta.targetType, 'EXTERNAL_URL');
      expect(
        editor.slides.single.cta.targetValue,
        'https://example.com/course',
      );
      // هیچ لایهٔ CTA روی بوم ساخته نمی‌شود (عکس لایهٔ IMAGE است).
      expect(
        editor.slides.single.layers.where((row) => row['type'] != 'IMAGE'),
        isEmpty,
      );

      // هر اسلاید یکی بیشتر لینک ندارد: شیتِ دوباره همان یکی را می‌خواند
      // و دکمهٔ «حذف لینک» هم دارد.
      await _tapTool(tester, 'لینک');
      expect(find.text('حذف لینک'), findsOneWidget);
      await tester.enterText(
        _linkField(tester, const ValueKey('link-url')),
        'https://example.com/apply',
      );
      await _flush(tester);
      await _tap(tester, find.text('افزودن'));
      expect(editor.slides.single.cta.label, 'مشاهدهٔ دوره');
      expect(
        editor.slides.single.cta.targetValue,
        'https://example.com/apply',
        reason: 'لینکِ دوم جای اولی را نگرفت (هر اسلاید فقط یک لینک)',
      );

      editor.setAudienceType('CUSTOMERS');
      await _tapNetwork(tester, find.text('تمام'));

      final payload = _lastItemPayload();
      expect(payload['cta_label'], 'مشاهدهٔ دوره');
      expect(payload['cta_target_type'], 'EXTERNAL_URL');
      // لینکِ دوم جای اولی را گرفته بود؛ همان یکی روی اسلاید می‌ماند.
      expect(payload['cta_target_value'], 'https://example.com/apply');
      expect(
        _headerSent('audience_type', 'CUSTOMERS'),
        isTrue,
        reason: 'مخاطب به هیچ درخواستِ سربرگ نرفت',
      );
      _expectStandardEditorState(_lastDoc, editor);
      _editors.clear();
    });

    testWidgets('۵ — عکس → کادر سازمان با نقشِ خاص → انتشار', (tester) async {
      picker.imagePath = 'poll.png';
      await _pumpEditor(tester);
      await _tap(tester, find.text('نگارخانه'));

      final editor = _editor(tester);

      // «نقش‌های خاص» باریک‌کردنِ مخاطبِ کادر سازمان است (`role_target_ids`).
      // انتخابگرِ نقش و زمان‌بندی به دیالوگِ تنظیمات *پیش از* ادیتور رفته‌اند
      // (تست‌های `simple_story_settings_test.dart`)؛ این‌جا همان قراردادِ
      // سربرگ سنجیده می‌شود، روی همان کنترل‌کننده‌ای که آن دیالوگ می‌سازد.
      editor.setAudienceType('STAFF');
      editor.setRoleTargetIds(const [7]);
      final starts = DateTime.now().add(const Duration(days: 1));
      editor.setWindow(
        starts: starts,
        ends: starts.add(const Duration(hours: 72)),
      );
      await _flush(tester);
      await _tapNetwork(tester, find.text('تمام'));

      expect(
        _headerWrites().any(
          (body) =>
              body['role_target_ids'] is List &&
              (body['role_target_ids'] as List).contains(7),
        ),
        isTrue,
        reason: 'نقشِ انتخابی هرگز به سربرگ استوری نرفت',
      );
      final timed = _headerWrites().firstWhere(
        (body) => body['starts_at'] != null,
      );
      expect(
        DateTime.parse(
          '${timed['ends_at']}',
        ).difference(DateTime.parse('${timed['starts_at']}')),
        const Duration(hours: 72),
        reason: 'انتها از شروع شمرده نشد',
      );
      _editors.clear();
    });
  });

  // ---------------------------------------------------------------------------
  //  کاربر: «نیازی نیست توی مرحله ایجاد ویدیو رو تقسیم کنی، توی نمایش این کار
  //  رو بکن» — پس یک فایلِ ۲:۲۳ یک اسلاید می‌ماند و برشِ ۳۰ ثانیه‌ای کارِ
  //  بیننده است (`storyPlaySegments`).
  // ---------------------------------------------------------------------------

  group('ویدیوی بلند: یک فایل = یک اسلاید', () {
    List<Map<String, dynamic>> itemBodies() => [
      for (final call in _server.calls.where(
        (o) => o.method == 'POST' && o.path.endsWith('/items/'),
      ))
        _server.bodyOf(call),
    ];

    testWidgets('۲:۲۳ → یک اسلاید با مدتِ واقعی، بی‌اسلایدِ اضافه', (
      tester,
    ) async {
      simpleStoryVideoDurationProbe = (_) async => 143000;
      picker.videoPath = 'clip.mp4';
      await _pumpEditor(tester);
      await _tap(tester, find.text('ویدیو'));

      final editor = _editor(tester);
      expect(editor.slides.length, 1, reason: 'ادیتور ویدیو را برید');
      expect(editor.slides.single.itemType, 'VIDEO');
      expect(editor.slides.single.durationMs, 143000);
      expect(editor.slides.single.mediaStartMs, 0);
      expect(editor.slides.single.videoAssetId, 'as-1');
      expect(editor.selectedIndex, 0);
      expect(_server.to('POST admin/stories/:id/uploads/').length, 1);

      // پایینِ ادیتور هم اسلایدها را نشان نمی‌دهد (تصویرکِ چند اسلایده).
      expect(find.byType(StoryCanvas), findsOneWidget);

      await _tapNetwork(tester, find.text('تمام'));
      final body = itemBodies().last;
      expect(body['duration'], 143000);
      expect(body['media_start_ms'], 0);
      expect(body['source_video'], 'as-1');
      _editors.clear();
    });

    testWidgets('ویدیوی دوم همان اسلاید را عوض می‌کند، اسلاید تازه نمی‌سازد', (
      tester,
    ) async {
      simpleStoryVideoDurationProbe = (_) async => 61000;
      picker.videoPath = 'first.mp4';
      await _pumpEditor(tester);
      await _tap(tester, find.text('ویدیو'));

      final editor = _editor(tester);
      expect(editor.slides.single.durationMs, 61000);

      simpleStoryVideoDurationProbe = (_) async => 35000;
      picker.videoPath = 'second.mp4';
      await _tapTool(tester, 'ویدیو');

      expect(editor.slides.length, 1, reason: 'اسلاید دوم ساخته شد');
      expect(editor.slides.single.durationMs, 35000);
      expect(editor.slides.single.mediaStartMs, 0);
      expect(_server.to('POST admin/stories/:id/uploads/').length, 2);
      _editors.clear();
    });

    testWidgets('ویدیوی بلندتر از سقفِ هر فایل آپلود نمی‌شود', (tester) async {
      simpleStoryVideoDurationProbe = (_) async => 301000;
      picker.videoPath = 'too-long.mp4';
      await _pumpEditor(tester, withToasts: true);
      await _tap(tester, find.text('ویدیو'));

      final editor = _editor(tester);
      expect(
        _server.to('POST admin/stories/:id/uploads/'),
        isEmpty,
        reason: 'فایلِ از سقفِ مدت گذشته باید آپلود نشود',
      );
      expect(editor.slides.single.videoUrl, isNull);
      expect(
        find.textContaining('سقفِ هر فایل'),
        findsOneWidget,
        reason: 'دلیلِ رد شدن به کاربر گفته نشد',
      );
      await _drainToasts(tester);
      _editors.clear();
    });

    testWidgets('بودجهٔ حجمِ استوری پیش از آپلود رد می‌شود', (tester) async {
      picker.imagePath = 'big.png';
      _server.mount('GET admin/stories/:id/', Stub(storyRow(id: 12)));
      _server.mount(
        'GET admin/stories/:id/items/',
        Stub([itemRow(id: 90, itemType: 'IMAGE', editorState: slideDoc())]),
      );
      await _pumpEditor(tester, storyId: 12, withToasts: true);
      final editor = _editor(tester);
      // سرور در جزئیات گفته بود ۳۰ مگِ استوری پر است (بودجهٔ همان فایلِ جدید).
      editor.mediaBytesLimit = 31457280;
      editor.mediaBytesUsed = 31457280;

      await _tapTool(tester, 'تصویر');
      expect(
        _server.to('POST admin/stories/:id/uploads/'),
        isEmpty,
        reason: 'فایل با وجود پر بودن بودجهٔ استوری آپلود شد',
      );
      expect(editor.slides.length, 1);
      expect(
        find.textContaining('سقف حجم فایل‌های این استوری'),
        findsOneWidget,
        reason: 'سقفِ حجمِ استوری (۳۰ مگ) به کاربر گفته نشد',
      );
      await _drainToasts(tester);
      _editors.clear();
    });
  });

  group('قاعده‌های ساده‌سازی', () {
    testWidgets('عکسِ دوم همان بوم را عوض می‌کند؛ اسلاید تازه نمی‌سازد', (
      tester,
    ) async {
      picker.imagePath = 'first.png';
      await _pumpEditor(tester);
      await _tap(tester, find.text('نگارخانه'));
      final editor = _editor(tester);
      // عکس لایهٔ IMAGE قابل‌جابه‌جایی است؛ کاور هم روی اسلاید می‌ماند.
      expect(
        editor.slides.single.layers.where((row) => row['type'] == 'IMAGE'),
        isNotEmpty,
      );
      expect(editor.slides.single.imageUrl, isNotNull);

      picker.imagePath = 'second.png';
      await _tapTool(tester, 'تصویر');
      expect(editor.slides.length, 1, reason: 'اسلاید دوم ساخته شد');
      expect(editor.slides.single.imageUrl, 'https://cdn.test/media/full.png');
      expect(editor.selectedIndex, 0);
      expect(
        editor.slides.single.layers.where((row) => row['type'] == 'IMAGE'),
        isNotEmpty,
      );
      expect(_server.to('POST admin/stories/:id/uploads/').length, 2);
      _editors.clear();
    });

    testWidgets('افزودن رسانه هیچ دیالوگِ نوع یا تنظیماتی باز نمی‌کند', (
      tester,
    ) async {
      picker.imagePath = 'direct.png';
      await _pumpEditor(tester);
      await _tap(tester, find.text('نگارخانه'));
      final editor = _editor(tester);

      // یک ضربه: از گالری برداشته و با پیش‌فرض نشست — بی‌پرسشِ میانی.
      await _tapTool(tester, 'تصویر');
      expect(find.byType(Slider), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('مدت نمایش این اسلاید'), findsNothing);
      expect(editor.slides.length, 1);
      expect(editor.slides.single.imageUrl, isNotNull);
      _editors.clear();
    });

    testWidgets('استوری متنی دکمهٔ تصویر/ویدیو ندارد', (tester) async {
      await _pumpEditor(tester);
      await _tap(tester, find.text('ماجرای متنی'));
      expect(find.byType(SimpleStoryActionBar), findsOneWidget);
      expect(_tool('متن'), findsOneWidget);
      expect(_tool('لینک'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SimpleStoryActionBar),
          matching: find.text('تصویر'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(SimpleStoryActionBar),
          matching: find.text('ویدیو'),
        ),
        findsNothing,
      );
      _editors.clear();
    });

    testWidgets('روی پس‌زمینهٔ رنگی هم متن همان‌جا نوشته می‌شود', (
      tester,
    ) async {
      await _pumpEditor(tester);
      await _tap(tester, find.text('ماجرای متنی'));
      final editor = _editor(tester);

      await _writeOnCanvas(tester, 'امشب ساعت ۲۱');
      expect(editor.slides.single.layers.single['text'], 'امشب ساعت ۲۱');
      _editors.clear();
    });

    testWidgets('روی استوریِ قالبی جز متن چیزی اضافه نمی‌شود', (tester) async {
      picker.imagePath = 'blocked.png';
      _server.mount(
        'GET admin/stories/:id/',
        Stub(storyRow(id: 12, sourceTemplateId: 5)),
      );
      _server.mount(
        'GET admin/stories/:id/items/',
        Stub([
          itemRow(
            id: 90,
            editorState: slideDoc(
              layers: [
                {
                  'id': 'tx1',
                  'type': 'TEXT',
                  'x': 0.1,
                  'y': 0.2,
                  'width': 0.8,
                  'height': 0.1,
                  'z_index': 1,
                  'text': 'متن قالب',
                },
              ],
            ),
          ),
        ]),
      );

      await _pumpEditor(tester, storyId: 12);
      final editor = _editor(tester);
      expect(editor.slides.single.layers.length, 1);

      await _tapTool(tester, 'ویدیو');
      expect(find.text('برچسب‌های تعاملی'), findsNothing);
      await _tapTool(tester, 'لینک');
      expect(find.text('عنوان دکمه'), findsNothing);
      await _tapTool(tester, 'تصویر');
      expect(
        _server.to('POST admin/stories/:id/uploads/'),
        isEmpty,
        reason: 'روی قالب رسانه اضافه شد',
      );
      expect(editor.slides.length, 1);
      expect(editor.slides.single.layers.length, 1);
      await _drainToasts(tester);

      // متن تنها چیزِ مجاز است و همان‌جا روی بوم نوشته می‌شود.
      await _writeOnCanvas(tester, 'تکمیلی');
      expect(editor.slides.single.layers.length, 2);
      _editors.clear();
    });

    testWidgets('تصویرِ لایه‌ای روی بومِ ساده انتخاب و جابه‌جا می‌شود', (
      tester,
    ) async {
      _server.mount('GET admin/stories/:id/', Stub(storyRow(id: 12)));
      _server.mount(
        'GET admin/stories/:id/items/',
        Stub([
          itemRow(
            id: 90,
            itemType: 'IMAGE',
            editorState: slideDoc(
              layers: [
                {
                  'id': 'im1',
                  'type': 'IMAGE',
                  'x': 0.1,
                  'y': 0.06,
                  'width': 0.8,
                  'height': 0.24,
                  'z_index': 1,
                  'src': 'https://cdn.test/media/full.png',
                },
                {
                  'id': 'tx1',
                  'type': 'TEXT',
                  'x': 0.1,
                  'y': 0.6,
                  'width': 0.8,
                  'height': 0.1,
                  'z_index': 2,
                  'text': 'روی رسانه',
                },
              ],
            ),
          ),
        ]),
      );

      await _pumpEditor(tester, storyId: 12);
      final editor = _editor(tester);
      await _tap(
        tester,
        find.descendant(
          of: find.byType(SimpleStoryCanvas),
          matching: find.text('روی رسانه'),
        ),
      );
      expect(editor.selectedLayerId, 'tx1');

      // تصویر لایه‌ای هم انتخاب‌پذیر است (دیگر دست‌نخوردنی نیست).
      final canvas = tester.getRect(find.byType(SimpleStoryCanvas));
      await tester.tapAt(
        Offset(canvas.center.dx, canvas.top + canvas.height * 0.18),
      );
      await _flush(tester);
      expect(editor.selectedLayerId, 'im1');
      _editors.clear();
    });
  });

  group('راستی‌آزماییِ ادمی', () {
    testWidgets('«دوربین» فقط روی موبایل نشان داده می‌شود', (tester) async {
      await _pumpEditor(tester);
      // میزبانِ تست ویندوز است؛ پس tile دوربین نباید ساخته شود.
      expect(find.text('دوربین'), findsNothing);
      expect(find.text('نگارخانه'), findsOneWidget);
      _editors.clear();
    });

    testWidgets(
      'مانعِ سرور برای انتشار، همان مانع را نشان می‌دهد نه متنِ اینجا',
      (tester) async {
        picker.imagePath = 'one.png';
        _server.mount(
          'POST admin/stories/:id/publish/',
          Stub.error(
            'استوری قابل انتشار نیست',
            status: 400,
            code: 'STORY_NOT_PUBLISHABLE',
            details: {
              'blockers': ['اسلاید بدون رسانهٔ معتبر'],
            },
          ),
        );
        await _pumpEditor(tester, withToasts: true);
        await _tap(tester, find.text('نگارخانه'));
        // «تمام» همان‌جا ذخیره و انتشار می‌رود؛ شکست را با اعلان می‌گوید.
        await _tapNetwork(tester, find.text('تمام'));

        final editor = _editor(tester);
        expect(
          editor.publishBlockers,
          contains('اسلاید بدون رسانهٔ معتبر'),
          reason: 'مانعِ سرور به کنترل‌کننده نرسید',
        );
        expect(
          find.textContaining('اسلاید بدون رسانهٔ معتبر'),
          findsOneWidget,
          reason: 'اعلانِ روی صفحه مانعِ جعلیِ این‌جا ساخت نه مانعِ سرور',
        );
        expect(
          find.byType(SimpleStoryCanvas),
          findsOneWidget,
          reason: 'ادیتور پیش از رفعِ مانع بسته شد',
        );
        await _drainToasts(tester);
        _editors.clear();
      },
    );

    testWidgets('خروج از ادیتور با «ذخیره نشده» نگهبان دارد', (tester) async {
      await _pumpEditor(tester);
      await _tap(tester, find.text('ماجرای متنی'));
      expect(find.byType(SimpleStoryCanvas), findsOneWidget);
      await _tap(tester, find.byIcon(Icons.close_rounded).first);
      expect(find.text('استوری ذخیره نشده است'), findsOneWidget);
      await _tap(tester, find.text('ادامه ویرایش'));
      expect(find.text('استوری ذخیره نشده است'), findsNothing);
      expect(find.byType(SimpleStoryCanvas), findsOneWidget);
      _editors.clear();
    });
  });
}
