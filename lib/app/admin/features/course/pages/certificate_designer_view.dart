// lib/app/pages/customer/certificate_designer_view.dart
//
// «ویرایشگر حرفه‌ای طراحی قالب گواهینامه» — دسکتاپ RTL فارسی (Viewport 1536×1024)
//   - Top Toolbar (76px) | Left Toolbar (120px) | Workspace | Right Panel (318px)
//   - پنل راست سه‌تب: Properties / Layers / Dynamic Fields (اسکرول مستقل)
//   - Zoom 25..300% + Fit/FitWidth/100% + Grid + Snap + Pan (اسکرول Canvas جدا)
//   - عناصر: text / dynamic_text / image(base64→Backend) / qr_code
//   - Multi-select (Ctrl+Click) + Align/Distribute + Context Menu (Right-Click)
//   - Save دستی: متادیتا + فیلدها + Layout با idها + Version Conflict + Draft Recovery
//   - بدون Auto Save سرور — ذخیره فقط با دکمه «ذخیره تغییرات»
//   - Preview: عناصر فعلی + داده نمونه/Enrollment واقعی + خروجی PDF از Renderer بک‌اند

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:collection/collection.dart';
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/course/models/certificate_models.dart';
import 'package:smart_admin_app/shared/course/services/certificate_service.dart';
import 'package:smart_admin_app/shared/certificate_template/pages/certificate_details_view.dart';
import 'package:smart_admin_app/shared/certificate_template/pages/certificate_text_add_view.dart';
import 'package:smart_admin_app/shared/certificate_template/pages/dynamic_field_select_view.dart';

// ============================================================
// 🎨 رنگ‌ها — پالت تم پنل (روشن/تیره) + رنگ‌های ثابت Designer
// ============================================================

/// پالت فعال پنل؛ در build صفحه (و دیالوگ‌ها) از context.palette مقداردهی می‌شود
AppColorPalette? _certPalette;
Color get _cOnSurface => _certPalette?.onSurface ?? const Color(0xFF17213A);
Color get _cOnSurfaceVariant =>
    _certPalette?.onSurfaceVariant ?? const Color(0xFF6E7C91);
Color get _cCard => _certPalette?.cardBackground ?? Colors.white;
Color get _cOutline => _certPalette?.outlineVariant ?? const Color(0xFFDEE5ED);
Color get _cOutlineLow =>
    _certPalette?.outlineVariant ?? const Color(0xFFEFF2F6);
Color get _cDivider => _certPalette?.divider ?? const Color(0xFFE2E8EF);
Color get _cSurfaceLow =>
    _certPalette?.surfaceContainerLow ?? const Color(0xFFF3F6FA);

// ✅ آکسنت‌های اصلی — همه از پالت تم پنل (روشن/تیره)
Color get _kPrimary => _certPalette?.primary500 ?? const Color(0xFF129A79);
Color get _kPrimaryDark => _certPalette?.primary600 ?? const Color(0xFF078365);
Color get _kPrimaryLight =>
    _certPalette?.primaryContainer ?? const Color(0xFFE2F7F0);

/// رنگ انتخاب — آبی پررنگ و با کنتراست بالا روی کاغذ روشن
/// (کادر دور عناصر، هندل‌ها، هندل Rotate، Guides و Marquee)
Color get _kSelection => const Color(0xFF0D47A1);
Color get _kDanger => _certPalette?.error ?? const Color(0xFFF52B35);
Color get _kDangerLight =>
    _certPalette?.errorContainer ?? const Color(0xFFFFF0F1);
Color get _kSaveBtn => _certPalette?.primary600 ?? const Color(0xFF0E9875);

// ✅ آکسنت‌های کنترل‌ها و آیکون‌ها — از پالت تم
Color get _kIconGreenBg =>
    _certPalette?.primaryContainer ?? const Color(0xFFDDF7F0);
Color get _kIconGreenFg => _certPalette?.primary700 ?? const Color(0xFF177C68);
Color get _kActiveFg => _certPalette?.primary700 ?? const Color(0xFF0F8C6E);
Color get _kActiveBorder => _certPalette?.primary200 ?? const Color(0xFFBEE8DC);
Color get _kInfoBg => _certPalette?.primary50 ?? const Color(0xFFF6FAF8);
Color get _kInfoBorder => _certPalette?.primary200 ?? const Color(0xFFDCEFE7);
Color get _kSuccessBg =>
    _certPalette?.successContainer ?? const Color(0xFFE5F8F2);
Color get _kWarnBg => _certPalette?.warningContainer ?? const Color(0xFFFFF4DE);
Color get _kWarnFg => _certPalette?.warning ?? const Color(0xFFA9720A);
Color get _kBlueBg => _certPalette?.blueContainer ?? const Color(0xFFEAF1FB);
Color get _kBlueFg => _certPalette?.blue ?? const Color(0xFF2E5E9E);
Color get _kPurpleBg =>
    _certPalette?.purpleContainer ?? const Color(0xFFF1EDFB);
Color get _kPurpleFg => _certPalette?.purple ?? const Color(0xFF6B4FC8);

// رنگ‌های خود گواهینامه
const Color _kCertGreen = Color(0xFF064D44);
const Color _kCertGold = Color(0xFFB78B33);
const Color _kCertGoldLight = Color(0xFFC9A24B);
const Color _kCertPaper = Color(0xFFFDFBF5);

const String _kFont = 'Vazirmatn';

/// Font Project (Vazirmatn) به‌عنوان fallback برای فونت‌های انتخابی که
/// در Asset ثبت نشده‌اند — نمایش صحیح فارسی روی Canvas تضمین می‌شود.
const List<String> _kFontFallback = ['Vazirmatn'];

/// مرجع Canvas طراحی (px) — نسبت A4؛ سر و ته با Orientation عوض می‌شود.
/// Backend مختصات را Normalized (0..1) ذخیره می‌کند؛ این ابعاد فقط
/// فضای نمایش/ویرایش محلی‌اند و در Save به نرمال تقسیم می‌شوند.
const double _kCanvasW = 1032;
const double _kCanvasH = 730;

/// ابعاد استاندارد Backend (pt) — A4
const int _kA4PortraitW = 595, _kA4PortraitH = 842;
const int _kA4LandscapeW = 842, _kA4LandscapeH = 595;

const String _kStorageKey = 'cert_template_v1';

// ============================================================
// 🎛 فیلدهای پویا + داده نمونه
// ============================================================

class CertFieldDef {
  final String label;
  final String key;
  final String sample;
  final String source;
  final String defaultValue;
  const CertFieldDef(
    this.label,
    this.key,
    this.sample, {
    this.source = '',
    this.defaultValue = '',
  });

  bool get isCustom => source == 'custom';
}

/// برچسب فارسی Sourceهای ویزه‌لیست بک‌اند برای پنل Fields
const Map<String, String> kFieldSourceLabels = {
  '': 'خودکار (کلید)',
  'user_name': 'نام دریافت‌کننده',
  'username': 'نام کاربری',
  'course_title': 'عنوان دوره',
  'instructor_name': 'نام مدرس',
  'course_duration': 'مدت دوره',
  'certificate_number': 'شماره گواهینامه',
  'verification_code': 'کد اعتبارسنجی',
  'issue_date': 'تاریخ صدور',
  'completion_date': 'تاریخ تکمیل',
  'center_name': 'شناسه مرکز',
  'custom': 'مقدار ثابت (سفارشی)',
};

/// فیلدهای پیش‌فرض — دقیقاً کلیدهای Whitelist بک‌اند
/// (course/services/certificate.py → FIELD_SOURCE_WHITELIST و
/// course/api/serializers/certificate.py → ALLOWED_FIELD_SOURCES).
/// فقط این کلیدها هنگام صدور با داده واقعی Resolve می‌شوند؛
/// بک‌اند ساختار field_key دلخواه را جایگزین نمی‌کند.
const List<CertFieldDef> kCertFields = [
  CertFieldDef('نام دریافت‌کننده', 'user_name', 'علی محمدی'),
  CertFieldDef('نام کاربری', 'username', 'ali.mohammadi'),
  CertFieldDef('عنوان دوره', 'course_title', 'دوره نمونه'),
  CertFieldDef('شماره گواهینامه', 'certificate_number', 'CERT-000001'),
  CertFieldDef('کد اعتبارسنجی', 'verification_code', 'CERT-VERIFY-000001'),
  CertFieldDef('تاریخ صدور', 'issue_date', '2026/09/14'),
  CertFieldDef('تاریخ تکمیل دوره', 'completion_date', '2026/09/10'),
];

/// داده نمونه Preview بر اساس field_key واقعی بک‌اند
String sampleForFieldKey(String key) =>
    kCertFields.firstWhereOrNull((f) => f.key == key)?.sample ?? key;

CertFieldDef? certFieldDefFor(String key) =>
    kCertFields.firstWhereOrNull((f) => f.key == key);

bool isBackendWhitelistedKey(String key) =>
    kCertFields.any((f) => f.key == key);

const List<String> kFontOptions = [
  'IRANYekan',
  'Dana',
  'Vazirmatn',
  'IRANSansX',
  'Shabnam',
  'Sahel',
  'Nastaliq',
  'نستعلیق',
];

String resolveTokens(String content, {List<CertFieldDef>? fields}) {
  final list = fields ?? kCertFields;
  return content.replaceAllMapped(RegExp(r'\{\{\s*([^}]+?)\s*\}\}'), (m) {
    final key = m.group(1)!;
    final def = list.firstWhereOrNull((f) => f.label == key || f.key == key);
    if (def != null) return def.sample;
    // کلید سفارشی (فقط Preview) — بک‌اند مقدار واقعی را جایگزین می‌کند
    return sampleForFieldKey(key);
  });
}

/// تشخیص جهت متن بر اساس اولین کاراکتر قوی (اعداد و علامت‌ها جهت‌ساز نیستند)
TextDirection detectTextDirection(String text) {
  for (final r in text.runes) {
    final isPersianArabic =
        (r >= 0x0600 && r <= 0x06FF) ||
        (r >= 0x0750 && r <= 0x077F) ||
        (r >= 0x08A0 && r <= 0x08FF) ||
        (r >= 0xFB50 && r <= 0xFDFF) ||
        (r >= 0xFE70 && r <= 0xFEFF);
    final isLatinLetter = (r >= 0x41 && r <= 0x5A) || (r >= 0x61 && r <= 0x7A);
    if (isPersianArabic) return TextDirection.rtl;
    if (isLatinLetter) return TextDirection.ltr;
  }
  return TextDirection.rtl;
}

// ============================================================
// 🎛 مدل عنصر
// ============================================================

/// تبدیل ارقام لاتین به فارسی برای نمایش روی Canvas/Preview — دقیقاً مثل
/// رندر PDF سمت بک‌اند؛ داده ذخیره‌شده هرگز تغییر نمی‌کند.
String toPersianDigits(String s) {
  const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  final sb = StringBuffer();
  for (final cu in s.runes) {
    if (cu >= 0x30 && cu <= 0x39) {
      sb.write(fa[cu - 0x30]);
    } else {
      sb.writeCharCode(cu);
    }
  }
  return sb.toString();
}

/// clamp با بالاترین حد محافظت‌شده — از assert معکوس (min>max) وقتی Element
/// عریض‌تر/بلندتر از Canvas است (مثلاً بعد از تغییر Orientation) جلوگیری می‌کند
double _cl(double v, double lo, double hi) =>
    hi < lo ? lo : v.clamp(lo, hi).toDouble();

/// انواع Element — منطبق با CertificateTemplateElement.ElementType بک‌اند
enum CertKind { text, dynamicText, image, qrCode }

class CertElement {
  String id;

  /// شناسه Element در بک‌اند (CertificateTemplateElement.id) — null یعنی
  /// عنصر تازه/لوکال است و در SaveLayout بدون id ارسال می‌شود (create).
  int? apiId;
  String type; // 'text' | 'dynamic_text' | 'image' | 'qr_code'
  String name; // نام قابل‌فهم و قابل‌ویرایش (ذخیره در بک‌اند)
  double x, y, width, height, rotation;
  int zIndex;
  bool visible, locked;
  String content;
  String? dynamicField; // key فیلد پویا
  String fontFamily;
  double fontSize;
  bool bold, italic, underline, strike;
  String textAlign; // right | center | left
  String vAlign; // top | middle | bottom
  Color color;
  double lineHeight, letterSpacing;

  // ── خصوصیات Image/QR ──
  double opacity; // 0..1 (ذخیره در style.opacity)
  String? imageUrl; // URL بک‌اند برای Image موجود
  String? imageData; // base64 تصویر تازه (قبل از آپلود)
  String? imageToken; // ارجاع به Registry — در History JSON ذخیره می‌شود
  XFile? imageFile; // فایل محلی برای پیش‌نمایش زنده
  bool aspectLock; // قفل نسبت (صرفاً UX — ذخیره نمی‌شود)
  double aspectRatio; // w/h طبیعی تصویر برای Lock Aspect

  CertElement({
    required this.id,
    this.apiId,
    this.type = 'text',
    required this.name,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.rotation = 0,
    this.zIndex = 0,
    this.visible = true,
    this.locked = false,
    required this.content,
    this.dynamicField,
    this.fontFamily = 'IRANYekan',
    this.fontSize = 24,
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.strike = false,
    this.textAlign = 'center',
    this.vAlign = 'middle',
    this.color = const Color(0xFF1F2937),
    this.lineHeight = 1.6,
    this.letterSpacing = 0,
    this.opacity = 1.0,
    this.imageUrl,
    this.imageData,
    this.imageToken,
    this.imageFile,
    this.aspectLock = false,
    this.aspectRatio = 0,
  });

  CertKind get kind {
    switch (type) {
      case 'image':
        return CertKind.image;
      case 'qr_code':
        return CertKind.qrCode;
      case 'dynamic_text':
        return CertKind.dynamicText;
      default:
        return dynamicField != null && dynamicField!.isNotEmpty
            ? CertKind.dynamicText
            : CertKind.text;
    }
  }

  bool get isImage => kind == CertKind.image;
  bool get isQr => kind == CertKind.qrCode;
  bool get isDynamic => kind == CertKind.dynamicText;

  String get kindLabel {
    switch (kind) {
      case CertKind.image:
        return 'تصویر';
      case CertKind.qrCode:
        return 'کد QR';
      case CertKind.dynamicText:
        return 'اطلاعات خودکار';
      case CertKind.text:
        return 'متن';
    }
  }

  CertElement clone({String? newId, double? dx, double? dy, int? newZ}) {
    return CertElement(
      id: newId ?? id,
      apiId: newId != null ? null : apiId,
      type: type,
      name: name,
      x: x + (dx ?? 0),
      y: y + (dy ?? 0),
      width: width,
      height: height,
      rotation: rotation,
      zIndex: newZ ?? zIndex,
      visible: visible,
      locked: locked,
      content: content,
      dynamicField: dynamicField,
      fontFamily: fontFamily,
      fontSize: fontSize,
      bold: bold,
      italic: italic,
      underline: underline,
      strike: strike,
      textAlign: textAlign,
      vAlign: vAlign,
      color: color,
      lineHeight: lineHeight,
      letterSpacing: letterSpacing,
      opacity: opacity,
      imageUrl: imageUrl,
      imageData: imageData,
      imageFile: imageFile,
      aspectLock: aspectLock,
      aspectRatio: aspectRatio,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    if (apiId != null) 'apiId': apiId,
    'type': type,
    'name': name,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'rotation': rotation,
    'zIndex': zIndex,
    'visible': visible,
    'locked': locked,
    'content': content,
    'dynamicField': dynamicField,
    'fontFamily': fontFamily,
    'fontSize': fontSize,
    'bold': bold,
    'italic': italic,
    'underline': underline,
    'strike': strike,
    'textAlign': textAlign,
    'vAlign': vAlign,
    'color': _colorToHex(color),
    'lineHeight': lineHeight,
    'letterSpacing': letterSpacing,
    'opacity': opacity,
    if (imageUrl != null) 'imageUrl': imageUrl,
    if (imageData != null) 'imageData': imageData,
    'aspectLock': aspectLock,
    'aspectRatio': aspectRatio,
  };

  static CertElement fromJson(Map<String, dynamic> j) {
    // محافظت در برابر NaN/Infinity در History — یک مقدار خراب کل Layout را
    // با 400 به بک‌اند برمی‌گرداند
    double f(String key, double dflt) {
      final v = (j[key] as num?)?.toDouble();
      return (v != null && v.isFinite) ? v : dflt;
    }

    return CertElement(
      id: j['id'] as String,
      apiId: (j['apiId'] as num?)?.toInt(),
      type: (j['type'] ?? 'text') as String,
      name: (j['name'] ?? '') as String,
      x: f('x', 0),
      y: f('y', 0),
      width: f('width', 100),
      height: f('height', 40),
      rotation: f('rotation', 0),
      zIndex: (j['zIndex'] as num?)?.toInt() ?? 0,
      visible: (j['visible'] ?? true) as bool,
      locked: (j['locked'] ?? false) as bool,
      content: (j['content'] ?? '') as String,
      dynamicField: j['dynamicField'] as String?,
      fontFamily: (j['fontFamily'] ?? 'IRANYekan') as String,
      fontSize: f('fontSize', 24),
      bold: (j['bold'] ?? false) as bool,
      italic: (j['italic'] ?? false) as bool,
      underline: (j['underline'] ?? false) as bool,
      strike: (j['strike'] ?? false) as bool,
      textAlign: (j['textAlign'] ?? 'center') as String,
      vAlign: (j['vAlign'] ?? 'middle') as String,
      color: _hexToColor((j['color'] ?? '#1F2937') as String),
      lineHeight: f('lineHeight', 1.6),
      letterSpacing: f('letterSpacing', 0),
      opacity: f('opacity', 1.0),
      imageUrl: j['imageUrl'] as String?,
      imageData: j['imageData'] as String?,
      aspectLock: (j['aspectLock'] ?? false) as bool,
      aspectRatio: f('aspectRatio', 0),
    );
  }
}

int _idCounter = 0;
String _newId() =>
    'el_${DateTime.now().millisecondsSinceEpoch}_${_idCounter++}';

Color _hexToColor(String hex) {
  var h = hex.trim().replaceAll('#', '');
  if (h.length == 6) h = 'FF$h';
  final v = int.tryParse(h, radix: 16);
  return Color(v ?? 0xFF1F2937);
}

String _colorToHex(Color c) {
  final v = c.toARGB32() & 0xFFFFFF;
  return '#${v.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

// ============================================================
// 🎛 عناصر اولیه قالب (مطابق Screenshot مرجع)
// ============================================================

List<CertElement> buildDefaultElements() {
  final e2 = CertElement(
    id: 'el_intro',
    name: 'متن معرفی',
    x: 420,
    y: 250,
    width: 380,
    height: 40,
    zIndex: 5,
    content: 'بدین وسیله گواهی می‌شود که',
    fontFamily: 'IRANYekan',
    fontSize: 24,
    textAlign: 'center',
    vAlign: 'middle',
    color: const Color(0xFF1F2937),
  );
  return [
    CertElement(
      id: 'el_title',
      name: 'عنوان اصلی',
      x: 306,
      y: 150,
      width: 420,
      height: 56,
      zIndex: 1,
      content: 'گواهینامه پایان دوره',
      fontSize: 40,
      bold: true,
      color: const Color(0xFFA9801F),
      lineHeight: 1.3,
    ),
    e2,
    CertElement(
      id: 'el_recipient',
      name: 'نام دریافت‌کننده',
      x: 306,
      y: 316,
      width: 420,
      height: 46,
      zIndex: 6,
      content: '{{user_name}}',
      dynamicField: 'user_name',
      fontSize: 27,
      bold: true,
      color: const Color(0xFF8A6A1F),
      lineHeight: 1.4,
    ),
    CertElement(
      id: 'el_passed',
      name: 'متن با موفقیت',
      x: 366,
      y: 374,
      width: 300,
      height: 30,
      zIndex: 6,
      content: 'با موفقیت دوره آموزشی',
      fontSize: 17,
      color: const Color(0xFF3A4356),
    ),
    CertElement(
      id: 'el_course',
      name: 'عنوان دوره',
      x: 276,
      y: 416,
      width: 480,
      height: 44,
      zIndex: 7,
      content: '{{course_title}}',
      dynamicField: 'course_title',
      fontSize: 23,
      bold: true,
      color: const Color(0xFF17213A),
    ),
    CertElement(
      id: 'el_desc',
      name: 'متن توضیح دوره',
      x: 196,
      y: 474,
      width: 640,
      height: 44,
      zIndex: 5,
      content:
          'را طی نموده و توانسته است الزامات آموزشی این دوره را با موفقیت به پایان برساند.',
      fontSize: 13.5,
      color: const Color(0xFF55607A),
      lineHeight: 1.9,
    ),
    CertElement(
      id: 'el_issue',
      name: 'تاریخ صدور',
      x: 632,
      y: 634,
      width: 310,
      height: 26,
      zIndex: 6,
      content: 'تاریخ صدور: {{issue_date}}',
      fontSize: 13,
      textAlign: 'right',
      color: const Color(0xFF33405A),
      lineHeight: 1.5,
    ),
    CertElement(
      id: 'el_certno',
      name: 'شماره گواهینامه',
      x: 592,
      y: 664,
      width: 350,
      height: 26,
      zIndex: 6,
      content: 'شماره گواهینامه: {{certificate_number}}',
      fontSize: 13,
      textAlign: 'right',
      color: const Color(0xFF33405A),
      lineHeight: 1.5,
    ),
    CertElement(
      id: 'el_verify',
      name: 'کد اعتبارسنجی',
      x: 617,
      y: 694,
      width: 325,
      height: 26,
      zIndex: 6,
      content: 'کد اعتبارسنجی: {{verification_code}}',
      fontSize: 13,
      textAlign: 'right',
      color: const Color(0xFF33405A),
      lineHeight: 1.5,
    ),
  ];
}

// ============================================================
// 🎛 Controller (State + History + Save)
// ============================================================

enum CertSaveStatus { saved, unsaved, saving, error }

class CertDesignerController extends ChangeNotifier {
  CertDesignerController({this.templateId});

  /// شناسه قالب در بک‌اند — null یعنی حالت لوکال (بدون API)
  final int? templateId;
  final CertificateService _api = CertificateService();

  List<CertElement> elements = buildDefaultElements();
  final Set<String> selectedIds = {'el_intro'};

  double zoom = 1.0;
  bool handMode = false;
  bool dirty = false;
  CertSaveStatus saveStatus = CertSaveStatus.saved;
  String lastSavedLabel = 'آخرین ذخیره: چند ثانیه پیش';
  String templateName = 'قالب گواهینامه دوره‌های تخصصی';

  // ── متادیتای قالب — هم‌راستا با CertificateTemplate بک‌اند ──────
  String orientation = 'landscape'; // portrait | landscape
  int apiWidth = _kA4LandscapeW, apiHeight = _kA4LandscapeH;
  String templateStatus = 'draft'; // draft | active | archived
  bool templateIsDefault = false;
  String description = '';
  int templateVersion = 1; // Revision بک‌اند — Conflict Handling

  /// ترازبندی/راهنما (صرفاً UX — ذخیره نمی‌شوند)
  bool showGrid = false;
  bool snapEnabled = true;
  static const double gridSize = 10; // px روی Canvas مرجع

  /// تب فعال پنل راست: 0 Properties | 1 Layers | 2 Fields
  int panelTab = 0;
  void requestPanelTab(int i) {
    if (panelTab == i) return;
    panelTab = i;
    notifyListeners();
  }

  /// وضعیت Conflict (نسخه سرور عوض شده)
  bool conflictDetected = false;

  /// تصویر Background واقعی قالب (URL بک‌اند) — null = نقاشی برداری
  String? backgroundUrl;

  /// تغییرات پس‌زمینه در انتظار ذخیره
  XFile? pendingBackground;
  bool removeBackgroundRequested = false;
  bool backgroundBusy = false;

  /// تغییر متادیتا (عنوان/جهت/پس‌زمینه) نسبت به آخرین همگام‌سازی API
  bool metaDirty = false;

  /// آخرین مقادیر همگام‌شده با بک‌اند — برای محاسبه دیف متادیتا
  String _syncedTitle = 'قالب گواهینامه دوره‌های تخصصی';
  String _syncedDescription = '';
  String _syncedOrientation = 'landscape';

  /// فیلدهای پویا — از API قالب (fallback: لیست پیش‌فرض Whitelist)
  List<CertFieldDef> fields = kCertFields;

  /// آیا فیلدها از بک‌اند بارگذاری شده‌اند
  bool fieldsLoaded = false;

  String? clipboardJson;

  List<double> vGuides = [];
  List<double> hGuides = [];

  void Function(String message, {bool error})? onToast;
  VoidCallback? onConflict;

  final List<String> _undoStack = [];
  final List<String> _redoStack = [];
  Timer? _histTimer;
  bool _saving = false;
  bool _saveQueued = false;

  /// مرحلهٔ راهنمای UX (۰ قالب … ۵ ذخیره) — صرفاً برای هدایت کاربر مبتدی
  int guideStep = 0;
  void setGuideStep(int step) {
    final s = step.clamp(0, 5);
    if (guideStep == s) return;
    guideStep = s;
    notifyListeners();
  }

  // ── getters ─────────────────────────────────────────────────
  /// ابعاد Canvas محلی بر اساس Orientation قالب (نسبت A4 حفظ می‌شود)
  Size get canvasSize => orientation == 'portrait'
      ? const Size(_kCanvasH, _kCanvasW)
      : const Size(_kCanvasW, _kCanvasH);
  double get cw => canvasSize.width;
  double get ch => canvasSize.height;

  bool get connected => templateId != null;
  bool get isTemplateActive => templateStatus == 'active';
  String get templateStatusLabel {
    if (!connected) return 'محلی';
    switch (templateStatus) {
      case 'active':
        return 'فعال';
      case 'archived':
        return 'بایگانی';
      default:
        return 'پیش‌نویس';
    }
  }

  CertElement? get selected {
    if (selectedIds.length != 1) return null;
    final id = selectedIds.first;
    for (final e in elements) {
      if (e.id == id) return e;
    }
    return null;
  }

  List<CertElement> get selectedElements =>
      elements.where((e) => selectedIds.contains(e.id)).toList();

  List<CertElement> get sortedElements {
    final list = [...elements];
    list.sort((a, b) {
      final c = a.zIndex.compareTo(b.zIndex);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
    return list;
  }

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  bool get hasSelection => selectedIds.isNotEmpty;

  // ── serialize ───────────────────────────────────────────────
  /// Snapshot کامل History — عناصر + متادیتا (§25: Undo روی همه عملیات)
  String _encode() {
    return jsonEncode({
      'els': elements.map((e) => e.toJson()).toList(),
      'meta': {
        'name': templateName,
        'description': description,
        'orientation': orientation,
        'bgUrl': backgroundUrl,
        'pendingBgName': pendingBackground?.name,
        'bgRemove': removeBackgroundRequested,
      },
    });
  }

  void _applySnapshot(String snap) {
    Object? decoded;
    try {
      decoded = jsonDecode(snap);
    } catch (_) {
      return;
    }
    if (decoded is Map) {
      final meta = decoded['meta'];
      if (meta is Map) {
        templateName = (meta['name'] ?? templateName).toString();
        description = (meta['description'] ?? description).toString();
        final orient = (meta['orientation'] ?? orientation).toString();
        if (orient != orientation) {
          orientation = orient == 'portrait' ? 'portrait' : 'landscape';
          apiWidth = orientation == 'portrait' ? _kA4PortraitW : _kA4LandscapeW;
          apiHeight = orientation == 'portrait'
              ? _kA4PortraitH
              : _kA4LandscapeH;
        }
        backgroundUrl = meta['bgUrl']?.toString();
        removeBackgroundRequested = meta['bgRemove'] == true;
        // pendingBackground فایل واقعی است؛ اگر در Snapshot نامش هست ولی
        // خود فایل در حافظه نیست، تغییر را از دست نده — reference فعلی را نگه
        // می‌داریم تا Registry/متغیر موجود پاک نشود.
      }
      final list = (decoded['els'] as List? ?? const [])
          .map((j) => CertElement.fromJson(j as Map<String, dynamic>))
          .toList();
      // عناصر Image که base64 در Snapshot دارند، بازیابی می‌شوند؛
      // imageFile محلی (سنگین) در JSON نیست — از عنصر قبلی همنام می‌گیریم
      final oldById = {for (final e in elements) e.id: e};
      for (final e in list) {
        final old = oldById[e.id];
        if (old != null) {
          if (e.imageData == null && old.imageData != null) {
            e.imageData = old.imageData;
          }
          e.imageFile ??= old.imageFile;
        }
      }
      elements = list;
    } else if (decoded is List) {
      // Snapshot قدیمی (فقط لیست عناصر)
      elements = decoded
          .map((j) => CertElement.fromJson(j as Map<String, dynamic>))
          .toList();
    }
    selectedIds.removeWhere((id) => !elements.any((e) => e.id == id));
    metaDirty = true;
  }

  void pushHistory({bool burst = false}) {
    if (burst && _histTimer != null) return;
    _histTimer?.cancel();
    if (burst) {
      _histTimer = Timer(const Duration(milliseconds: 800), () {
        _histTimer = null;
      });
    }
    _undoStack.add(_encode());
    if (_undoStack.length > 60) _undoStack.removeAt(0);
    _redoStack.clear();
  }

  void undo() {
    if (_undoStack.isEmpty) return;
    _histTimer?.cancel();
    _histTimer = null;
    _redoStack.add(_encode());
    _applySnapshot(_undoStack.removeLast());
    _markDirtySilently();
    notifyListeners();
  }

  void redo() {
    if (_redoStack.isEmpty) return;
    _histTimer?.cancel();
    _histTimer = null;
    _undoStack.add(_encode());
    _applySnapshot(_redoStack.removeLast());
    _markDirtySilently();
    notifyListeners();
  }

  // ── dirty / manual save only (بدون Auto Save سرور) ──────────
  String get _draftKey => 'cert_designer_draft_${templateId ?? 'local'}';

  void _markDirtySilently() {
    dirty = true;
    if (saveStatus != CertSaveStatus.saving) {
      saveStatus = CertSaveStatus.unsaved;
    }
    // فقط Draft محلی ضد crash/refresh — هیچ درخواست سروری اینجا زده نمی‌شود
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 1200), _persistDraft);
  }

  Timer? _draftTimer;
  String?
  pendingDraft; // Snapshot ذخیره‌نشدهٔ یافت‌شده — View دیالوگ Recover می‌دهد

  Future<void> _persistDraft() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(
        _draftKey,
        jsonEncode({'at': DateTime.now().toIso8601String(), 'snap': _encode()}),
      );
    } catch (_) {}
  }

  Future<void> _loadDraftOnce() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_draftKey);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw);
      if (map is Map && map['snap'] is String) {
        pendingDraft = map['snap'] as String;
        notifyListeners();
      }
    } catch (_) {}
  }

  void discardDraft() async {
    pendingDraft = null;
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.remove(_draftKey);
    } catch (_) {}
    notifyListeners();
  }

  void recoverDraft() {
    final snap = pendingDraft;
    if (snap == null) return;
    pushHistory();
    _applySnapshot(snap);
    pendingDraft = null;
    try {
      SharedPreferences.getInstance().then((sp) => sp.remove(_draftKey));
    } catch (_) {}
    markDirty();
    onToast?.call('تغییرات ذخیره‌نشدهٔ قبلی بازیابی شد.');
  }

  void markDirty() {
    _markDirtySilently();
    notifyListeners();
  }

  // ── بارگذاری از بک‌اند ────────────────────────────────────────
  /// جزئیات قالب (متادیتا + fields + elements با مختصات Normalized) را
  /// از API می‌خواند. در قالب بدون فیلد، فیلدهای پیش‌فرض Whitelist
  /// سید می‌شوند تا Designer بدون Hardcode کار کند.
  Future<bool> loadFromApi() async {
    if (templateId == null) return false;
    final result = await _api.getTemplateDetail(templateId!);
    if (result['success'] != true) {
      onToast?.call(
        result['error']?.toString() ?? 'خطا در دریافت قالب',
        error: true,
      );
      return false;
    }
    final data = result['data'] as Map<String, dynamic>;
    final template = data['template'] as CertificateTemplateModel;
    _applyTemplateMeta(template);

    var apiFields = (data['fields'] as List).cast<CertificateFieldModel>();
    if (apiFields.isEmpty) {
      // قالب تازه — فیلدهای پیش‌فرض standard را بساز (POST fields/)
      await _api.seedDefaultFields(templateId!);
      final fr = await _api.getTemplateFields(templateId!);
      if (fr['success'] == true) {
        apiFields = (fr['data'] as List).cast<CertificateFieldModel>();
      }
    }
    _applyApiFields(apiFields);

    final apiElements = (data['elements'] as List)
        .cast<CertificateElementModel>();
    if (apiElements.isEmpty) {
      // چیدمان نمونه سازگار با فیلدهای Whitelist — تا لحظه اولین ذخیره
      elements = buildDefaultElements()
          .where(
            (e) =>
                e.dynamicField == null ||
                fields.any((f) => f.key == e.dynamicField),
          )
          .toList();
      if (orientation == 'portrait') {
        // عناصر نمونه برای فضای Landscape طراحی شده‌اند؛ نسبت‌ها حفظ شود
        final sx = canvasSize.width / _kCanvasW;
        for (final e in elements) {
          e.x *= sx;
          e.width *= sx;
        }
      }
    } else {
      elements = [
        for (var i = 0; i < apiElements.length; i++)
          _fromApiElement(apiElements[i], i),
      ];
    }
    selectedIds
      ..clear()
      ..addAll(elements.take(1).map((e) => e.id));
    dirty = false;
    metaDirty = false;
    pendingBackground = null;
    removeBackgroundRequested = false;
    saveStatus = CertSaveStatus.saved;
    conflictDetected = false;
    notifyListeners();
    // Draft ذخیره‌نشده از نشست قبلی؟
    await _loadDraftOnce();
    return true;
  }

  void _applyTemplateMeta(CertificateTemplateModel t) {
    templateName = t.title;
    description = t.description;
    orientation = t.orientation == 'portrait' ? 'portrait' : 'landscape';
    _syncedTitle = t.title;
    _syncedDescription = t.description;
    _syncedOrientation = orientation;
    apiWidth = t.width;
    apiHeight = t.height;
    templateStatus = t.status;
    templateIsDefault = t.isDefault;
    templateVersion = t.version;
    backgroundUrl = t.background;
  }

  /// ایجاد فیلدهای پیش‌فرض Whitelist روی قالب (POST fields/ — endpoint موجود)
  Future<void> seedDefaultFieldsNow() async {
    if (templateId == null) return;
    await _api.seedDefaultFields(templateId!);
    final fr = await _api.getTemplateFields(templateId!);
    if (fr['success'] != true) {
      onToast?.call(
        fr['error']?.toString() ?? 'خطا در دریافت فیلدها',
        error: true,
      );
      return;
    }
    _applyApiFields((fr['data'] as List).cast<CertificateFieldModel>());
    onToast?.call('فیلدهای پیش‌فرض به قالب اضافه شد.');
  }

  /// افزودن فیلد پویا از خروجیِ «دیالوگ انتخاب فیلد پویا» (کلید انتخابی).
  /// student_nameِ دیالوگ معادل user_nameِ بک‌اند است؛ اگر فیلد روی قالب
  /// تعریف نشده باشد با API واقعی ساخته می‌شود (Fake نیست) و بعد روی بوم
  /// یک dynamic_text افزوده می‌شود.
  static const Map<String, String> _dialogKeyLabels = {
    'user_name': 'نام دریافت‌کننده',
    'student_name': 'نام دریافت‌کننده',
    'username': 'نام کاربری',
    'course_title': 'عنوان دوره',
    'instructor_name': 'نام مدرس',
    'course_duration': 'مدت دوره',
    'certificate_number': 'شماره گواهینامه',
    'verification_code': 'کد اعتبارسنجی',
    'issue_date': 'تاریخ صدور',
    'completion_date': 'تاریخ تکمیل دوره',
  };

  Future<void> addDynamicFieldFromDialogKey(String dialogKey) async {
    final backendKey = dialogKey == 'student_name' ? 'user_name' : dialogKey;
    final label = _dialogKeyLabels[backendKey] ?? backendKey;
    final exists = fields.any((f) => f.key == backendKey);
    if (!exists && templateId != null) {
      final known = isBackendWhitelistedKey(backendKey);
      final ok = await createCustomField(
        label: label,
        key: backendKey,
        source: known ? backendKey : 'custom',
        defaultValue: known ? '' : label,
        dataType:
            (backendKey == 'issue_date' || backendKey == 'completion_date')
            ? 'date'
            : 'text',
      );
      if (!ok) return;
    }
    final def = fields.firstWhere(
      (f) => f.key == backendKey,
      orElse: () =>
          certFieldDefFor(backendKey) ??
          CertFieldDef(label, backendKey, sampleForFieldKey(backendKey)),
    );
    addDynamicElement(def);
    onToast?.call('فیلد «$label» به بوم اضافه شد.');
  }

  /// ایجاد فیلد سفارشی روی قالب (POST fields/ — source معتبر + default_value)
  Future<bool> createCustomField({
    required String label,
    required String key,
    required String source,
    String defaultValue = '',
    String dataType = 'text',
  }) async {
    if (templateId == null) return false;
    final r = await _api.createTemplateField(
      templateId: templateId!,
      fieldKey: key,
      label: label,
      source: source,
      dataType: dataType,
      defaultValue: defaultValue,
    );
    if (r['success'] != true) {
      onToast?.call(r['error']?.toString() ?? 'خطا در ایجاد فیلد', error: true);
      return false;
    }
    final fr = await _api.getTemplateFields(templateId!);
    if (fr['success'] == true) {
      _applyApiFields((fr['data'] as List).cast<CertificateFieldModel>());
    }
    onToast?.call('فیلد «$label» ایجاد شد.');
    return true;
  }

  void _applyApiFields(List<CertificateFieldModel> apiFields) {
    if (apiFields.isEmpty) return;
    fields = [
      for (final f in apiFields)
        CertFieldDef(
          f.label.isEmpty ? f.fieldKey : f.label,
          f.fieldKey,
          f.placeholder?.isNotEmpty == true &&
                  !isBackendWhitelistedKey(f.fieldKey)
              ? f.placeholder!
              : (f.defaultValue.isNotEmpty
                    ? f.defaultValue
                    : sampleForFieldKey(f.fieldKey)),
          source: f.source,
          defaultValue: f.defaultValue,
        ),
    ];
    fieldsLoaded = true;
    notifyListeners();
  }

  /// Element بک‌اند → مدل Canvas (Normalized × ابعاد Canvas فعلی)
  CertElement _fromApiElement(CertificateElementModel e, int idx) {
    final size = canvasSize;
    final fieldDef = e.isDynamic
        ? fields.firstWhereOrNull((f) => f.key == e.fieldKey)
        : null;
    final autoName = e.isDynamic
        ? (fieldDef?.label ?? e.fieldKey ?? 'فیلد پویا')
        : e.isImage
        ? (e.name.isNotEmpty ? e.name : 'تصویر')
        : e.isQr
        ? (e.name.isNotEmpty ? e.name : 'کد QR')
        : (e.name.isNotEmpty
              ? e.name
              : (e.text ?? 'متن')
                    .replaceAll(RegExp(r'\s+'), ' ')
                    .trim()
                    .split('')
                    .take(12)
                    .join());
    return CertElement(
      id: 'el_api_${e.id ?? idx}',
      apiId: e.id,
      type: e.elementType,
      name: autoName,
      x: e.x * size.width,
      y: e.y * size.height,
      width: e.width * size.width,
      height: e.height * size.height,
      rotation: e.rotation,
      zIndex: e.zIndex,
      visible: e.visible,
      locked: e.locked,
      content: e.isDynamic ? '{{${e.fieldKey}}}' : (e.text ?? ''),
      dynamicField: e.isDynamic ? e.fieldKey : null,
      imageUrl: e.image,
      fontFamily: (e.style['font_family'] ?? 'IRANYekan').toString(),
      fontSize: (e.style['font_size'] as num?)?.toDouble() ?? 24,
      bold:
          e.style['font_weight'].toString() == 'bold' ||
          (int.tryParse(e.style['font_weight']?.toString() ?? '') ?? 0) >= 600,
      italic: e.style['font_style'].toString() == 'italic',
      underline: e.style['text_decoration'].toString() == 'underline',
      strike: e.style['text_decoration'].toString() == 'line-through',
      textAlign: _normAlign((e.style['text_align'] ?? 'center').toString()),
      vAlign: _normVAlign((e.style['vertical_align'] ?? 'center').toString()),
      color: _hexToColor((e.style['color'] ?? '#1F2937').toString()),
      lineHeight: (e.style['line_height'] as num?)?.toDouble() ?? 1.6,
      letterSpacing: (e.style['letter_spacing'] as num?)?.toDouble() ?? 0,
      opacity: (e.style['opacity'] as num?)?.toDouble() ?? 1.0,
    );
  }

  static String _normAlign(String v) =>
      (v == 'left' || v == 'right') ? v : 'center';
  static String _normVAlign(String v) =>
      (v == 'top' || v == 'bottom') ? v : 'middle';

  /// مدل Canvas → Style بک‌اند (کلیدها مطابق whitelist سریالایزر)
  Map<String, dynamic> _styleOf(CertElement e) {
    final base = <String, dynamic>{'opacity': e.opacity.clamp(0.0, 1.0)};
    if (!e.isImage && !e.isQr) {
      base.addAll({
        'font_family': e.fontFamily,
        'font_size': e.fontSize.clamp(4.0, 500.0),
        'font_weight': e.bold ? 'bold' : 'normal',
        'font_style': e.italic ? 'italic' : 'normal',
        'color': _colorToHex(e.color),
        'text_align': e.textAlign,
        'vertical_align': e.vAlign == 'middle' ? 'center' : e.vAlign,
        'line_height': e.lineHeight.clamp(0.5, 4.0),
        'letter_spacing': e.letterSpacing,
        'text_decoration': e.underline
            ? 'underline'
            : (e.strike ? 'line-through' : 'none'),
        'direction': 'rtl',
      });
    }
    return base;
  }

  /// مدل Canvas → payload Element بک‌اند (مختصات Normalized 0..1)
  CertificateElementModel _toApiModel(CertElement e) {
    final size = canvasSize;
    final elementType = switch (e.kind) {
      CertKind.image => 'image',
      CertKind.qrCode => 'qr_code',
      CertKind.dynamicText => 'dynamic_text',
      CertKind.text => 'text',
    };
    // بک‌اند DecimalField(max_digits=6, decimal_places=4) است — اعشار فلوتینگ
    // کامل (مثلاً 200/1032=0.1937984496124...) با «بیشتر از 6 رقم» رد می‌شود؛
    // باید دقیقاً به ۴ رقم اعشار گرد شود (ذخیره هم همان مقدار را می‌کند).
    double n4(double v, double dflt) => double.parse(
      (v.isFinite ? v : dflt).clamp(0.0, 1.0).toStringAsFixed(4),
    );
    return CertificateElementModel(
      id: e.apiId,
      elementType: elementType,
      name: e.name,
      fieldKey: e.kind == CertKind.dynamicText ? e.dynamicField : null,
      text: e.kind == CertKind.text ? e.content : null,
      image: e.imageUrl,
      imageData: e.imageData,
      x: n4(e.x / size.width, 0),
      y: n4(e.y / size.height, 0),
      width: n4(e.width / size.width, 40 / size.width),
      height: n4(e.height / size.height, 20 / size.height),
      rotation: double.parse(
        (e.rotation.isFinite ? e.rotation : 0.0)
            .clamp(-360.0, 360.0)
            .toStringAsFixed(2),
      ),
      zIndex: e.zIndex,
      visible: e.visible,
      locked: e.locked,
      style: _styleOf(e),
    );
  }

  // ── اعتبارسنجی محلی قبل از Save (مطابق قواعد سریالایزر بک‌اند) ──
  String? _validateForSave() {
    final size = canvasSize;
    for (final e in elements) {
      switch (e.kind) {
        case CertKind.dynamicText:
          final key = e.dynamicField;
          if (key == null || key.isEmpty || !fields.any((f) => f.key == key)) {
            return 'فیلد پویای «${key ?? '—'}» در قالب تعریف نشده است.';
          }
          break;
        case CertKind.text:
          if (e.content.trim().isEmpty) {
            return 'متن عنصر «${e.name}» خالی است؛ بک‌اند متن خالی را نمی‌پذیرد.';
          }
          break;
        case CertKind.image:
          if ((e.imageUrl ?? '').isEmpty &&
              (e.imageData ?? '').isEmpty &&
              e.imageFile == null) {
            return 'عنصر تصویری «${e.name}» هنوز فایلی ندارد.';
          }
          break;
        case CertKind.qrCode:
          break;
      }
      if (e.x < 0 || e.y < 0 || e.x > size.width || e.y > size.height) {
        return 'مبدأ عنصر «${e.name}» خارج از صفحه است؛ '
            'آن را با درگ یا X/Y داخل صفحه قرار دهید.';
      }
      if (e.width < 4 || e.height < 4) {
        return 'اندازه عنصر «${e.name}» خیلی کوچک است (حداقل ۴ پیکسل).';
      }
    }
    return null;
  }

  /// نمای تستی از اعتبارسنجی Save
  @visibleForTesting
  String? debugValidateForSave() => _validateForSave();

  /// نمای تستی: وضعیت rotation بعد از Apply Snapshot (باید NaN نشود)
  @visibleForTesting
  double debugRotateStateAfterApply() {
    if (_undoStack.isEmpty) return 0;
    _applySnapshot(_undoStack.last);
    return elements.first.rotation;
  }

  /// نمای تستی از تبدیل مدل Canvas → payload بک‌اند
  @visibleForTesting
  CertificateElementModel debugToApiModel(CertElement e) => _toApiModel(e);

  /// فیلدهای Whitelist مورد استفاده در Elementها را روی بک‌اند تضمین می‌کند
  Future<String?> _ensureFieldsOnApi() async {
    if (templateId == null) return null;
    final missing = <String>{};
    for (final e in elements) {
      final k = e.dynamicField;
      if (e.kind == CertKind.dynamicText &&
          k != null &&
          k.isNotEmpty &&
          !fields.any((f) => f.key == k)) {
        missing.add(k);
      }
    }
    for (final key in missing) {
      if (!isBackendWhitelistedKey(key)) {
        return 'فیلد «$key» در لیست مجاز بک‌اند نیست و قابل ذخیره نیست.';
      }
      final def = certFieldDefFor(key)!;
      final res = await _api.createTemplateField(
        templateId: templateId!,
        fieldKey: def.key,
        label: def.label,
        source: def.key,
        dataType: (key == 'issue_date' || key == 'completion_date')
            ? 'date'
            : 'text',
      );
      if (res['success'] != true) {
        final errs = res['errors'];
        // تکراری بودن field_key بحرانی نیست (فیلد از قبل روی بک‌اند هست)
        final dup = errs.toString().contains('قبلاً');
        if (!dup) {
          return res['error']?.toString() ?? 'خطا در ایجاد فیلد «$key»';
        }
      }
    }
    if (missing.isNotEmpty) {
      // همگام‌سازی نهایی لیست فیلدها با بک‌اند
      final fr = await _api.getTemplateFields(templateId!);
      if (fr['success'] == true) {
        _applyApiFields((fr['data'] as List).cast<CertificateFieldModel>());
      } else {
        return fr['error']?.toString() ?? 'خطا در دریافت فیلدهای قالب';
      }
    }
    return null;
  }

  // ── save ────────────────────────────────────────────────────
  Map<String, dynamic> templateJson() => {
    'id': templateId != null ? 'tpl_$templateId' : 'tpl_certificate_1',
    'name': templateName,
    'description': description,
    'orientation': orientation,
    'width': canvasSize.width,
    'height': canvasSize.height,
    'background': backgroundUrl ?? _colorToHex(_kCertPaper),
    'elements': elements.map((e) => e.toJson()..remove('imageData')).toList(),
    'updatedAt': DateTime.now().toIso8601String(),
  };

  /// ذخیره کامل فقط با اقدام کاربر: متادیتا (PATCH) + فیلدها + Layout (PUT)
  Future<void> save() async {
    if (_saving) {
      _saveQueued = true;
      return;
    }
    if (conflictDetected) {
      onConflict?.call();
      return;
    }
    _saving = true;
    saveStatus = CertSaveStatus.saving;
    notifyListeners();
    try {
      if (templateId != null) {
        final invalid = _validateForSave();
        if (invalid != null) {
          _failSave(invalid);
          return;
        }
        // 1) تضمین تعریف فیلدهای پویا روی بک‌اند
        final fieldErr = await _ensureFieldsOnApi();
        if (fieldErr != null) {
          _failSave(fieldErr);
          return;
        }
        // 2) متادیتای قالب — فقط فیلدهای تغییریافته PATCH می‌شوند
        final titleChanged = templateName != _syncedTitle;
        final dimsChanged = orientation != _syncedOrientation;
        final descChanged = description != _syncedDescription;
        final bgChanged =
            pendingBackground != null || removeBackgroundRequested;
        if (titleChanged || dimsChanged || bgChanged || descChanged) {
          final r = await _api.updateTemplate(
            id: templateId!,
            title: titleChanged ? templateName : null,
            description: descChanged ? description : null,
            orientation: dimsChanged ? orientation : null,
            width: dimsChanged
                ? (orientation == 'portrait' ? _kA4PortraitW : _kA4LandscapeW)
                : null,
            height: dimsChanged
                ? (orientation == 'portrait' ? _kA4PortraitH : _kA4LandscapeH)
                : null,
            background: pendingBackground,
            removeBackground:
                removeBackgroundRequested && pendingBackground == null,
          );
          if (r['success'] != true) {
            _failSave(describeApiError(r));
            return;
          }
          final updated = r['data'];
          if (updated is CertificateTemplateModel) {
            // فقط فیلدهای همگام‌شونده (background واقعی سروِر)
            backgroundUrl = updated.background;
            apiWidth = updated.width;
            apiHeight = updated.height;
            templateStatus = updated.status;
            templateIsDefault = updated.isDefault;
            templateVersion = updated.version;
            _syncedTitle = updated.title;
            _syncedDescription = updated.description;
            _syncedOrientation = updated.orientation;
          } else {
            _syncedTitle = templateName;
            _syncedDescription = description;
            _syncedOrientation = orientation;
          }
          pendingBackground = null;
          removeBackgroundRequested = false;
          metaDirty = false;
        }
        // 3) Layout — Bulk PUT با id‌های موجود (create/update/delete اتمیک)
        final models = elements.map(_toApiModel).toList();
        final result = await _api.saveLayout(
          templateId!,
          models,
          version: templateVersion,
        );
        if (result['success'] != true) {
          final conflict =
              result['statusCode'] == 409 ||
              result['errors'].toString().contains(
                'TEMPLATE_VERSION_CONFLICT',
              ) ||
              result['error'].toString().contains('نسخه');
          if (conflict) {
            conflictDetected = true;
            saveStatus = CertSaveStatus.error;
            dirty = true;
            _saving = false;
            notifyListeners();
            onConflict?.call();
            return; // Dialog Conflict در View نمایش داده می‌شود
          }
          _failSave(describeApiError(result));
          return;
        }
        _reconcileApiIds(result['data'], models);
      }
      // کش لوکال همیشه نگه داشته می‌شود + پاک‌سازی Draft ذخیره‌نشده
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_kStorageKey, jsonEncode(templateJson()));
      await sp.remove(_draftKey);
      dirty = false;
      conflictDetected = false;
      saveStatus = CertSaveStatus.saved;
      lastSavedLabel = 'آخرین ذخیره: همین حالا';
      guideStep = 5;
      onToast?.call('تغییرات با موفقیت ذخیره شد');
    } catch (_) {
      saveStatus = CertSaveStatus.error;
      dirty = true;
      onToast?.call(
        'خطا در ذخیره. تغییرات شما حفظ شده — دوباره تلاش کنید.',
        error: true,
      );
    }
    _saving = false;
    notifyListeners();
    if (_saveQueued) {
      _saveQueued = false;
      save();
    }
  }

  void _failSave(String message) {
    saveStatus = CertSaveStatus.error;
    dirty = true;
    _saving = false;
    onToast?.call(message, error: true);
    notifyListeners();
  }

  /// تبدیل پاسخ خطای DRF (فیلدها/Elementها) به پیام خوانا برای Toast
  static String describeApiError(Map<String, dynamic> res) {
    final base = res['error']?.toString() ?? 'خطای نامشخص';
    try {
      final errs = res['errors'];
      if (errs is List && errs.isNotEmpty) {
        final first = errs.first;
        if (first is Map) {
          final inner = first['errors'];
          if (inner is Map && inner.isNotEmpty) {
            final k = inner.keys.first;
            final v = inner[k];
            final text = v is List ? v.join(' ') : v.toString();
            if (text.isNotEmpty && text != base) return '$base — $text';
          } else if (inner is String) {
            return '$base — $inner';
          }
        }
      } else if (errs is Map && errs.isNotEmpty) {
        final k = errs.keys.first;
        final v = errs[k];
        final text = v is List ? v.join(' ') : v.toString();
        if (text.isNotEmpty && text != base) return '$base — $text';
      }
    } catch (_) {}
    return base;
  }

  /// تطبیق id/تصویر/نسخه با پاسخ Layout (ترتیب پایدار آیتم‌های create/update)
  void _reconcileApiIds(dynamic data, List<CertificateElementModel> sent) {
    if (data is! Map) return;
    final created = (data['created'] as List?) ?? const [];
    final updated = (data['updated'] as List?) ?? const [];
    final newVersion = (data['version'] as num?)?.toInt();
    if (newVersion != null) templateVersion = newVersion;
    int ci = 0, ui = 0;
    final byLocal = <int, Map>{}; // index sent → api element data
    for (var i = 0; i < sent.length; i++) {
      final m = sent[i];
      if (m.id == null) {
        if (ci < created.length) byLocal[i] = created[ci++] as Map;
      } else {
        if (ui < updated.length) byLocal[i] = updated[ui++] as Map;
      }
    }
    for (var i = 0; i < elements.length && i < sent.length; i++) {
      final res = byLocal[i];
      if (res == null) continue;
      final model = CertificateElementModel.fromJson(
        Map<String, dynamic>.from(res),
      );
      elements[i]
        ..apiId = model.id ?? elements[i].apiId
        // URL جدید تصویر پس از آپلود base64
        ..imageUrl = model.image ?? elements[i].imageUrl;
      if (model.image != null) {
        elements[i].imageData = null;
      }
    }
  }

  /// «ذخیره به‌عنوان قالب جدید» — ایجاد Template + سید فیلدها + Layout
  /// (پس‌زمینه تصویری کپی نمی‌شود؛ در بک‌اند فقط با آپلود فایل قابل ساخت است)
  Future<int?> duplicateToApi() async {
    if (templateId == null) return null;
    final invalid = _validateForSave();
    if (invalid != null) {
      onToast?.call(invalid, error: true);
      return null;
    }
    saveStatus = CertSaveStatus.saving;
    notifyListeners();
    final r = await _api.createTemplate(
      title: '$templateName (کپی)',
      orientation: orientation,
      width: orientation == 'portrait' ? _kA4PortraitW : _kA4LandscapeW,
      height: orientation == 'portrait' ? _kA4PortraitH : _kA4LandscapeH,
    );
    if (r['success'] != true || r['data'] is! CertificateTemplateModel) {
      saveStatus = CertSaveStatus.error;
      onToast?.call(
        r['error']?.toString() ?? 'خطا در ایجاد قالب جدید',
        error: true,
      );
      notifyListeners();
      return null;
    }
    final created = r['data'] as CertificateTemplateModel;
    await _api.seedDefaultFields(created.id);
    final fr = await _api.getTemplateFields(created.id);
    final newKeys = <String>{};
    if (fr['success'] == true) {
      for (final f in (fr['data'] as List).cast<CertificateFieldModel>()) {
        newKeys.add(f.fieldKey);
      }
    }
    final total = elements.length;
    final portable = elements
        .where(
          (e) => e.dynamicField == null || newKeys.contains(e.dynamicField),
        )
        .map((e) {
          final m = _toApiModel(e);
          return CertificateElementModel(
            elementType: m.elementType,
            name: m.name,
            fieldKey: m.fieldKey,
            text: m.text,
            image: m.image,
            imageData: m.imageData,
            x: m.x,
            y: m.y,
            width: m.width,
            height: m.height,
            rotation: m.rotation,
            zIndex: m.zIndex,
            visible: m.visible,
            locked: m.locked,
            style: m.style,
          );
        })
        .toList();
    // عناصر Image را با دانلود مجدد فایل به قالب جدید منتقل می‌کنیم
    // (Element جدید نمی‌تواند مستقیماً URL را بنویسد؛ فقط base64)
    final moved = <CertificateElementModel>[];
    for (final e in portable) {
      if (e.elementType == 'image' &&
          (e.imageData == null || e.imageData!.isEmpty)) {
        final b64 = await _fetchImageAsBase64(e.image);
        if (b64 == null) continue; // فایل قابل انتقال نبود → حذف با پیام
        moved.add(e.copyWith(imageData: b64, image: null));
      } else {
        moved.add(e);
      }
    }
    final lr = await _api.saveLayout(created.id, moved);
    saveStatus = CertSaveStatus.saved;
    notifyListeners();
    if (lr['success'] != true) {
      onToast?.call(
        'قالب جدید ساخته شد اما چیدمان ذخیره نشد: ${lr['error']}',
        error: true,
      );
    } else {
      final dropped = total - portable.length;
      onToast?.call(
        dropped > 0
            ? 'قالب جدید ساخته شد — $dropped عنصرِ وابسته به فیلد سفارشی '
                  'منتقل نشد.'
            : 'قالب جدید «${created.title}» ساخته شد.',
      );
    }
    return created.id;
  }

  /// دانلود مجدد تصویر (برای انتقال بین قالب‌ها) → base64
  Future<String?> _fetchImageAsBase64(String? url) async {
    final resolved = MediaUrl.resolve(url);
    if (resolved == null) return null;
    final bytes = await _api.fetchAssetBytes(resolved);
    if (bytes == null) return null;
    return base64Encode(bytes);
  }

  /// پیش‌فرض کردن قالب (بک‌اند: پیش‌فرض فقط روی قالب active مجاز است)
  Future<void> setDefaultTemplate(bool value) async {
    if (templateId == null) return;
    final r = await _api.updateTemplate(
      id: templateId!,
      status: value && !isTemplateActive ? 'active' : null,
      isDefault: value,
    );
    if (r['success'] != true) {
      onToast?.call(
        r['error']?.toString() ?? 'خطا در تغییر قالب پیش‌فرض',
        error: true,
      );
      notifyListeners();
      return;
    }
    final updated = r['data'];
    if (updated is CertificateTemplateModel) {
      templateStatus = updated.status;
      templateIsDefault = updated.isDefault;
    } else {
      templateIsDefault = value;
      if (value) templateStatus = 'active';
    }
    onToast?.call(
      value
          ? 'این قالب به‌عنوان پیش‌فرض صدور انتخاب شد.'
          : 'قالب پیش‌فرض از این قالب برداشته شد.',
    );
    notifyListeners();
  }

  /// فعال/غیرفعال کردن قالب — PATCH status (مطابق صفحه لیست)
  Future<void> toggleActive() async {
    if (templateId == null) return;
    final next = isTemplateActive ? 'draft' : 'active';
    final r = await _api.setTemplateStatus(id: templateId!, status: next);
    if (r['success'] != true) {
      onToast?.call(
        r['error']?.toString() ?? 'خطا در تغییر وضعیت قالب',
        error: true,
      );
      notifyListeners();
      return;
    }
    templateStatus = next;
    onToast?.call(
      next == 'active'
          ? 'قالب فعال شد و در صدور استفاده می‌شود.'
          : 'قالب به پیش‌نویس تغییر وضعیت یافت.',
    );
    notifyListeners();
  }

  // ── background ──────────────────────────────────────────────
  void setPendingBackground(XFile file) {
    pendingBackground = file;
    removeBackgroundRequested = false;
    metaDirty = true;
    markDirty();
    onToast?.call('تصویر پس‌زمینه انتخاب شد — با «ذخیره تغییرات» آپلود می‌شود.');
  }

  void requestRemoveBackground() {
    if (backgroundUrl == null && pendingBackground == null) return;
    pendingBackground = null;
    removeBackgroundRequested = true;
    backgroundUrl = null;
    metaDirty = true;
    markDirty();
  }

  void setOrientation(String value) {
    final v = value == 'portrait' ? 'portrait' : 'landscape';
    if (orientation == v) return;
    pushHistory();
    final old = canvasSize;
    orientation = v;
    apiWidth = v == 'portrait' ? _kA4PortraitW : _kA4LandscapeW;
    apiHeight = v == 'portrait' ? _kA4PortraitH : _kA4LandscapeH;
    // بازتنظیم مختصات نسبت‌به Canvas جدید — موقعیت Normalized حفظ می‌شود
    final next = canvasSize;
    for (final e in elements) {
      e.x = e.x / old.width * next.width;
      e.y = e.y / old.height * next.height;
      e.width = e.width / old.width * next.width;
      e.height = e.height / old.height * next.height;
    }
    metaDirty = true;
    markDirty();
  }

  // ── selection ───────────────────────────────────────────────
  void select(String? id) {
    selectedIds.clear();
    if (id != null) {
      selectedIds.add(id);
      final el = elements.firstWhereOrNull((e) => e.id == id);
      if (el != null) {
        if (el.isImage || el.isQr) {
          guideStep = 2;
        } else {
          guideStep = 1;
        }
      }
    }
    notifyListeners();
  }

  /// Ctrl+Click — انتخاب چندتایی
  void toggleSelect(String id) {
    if (!selectedIds.remove(id)) selectedIds.add(id);
    notifyListeners();
  }

  void clearSelection() {
    if (selectedIds.isEmpty) return;
    selectedIds.clear();
    notifyListeners();
  }

  void selectAll() {
    selectedIds
      ..clear()
      ..addAll(elements.map((e) => e.id));
    notifyListeners();
  }

  // ── align / distribute (§10) ────────────────────────────────
  // تک‌انتخاب → تراز نسبت به Canvas؛ چندانتخاب → نسبت به باکس انتخاب
  void _alignSel(bool horizontal, int edge) {
    final sel = selectedElements.where((e) => !e.locked).toList();
    if (sel.isEmpty) return;
    pushHistory();
    double minX, maxX, minY, maxY;
    if (sel.length == 1) {
      minX = 0;
      maxX = cw;
      minY = 0;
      maxY = ch;
    } else {
      minX = sel.map((e) => e.x).reduce(math.min);
      maxX = sel.map((e) => e.x + e.width).reduce(math.max);
      minY = sel.map((e) => e.y).reduce(math.min);
      maxY = sel.map((e) => e.y + e.height).reduce(math.max);
    }
    for (final e in sel) {
      if (horizontal) {
        switch (edge) {
          case 0:
            e.x = sel.length > 1 ? minX : 0;
            break;
          case 1:
            e.x = (minX + maxX) / 2 - e.width / 2;
            break;
          default:
            e.x = sel.length > 1 ? maxX - e.width : cw - e.width;
        }
      } else {
        switch (edge) {
          case 0:
            e.y = sel.length > 1 ? minY : 0;
            break;
          case 1:
            e.y = (minY + maxY) / 2 - e.height / 2;
            break;
          default:
            e.y = sel.length > 1 ? maxY - e.height : ch - e.height;
        }
      }
    }
    markDirty();
  }

  void alignLeft() => _alignSel(true, 0);
  void alignCenterH() => _alignSel(true, 1);
  void alignRight() => _alignSel(true, 2);
  void alignTop() => _alignSel(false, 0);
  void alignMiddle() => _alignSel(false, 1);
  void alignBottom() => _alignSel(false, 2);

  void _distribute(bool horizontal) {
    final sel = [...selectedElements.where((e) => !e.locked)];
    if (sel.length < 3) return;
    pushHistory();
    sel.sort((a, b) => horizontal ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
    double start = horizontal ? sel.first.x : sel.first.y;
    double end = horizontal
        ? sel.last.x + sel.last.width
        : sel.last.y + sel.last.height;
    double usable = horizontal
        ? end - start - sel.map((e) => e.width).fold(0.0, (a, b) => a + b)
        : end - start - sel.map((e) => e.height).fold(0.0, (a, b) => a + b);
    final gap = usable / (sel.length - 1);
    double cur = start;
    for (final e in sel) {
      if (horizontal) {
        e.x = cur;
        cur += e.width + gap;
      } else {
        e.y = cur;
        cur += e.height + gap;
      }
    }
    markDirty();
  }

  void distributeH() => _distribute(true);
  void distributeV() => _distribute(false);

  // ── grid / snap toggle ──────────────────────────────────────
  void toggleGrid() {
    showGrid = !showGrid;
    notifyListeners();
  }

  void toggleSnap() {
    snapEnabled = !snapEnabled;
    notifyListeners();
  }

  /// Conflict Resolve: «ذخیره بازنویسی» — نسخه سرور را تازه می‌کند و Save می‌زند
  Future<void> overwriteConflict() async {
    if (templateId == null) return;
    final r = await _api.getTemplateDetail(templateId!);
    if (r['success'] == true) {
      final data = r['data'] as Map<String, dynamic>;
      final t = data['template'] as CertificateTemplateModel;
      templateVersion = t.version;
      conflictDetected = false;
      onToast?.call('بازیابی — تغییرات شما بازنویسی می‌شود.');
      save();
    } else {
      onToast?.call(
        r['error']?.toString() ?? 'خطا در دریافت نسخه قالب',
        error: true,
      );
    }
  }

  /// Conflict Resolve: «بارگذاری نسخه سرور»
  Future<void> reloadAfterConflict() async {
    conflictDetected = false;
    discardDraft();
    await loadFromApi();
  }

  // ── zoom / hand ─────────────────────────────────────────────
  void setZoom(double v) {
    final z = v.clamp(0.25, 3.0);
    if (z == zoom) return;
    zoom = z;
    notifyListeners();
  }

  void setHandMode(bool v) {
    if (handMode == v) return;
    handMode = v;
    notifyListeners();
  }

  // ── elements ops ────────────────────────────────────────────
  void _insert(CertElement el) {
    pushHistory();
    elements.add(el);
    selectedIds
      ..clear()
      ..add(el.id);
    markDirty();
  }

  void addTextElement() {
    _insert(
      CertElement(
        id: _newId(),
        name: 'متن جدید',
        x: (cw - 220) / 2,
        y: (ch - 40) / 2,
        width: 220,
        height: 40,
        zIndex: _maxZ() + 1,
        content: 'متن جدید',
        fontFamily: 'IRANYekan',
        fontSize: 24,
        color: const Color(0xFF1F2937),
      ),
    );
  }

  /// افزودن Element متنی از دیالوگ پیشرفتهٔ «افزودن متن»
  void addTextElementFromPayload(Map<String, dynamic> p) {
    final vAlign = (p['verticalAlign'] ?? 'center').toString();
    _insert(
      CertElement(
        id: _newId(),
        name: (p['text'] as String?)?.isNotEmpty == true
            ? (p['text'] as String).substring(
                0,
                math.min(12, (p['text'] as String).length),
              )
            : 'متن',
        x: (cw - 220) / 2,
        y: (ch - 40) / 2,
        width: 220,
        height: 40,
        zIndex: _maxZ() + 1,
        content: (p['text'] ?? 'متن جدید').toString(),
        fontFamily: (p['font'] ?? 'IRANYekan').toString(),
        fontSize: (p['fontSize'] as num?)?.toDouble() ?? 24,
        bold: p['bold'] == true,
        italic: p['italic'] == true,
        underline: p['underline'] == true,
        strike: p['strikethrough'] == true,
        textAlign: (p['horizontalAlign'] ?? 'center').toString(),
        vAlign: vAlign == 'center' ? 'middle' : vAlign,
        color: p['colorAccent'] == true
            ? const Color(0xFF2F80ED)
            : const Color(0xFF1F2937),
        letterSpacing: (p['letterSpacing'] as num?)?.toDouble() ?? 0,
        lineHeight: (p['lineHeight'] as num?)?.toDouble() ?? 1.6,
      ),
    );
  }

  void addDynamicElement(CertFieldDef def) {
    _insert(
      CertElement(
        id: _newId(),
        type: 'dynamic_text',
        name: def.label,
        x: (cw - 240) / 2,
        y: (ch - 44) / 2,
        width: 240,
        height: 44,
        zIndex: _maxZ() + 1,
        content: '{{${def.key}}}',
        dynamicField: def.key,
        fontSize: 22,
        bold: true,
        color: const Color(0xFF17213A),
      ),
    );
  }

  /// انتخاب فایل تصویر + تبدیل به base64 و نسبت طبیعی (با محدودیت ۲MB)
  Future<(String, double)?> _pickImageFile(String label) async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (x == null) return null;
      final bytes = await x.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        onToast?.call('حجم تصویر باید کمتر از ۲ مگابایت باشد.', error: true);
        return null;
      }
      double ratio = 0;
      try {
        final decoded = await ui.instantiateImageCodec(bytes);
        final frame = await decoded.getNextFrame();
        final img = frame.image;
        ratio = img.width / img.height;
        img.dispose();
      } catch (_) {}
      return (base64Encode(bytes), ratio);
    } catch (_) {
      onToast?.call('خطا در انتخاب $label', error: true);
      return null;
    }
  }

  /// افزودن Element تصویری (لوگو/امضا/مهر) از فایل انتخابی
  Future<void> addImageElement() async {
    final picked = await _pickImageFile('تصویر Element');
    if (picked == null) return;
    const w = 180.0;
    final h = picked.$2 > 0 ? w / picked.$2 : 180.0;
    _insert(
      CertElement(
        id: _newId(),
        type: 'image',
        name: 'تصویر',
        x: (cw - w) / 2,
        y: (ch - h) / 2,
        width: w,
        height: h,
        zIndex: _maxZ() + 1,
        content: '',
        imageData: picked.$1,
        aspectRatio: picked.$2,
        aspectLock: true,
      ),
    );
  }

  /// افزودن Element کد QR — محتوا هنگام صدور از verification_code ساخته می‌شود
  void addQrElement() {
    _insert(
      CertElement(
        id: _newId(),
        type: 'qr_code',
        name: 'کد QR',
        x: cw - 160,
        y: ch - 160,
        width: 120,
        height: 120,
        zIndex: _maxZ() + 1,
        content: '',
      ),
    );
  }

  /// جایگزینی تصویر یک Element موجود
  Future<void> replaceElementImage(String id) async {
    final el = elements.firstWhereOrNull((e) => e.id == id);
    if (el == null) return;
    final picked = await _pickImageFile('تصویر جدید');
    if (picked == null) return;
    updateElement(id, (e) {
      e.imageData = picked.$1;
      e.imageUrl = null;
      if (picked.$2 > 0) {
        e.aspectRatio = picked.$2;
        if (e.aspectLock) e.height = e.width / picked.$2;
      }
    });
  }

  void setDescription(String v) {
    description = v;
    metaDirty = true;
    markDirty();
  }

  int _maxZ() {
    var m = 0;
    for (final e in elements) {
      if (e.zIndex > m) m = e.zIndex;
    }
    return m;
  }

  void duplicateSelection() {
    final sel = selectedElements;
    if (sel.isEmpty) return;
    pushHistory();
    final clones = <CertElement>[];
    for (final e in sel) {
      clones.add(e.clone(newId: _newId(), dx: 12, dy: 12, newZ: _maxZ() + 1));
    }
    elements.addAll(clones);
    selectedIds
      ..clear()
      ..addAll(clones.map((c) => c.id));
    markDirty();
  }

  void copySelection() {
    final sel = selectedElements;
    if (sel.isEmpty) return;
    clipboardJson = jsonEncode(sel.map((e) => e.toJson()).toList());
  }

  void paste() {
    if (clipboardJson == null) return;
    pushHistory();
    final list = (jsonDecode(clipboardJson!) as List)
        .map((j) => CertElement.fromJson(j as Map<String, dynamic>))
        .toList();
    final pasted = <CertElement>[];
    for (var i = 0; i < list.length; i++) {
      pasted.add(
        list[i].clone(newId: _newId(), dx: 12, dy: 12, newZ: _maxZ() + 1),
      );
    }
    elements.addAll(pasted);
    selectedIds
      ..clear()
      ..addAll(pasted.map((c) => c.id));
    markDirty();
  }

  void deleteSelection() {
    if (selectedIds.isEmpty) return;
    pushHistory();
    elements.removeWhere((e) => selectedIds.contains(e.id));
    selectedIds.clear();
    markDirty();
  }

  void updateElement(
    String id,
    void Function(CertElement) fn, {
    bool burst = false,
  }) {
    final e = elements.firstWhereOrNull((e) => e.id == id);
    if (e == null) return;
    pushHistory(burst: burst);
    fn(e);
    markDirty();
  }

  void setDynamicField(String id, CertFieldDef def) {
    updateElement(id, (e) {
      e.type = 'dynamic_text';
      e.dynamicField = def.key;
      e.content = '{{${def.key}}}';
      e.name = def.label;
    });
  }

  /// تبدیل Element پویا به متن ثابت (حذف اتصال به فیلد)
  void clearDynamicField(String id) {
    updateElement(id, (e) {
      e.type = 'text';
      e.dynamicField = null;
      e.content = e.content.replaceAll(RegExp(r'\{\{[^}]*\}\}'), '').trim();
      if (e.content.isEmpty) e.content = 'متن';
    });
  }

  void moveSelectedBy(double dx, double dy) {
    if (selectedIds.isEmpty) return;
    pushHistory(burst: true);
    for (final e in selectedElements) {
      if (e.locked) continue;
      e.x = (e.x + dx).clamp(0.0, cw);
      e.y = (e.y + dy).clamp(0.0, ch);
    }
    markDirty();
  }

  // ── drag helpers (بدون push تکراری در حین درگ) ──────────────
  /// اطلاع‌رسانی بدون تغییر history (برای درگ/ری‌سایز زنده)
  void notifyCanvas() => notifyListeners();

  void dragElement(
    String id,
    double x,
    double y, {
    List<double> vg = const [],
    List<double> hg = const [],
  }) {
    final e = elements.firstWhereOrNull((e) => e.id == id);
    if (e == null) return;
    // delta قبل از clamp تا بقیهٔ گروه با همان حرکت جابه‌جا شوند
    final rawDx = x - e.x, rawDy = y - e.y;
    e.x = (x.isFinite ? x : e.x).clamp(0.0, cw);
    e.y = (y.isFinite ? y : e.y).clamp(0.0, ch);
    // حرکت گروهی عناصر انتخابی
    if (selectedIds.length > 1) {
      for (final o in elements) {
        if (o.id == id || o.locked || !selectedIds.contains(o.id)) continue;
        o.x = (o.x + rawDx).clamp(0.0, cw);
        o.y = (o.y + rawDy).clamp(0.0, ch);
      }
    }
    vGuides = vg;
    hGuides = hg;
    notifyListeners();
  }

  void endDrag() {
    vGuides = [];
    hGuides = [];
    markDirty();
  }

  void clearGuides() {
    if (vGuides.isEmpty && hGuides.isEmpty) return;
    vGuides = [];
    hGuides = [];
    notifyListeners();
  }

  void selectMany(Iterable<String> ids) {
    selectedIds
      ..clear()
      ..addAll(ids);
    notifyListeners();
  }

  void notifySelection() => notifyListeners();

  // ── فرمان‌های Viewport (Fit/FitWidth/100 از Toolbar/Keyboard) ──
  // 0 = Fit | 1 = Fit Width | 2 = 100% — Workspace مصرف می‌کند
  int viewportCmd = 0;
  int viewportCmdSerial = 0;
  void requestViewport(int cmd) {
    viewportCmd = cmd;
    viewportCmdSerial++;
    notifyListeners();
  }

  // ── درخواست ویرایش متن (Double-click روی عنصر) ──────────────
  String? textEditId;
  int textEditSerial = 0;
  void requestTextEdit(String id) {
    select(id);
    panelTab = 0;
    textEditId = id;
    textEditSerial++;
    notifyListeners();
  }

  // ── Context Menu (§46/§47) ──────────────────────────────────
  void showContextMenu(BuildContext context, CertElement e, Offset globalPos) {
    select(e.id);
    final isLocked = e.locked;
    final isHidden = !e.visible;
    showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPos.dx,
        globalPos.dy,
        globalPos.dx + 1,
        globalPos.dy + 1,
      ),
      color: _cCard,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      constraints: const BoxConstraints(minWidth: 190),
      items: [
        _ctxItem('edit', Icons.edit_outlined, 'ویرایش متن'),
        _ctxItem('duplicate', Icons.copy_rounded, 'تکرار (Duplicate)'),
        _ctxItem('cut', Icons.content_cut_rounded, 'برش (Cut)'),
        _ctxItem('copy', Icons.content_copy_rounded, 'کپی'),
        _ctxItem('paste', Icons.paste_rounded, 'چسباندن'),
        _ctxItem('front', Icons.vertical_align_top_rounded, 'آوردن به جلو'),
        _ctxItem('forward', Icons.keyboard_arrow_up_rounded, 'یک لایه بالا'),
        _ctxItem(
          'backward',
          Icons.keyboard_arrow_down_rounded,
          'یک لایه پایین',
        ),
        _ctxItem('back', Icons.vertical_align_bottom_rounded, 'بردن به عقب'),
        const PopupMenuDivider(),
        _ctxItem(
          'lock',
          isLocked ? Icons.lock_open_rounded : Icons.lock_rounded,
          isLocked ? 'باز کردن قفل' : 'قفل کردن',
        ),
        _ctxItem(
          'hide',
          isHidden ? Icons.visibility_rounded : Icons.visibility_off_rounded,
          isHidden ? 'نمایش' : 'مخفی کردن',
        ),
        _ctxItem('replace', Icons.swap_horiz_rounded, 'جایگزینی تصویر'),
        const PopupMenuDivider(),
        _ctxItem('delete', Icons.delete_outline_rounded, 'حذف', danger: true),
      ],
    ).then((action) {
      if (action == null) return;
      switch (action) {
        case 'edit':
          requestTextEdit(e.id);
          break;
        case 'duplicate':
          duplicateSelection();
          break;
        case 'cut':
          copySelection();
          deleteSelection();
          break;
        case 'copy':
          copySelection();
          break;
        case 'paste':
          paste();
          break;
        case 'front':
          bringToFront();
          break;
        case 'forward':
          bringForward();
          break;
        case 'backward':
          sendBackward();
          break;
        case 'back':
          sendToBack();
          break;
        case 'lock':
          toggleLock(e.id);
          break;
        case 'hide':
          toggleVisible(e.id);
          break;
        case 'replace':
          if (e.isImage) replaceElementImage(e.id);
          break;
        case 'delete':
          deleteSelection();
          break;
      }
    });
  }

  PopupMenuItem<String> _ctxItem(
    String value,
    IconData icon,
    String label, {
    bool danger = false,
  }) {
    final color = danger
        ? (_certPalette?.error ?? const Color(0xFFF52B35))
        : (_certPalette?.onSurface ?? const Color(0xFF17213A));
    return PopupMenuItem(
      value: value,
      height: 38,
      child: Row(
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(fontFamily: _kFont, fontSize: 12.5, color: color),
          ),
        ],
      ),
    );
  }

  /// محاسبه Snap به مرکز/لبه Canvas و مرکز/لبه عناصر دیگر
  (double, double, List<double>, List<double>) snapPosition(
    CertElement el,
    double x,
    double y,
  ) {
    const thr = 6.0;
    final xTargets = <double>[0, cw / 2, cw];
    final yTargets = <double>[0, ch / 2, ch];
    for (final o in elements) {
      if (o.id == el.id || !o.visible) continue;
      xTargets.addAll([o.x, o.x + o.width / 2, o.x + o.width]);
      yTargets.addAll([o.y, o.y + o.height / 2, o.y + o.height]);
    }
    double bestDx = thr, nx = x;
    double bestDy = thr, ny = y;
    bool hitX = false, hitY = false;

    for (final t in xTargets) {
      for (final edge in [x, x + el.width / 2, x + el.width]) {
        final d = (edge - t).abs();
        if (d < bestDx) {
          bestDx = d;
          nx = x + (t - edge);
          hitX = true;
        }
      }
    }
    for (final t in yTargets) {
      for (final edge in [y, y + el.height / 2, y + el.height]) {
        final d = (edge - t).abs();
        if (d < bestDy) {
          bestDy = d;
          ny = y + (t - edge);
          hitY = true;
        }
      }
    }
    if (!hitX && snapEnabled) {
      // Snap به Grid وقتی هیچ راهنمایی فعال نیست
      nx = (x / gridSize).roundToDouble() * gridSize;
    }
    if (!hitY && snapEnabled) {
      ny = (y / gridSize).roundToDouble() * gridSize;
    }
    if (!hitX && !snapEnabled) nx = x;
    if (!hitY && !snapEnabled) ny = y;

    final vg = <double>[];
    final hg = <double>[];
    if (hitX) {
      for (final t in xTargets) {
        if ([
          nx,
          nx + el.width / 2,
          nx + el.width,
        ].any((p) => (p - t).abs() < 0.6)) {
          vg.add(t);
        }
      }
    }
    if (hitY) {
      for (final t in yTargets) {
        if ([
          ny,
          ny + el.height / 2,
          ny + el.height,
        ].any((p) => (p - t).abs() < 0.6)) {
          hg.add(t);
        }
      }
    }
    return (nx, ny, vg, hg);
  }

  // ── layers ops ──────────────────────────────────────────────
  /// onReorderItem ایندکس جدید را از قبل تنظیم کرده است
  void reorderLayers(int oldIndex, int newIndex) {
    if (oldIndex < 0 ||
        newIndex < 0 ||
        oldIndex >= elements.length ||
        newIndex > elements.length) {
      return; // ایندکس بیات (Rebuild حین Drag) — بدون crash
    }
    pushHistory();
    // لیست نمایشی: از لایه بالا به پایین (zIndex نزولی)
    final list = [...elements];
    list.sort((a, b) {
      final z = b.zIndex.compareTo(a.zIndex);
      return z != 0 ? z : b.id.compareTo(a.id);
    });
    final item = list.removeAt(oldIndex.clamp(0, list.length - 1));
    list.insert(newIndex.clamp(0, list.length), item);
    // zIndex جدید: آیتم اولِ لیست = بالاترین لایه
    for (var i = 0; i < list.length; i++) {
      final z = list.length - 1 - i;
      final orig = elements.firstWhereOrNull((e) => e.id == list[i].id);
      if (orig != null) orig.zIndex = z;
    }
    markDirty();
  }

  void toggleVisible(String id) {
    updateElement(id, (e) => e.visible = !e.visible);
  }

  void toggleLock(String id) {
    updateElement(id, (e) => e.locked = !e.locked);
  }

  void renameElement(String id, String name) {
    updateElement(
      id,
      (e) => e.name = name.trim().isEmpty ? e.name : name.trim(),
    );
  }

  void setTemplateName(String name) {
    if (name.trim().isEmpty) return;
    templateName = name.trim();
    metaDirty = true;
    markDirty();
  }

  // ── layer quick ops ─────────────────────────────────────────
  void _normalizeZ() {
    final list = [...elements]
      ..sort((a, b) {
        final z = a.zIndex.compareTo(b.zIndex);
        return z != 0 ? z : a.id.compareTo(b.id);
      });
    for (var i = 0; i < list.length; i++) {
      list[i].zIndex = i;
    }
  }

  void bringToFront() {
    if (!hasSelection) return;
    pushHistory();
    final maxZ = elements.map((e) => e.zIndex).fold(0, math.max);
    for (final e in selectedElements) {
      e.zIndex = maxZ + 1;
    }
    _normalizeZ();
    markDirty();
  }

  void sendToBack() {
    if (!hasSelection) return;
    pushHistory();
    final minZ = elements.map((e) => e.zIndex).fold(0, math.min);
    for (final e in selectedElements) {
      e.zIndex = minZ - 1;
    }
    _normalizeZ();
    markDirty();
  }

  void bringForward() {
    if (!hasSelection) return;
    pushHistory();
    for (final e in selectedElements) {
      e.zIndex += 1;
    }
    _normalizeZ();
    markDirty();
  }

  void sendBackward() {
    if (!hasSelection) return;
    pushHistory();
    for (final e in selectedElements) {
      e.zIndex -= 1;
    }
    _normalizeZ();
    markDirty();
  }

  @override
  void dispose() {
    _histTimer?.cancel();
    _draftTimer?.cancel();
    super.dispose();
  }
}

// ============================================================
// 🖥 صفحه اصلی
// ============================================================

class CertificateDesignerView extends StatefulWidget {
  const CertificateDesignerView({super.key, this.templateId});

  /// قالبی که از صفحه لیست/ویرایش باز شده — برای بارگذاری Layout از API
  final int? templateId;

  @override
  State<CertificateDesignerView> createState() =>
      _CertificateDesignerViewState();
}

class _CertificateDesignerViewState extends State<CertificateDesignerView> {
  late final CertDesignerController _c = CertDesignerController(
    templateId: widget.templateId,
  );
  bool _fullscreen = false;
  bool _panelOpenNarrow = true;
  bool _loadingTemplate = false;

  @override
  void initState() {
    super.initState();
    _c.onToast = (msg, {error = false}) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              msg,
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: error ? _kDanger : _kPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
    };
    _c.onConflict = () {
      if (mounted) _showConflictDialog();
    };
    if (widget.templateId != null) {
      _loadingTemplate = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final ok = await _c.loadFromApi();
        if (!mounted) return;
        setState(() => _loadingTemplate = false);
        if (ok) {
          if (_c.pendingDraft != null) {
            _showDraftRecoverDialog();
          } else {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    'قالب «${_c.templateName}» بارگذاری شد',
                    style: TextStyle(fontFamily: _kFont, fontSize: 13),
                  ),
                  backgroundColor: _kPrimary,
                  behavior: SnackBarBehavior.floating,
                ),
              );
          }
        }
      });
    }
  }

  void _showDraftRecoverDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _cCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _kBlueBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(Icons.history_rounded, color: _kBlueFg, size: 22),
              ),
              const SizedBox(width: 10),
              Text(
                'بازیابی تغییرات ذخیره‌نشده',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _cOnSurface,
                ),
              ),
            ],
          ),
          content: Text(
            'نشست قبلی با تغییرات ذخیره‌نشده بسته شده است. '
            'می‌خواهید آن‌ها را بازیابی کنم یا نسخهٔ سرور بارگذاری شود؟',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 13,
              height: 1.9,
              color: _cOnSurfaceVariant,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                _c.discardDraft();
                Navigator.of(ctx).pop();
              },
              child: Text(
                'بی‌خیال (نسخه سرور)',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  color: _cOnSurfaceVariant,
                ),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _kPrimary),
              onPressed: () {
                _c.recoverDraft();
                Navigator.of(ctx).pop();
              },
              child: Text(
                'بازیابی تغییرات',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showConflictDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _cCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _kWarnBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.sync_problem_rounded,
                  color: _kWarnFg,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'تعارض نسخه',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _cOnSurface,
                ),
              ),
            ],
          ),
          content: Text(
            'این قالب پس از باز کردن شما روی سرور ذخیره شده است. '
            'تغییرات شما حفظ شده اما ذخیره نشده — یک گزینه را انتخاب کنید.',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 13,
              height: 1.9,
              color: _cOnSurfaceVariant,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _c.reloadAfterConflict();
              },
              child: Text(
                'بارگذاری نسخه سرور',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  color: _cOnSurfaceVariant,
                ),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _kPrimary),
              onPressed: () {
                Navigator.of(ctx).pop();
                _c.overwriteConflict();
              },
              child: Text(
                'ذخیره با تغییرات من',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool get _isEditingText {
    final f = FocusManager.instance.primaryFocus;
    return f != null && f.context?.widget is EditableText;
  }

  // ── Reset — بازیابی از بک‌اند با تأیید ─────────────────────────
  void _attemptReset() {
    if (widget.templateId == null) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _cCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: Text(
            'بازیابی قالب',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: _cOnSurface,
            ),
          ),
          content: Text(
            'تغییرات ذخیره‌نشده حذف شده و آخرین نسخهٔ ذخیره‌شده از سرور '
            'بارگذاری می‌شود. ادامه می‌دهید؟',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 13,
              height: 1.9,
              color: _cOnSurfaceVariant,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'انصراف',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _kPrimaryDark,
                ),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _kPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () async {
                Navigator.of(ctx).pop();
                setState(() => _loadingTemplate = true);
                await _c.loadFromApi();
                if (mounted) setState(() => _loadingTemplate = false);
              },
              child: Text(
                'بازیابی',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Save As — ایجاد قالب جدید از روی چیدمان فعلی ─────────────
  Future<void> _saveAsNewTemplate() async {
    final id = await _c.duplicateToApi();
    if (id == null || !mounted) return;
    context.pushReplacement(
      '/customer-dashboard/certificate-designer',
      extra: {'templateId': id},
    );
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    final ctrl = HardwareKeyboard.instance.isControlPressed;
    final shift = HardwareKeyboard.instance.isShiftPressed;
    final key = event.logicalKey;

    // Space → Hand Tool (فقط وقتی در حال تایپ نیستیم)
    if (key == LogicalKeyboardKey.space) {
      if (_isEditingText) return KeyEventResult.ignored;
      if (event is KeyDownEvent && !ctrl) {
        _c.setHandMode(true);
      } else if (event is KeyUpEvent) {
        _c.setHandMode(false);
      }
      return KeyEventResult.handled;
    }

    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    if (ctrl) {
      if (key == LogicalKeyboardKey.keyS) {
        _c.save();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyZ && !shift) {
        _c.undo();
        return KeyEventResult.handled;
      }
      if ((key == LogicalKeyboardKey.keyZ && shift) ||
          key == LogicalKeyboardKey.keyY) {
        _c.redo();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyD) {
        _c.duplicateSelection();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyC) {
        _c.copySelection();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyV) {
        _c.paste();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyA && !_isEditingText) {
        _c.selectAll();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.digit0) {
        _c.requestViewport(2); // 100%
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.digit1) {
        _c.requestViewport(0); // Fit
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.digit2) {
        _c.requestViewport(1); // Fit Width
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (_isEditingText) return KeyEventResult.ignored;

    if (key == LogicalKeyboardKey.delete ||
        key == LogicalKeyboardKey.backspace) {
      unawaited(certConfirmDeleteSelection(context, _c));
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      _c.clearSelection();
      return KeyEventResult.handled;
    }
    const step1 = 1.0, step10 = 10.0;
    final step = shift ? step10 : step1;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _c.moveSelectedBy(-step, 0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _c.moveSelectedBy(step, 0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _c.moveSelectedBy(0, -step);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _c.moveSelectedBy(0, step);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _attemptBack() {
    void go() {
      final router = GoRouter.of(context);
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/customer-dashboard');
      }
    }

    if (!_c.dirty) {
      go();
      return;
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _cCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _kDangerLight,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  color: _kDanger,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'تغییرات ذخیره نشده',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _cOnSurface,
                ),
              ),
            ],
          ),
          content: Text(
            'تغییراتی که اعمال کرده‌اید هنوز ذخیره نشده‌اند. '
            'می‌توانید ذخیره کنید، به ویرایش برگردید، یا بدون ذخیره خارج شوید.',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 13,
              height: 1.9,
              color: _cOnSurfaceVariant,
            ),
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'ادامه ویرایش',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _kPrimaryDark,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                go();
              },
              child: Text(
                'خروج بدون ذخیره',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _kDanger,
                ),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _kPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () async {
                Navigator.of(ctx).pop();
                await _c.save();
                if (!mounted) return;
                if (!_c.dirty && _c.saveStatus == CertSaveStatus.saved) {
                  go();
                }
              },
              child: Text(
                'ذخیره و خروج',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 🎨 هماهنگ با تم پنل (روشن/تیره) — مثل role_list_view
    _certPalette = context.palette;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _attemptBack();
      },
      child: Focus(
        autofocus: true,
        onKeyEvent: _handleKey,
        child: DefaultTextStyle.merge(
          style: TextStyle(fontFamily: _kFont, color: _cOnSurface),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              // پس‌زمینه از Shell (palette.scaffoldBackground) گرفته می‌شود
              backgroundColor: Colors.transparent,
              // ✅ فاصله از چپ و راست مثل role_list_view (16px — فول عرض)
              body: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      children: [
                        _TopToolbar(
                          controller: _c,
                          onBack: _attemptBack,
                          onReset: widget.templateId == null
                              ? null
                              : _attemptReset,
                          onSaveAs: widget.templateId == null
                              ? null
                              : _saveAsNewTemplate,
                        ),
                        const SizedBox(height: 8),
                        _GuidedStepsBar(
                          controller: _c,
                          onPreview: () => showCertPreviewDialog(context, _c),
                          onSave: () => _c.save(),
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, cons) {
                              final narrow = cons.maxWidth < 1180;
                              final showPanel = narrow
                                  ? _panelOpenNarrow
                                  : true;
                              return Row(
                                textDirection: TextDirection.rtl,
                                children: [
                                  // ── Right Properties/Layers/Fields Panel ──
                                  if (!narrow || _panelOpenNarrow) ...[
                                    _PropertiesPanel(controller: _c),
                                    const SizedBox(width: 12),
                                  ],
                                  // ── Center Workspace ──
                                  Expanded(
                                    child: Stack(
                                      children: [
                                        _Workspace(
                                          controller: _c,
                                          fullscreen: _fullscreen,
                                          onToggleFullscreen: () => setState(
                                            () => _fullscreen = !_fullscreen,
                                          ),
                                        ),
                                        // در عرض کم: دکمه باز/بسته کردن پنل
                                        if (narrow)
                                          Positioned(
                                            top: 8,
                                            right: 8,
                                            child: Tooltip(
                                              message: showPanel
                                                  ? 'بستن پنل تنظیمات'
                                                  : 'پنل تنظیمات / لایه‌ها / فیلدها',
                                              child: Material(
                                                color: _cCard,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child: InkWell(
                                                  onTap: () => setState(
                                                    () => _panelOpenNarrow =
                                                        !_panelOpenNarrow,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  child: Container(
                                                    width: 38,
                                                    height: 38,
                                                    decoration: BoxDecoration(
                                                      border: Border.all(
                                                        color: _cOutline,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                    child: Icon(
                                                      showPanel
                                                          ? Icons
                                                                .chevron_right_rounded
                                                          : Icons.tune_rounded,
                                                      size: 18,
                                                      color: _cOnSurface,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  // ── Left Designer Toolbar (در Fullscreen پنهان) ──
                                  if (!_fullscreen &&
                                      (!narrow || !_panelOpenNarrow)) ...[
                                    const SizedBox(width: 12),
                                    _LeftToolbar(controller: _c),
                                  ],
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_loadingTemplate)
                    const Positioned.fill(
                      child: ColoredBox(
                        color: Color(0x66FFFFFF),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ① TOP EDITOR TOOLBAR (76px)
// ============================================================

class _TopToolbar extends StatelessWidget {
  final CertDesignerController controller;
  final VoidCallback onBack;
  final VoidCallback? onReset;
  final VoidCallback? onSaveAs;

  const _TopToolbar({
    required this.controller,
    required this.onBack,
    this.onReset,
    this.onSaveAs,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Container(
          height: 76,
          width: double.infinity,
          decoration: BoxDecoration(
            color: _cCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _cDivider),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A253750),
                offset: Offset(0, 2),
                blurRadius: 8,
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            // LTR تا «بازگشت / وضعیت / عنوان» واقعاً سمت چپِ نوار بنشینند
            // و ذخیره/پیش‌نمایش سمت راست بمانند (مطابق درخواست UI).
            textDirection: TextDirection.ltr,
            children: [
              // ── سمت چپ: بازگشت + وضعیت + عنوان ──
              _BackButton(onBack: onBack),
              const SizedBox(width: 12),
              _StatusPill(controller: controller),
              const SizedBox(width: 10),
              Flexible(child: _SaveStatusBadge(controller: controller)),
              const SizedBox(width: 10),
              Flexible(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _TitleBlock(controller: controller),
                ),
              ),
              const Spacer(),
              // ── سمت راست: Undo/Redo + پیش‌نمایش + ذخیره ──
              _UndoRedoButtons(controller: controller),
              const SizedBox(width: 14),
              _PreviewButton(controller: controller),
              const SizedBox(width: 10),
              _SaveMenuButton(
                controller: controller,
                onReset: onReset,
                onSaveAs: onSaveAs,
              ),
              _SaveButton(controller: controller),
            ],
          ),
        );
      },
    );
  }
}

/// منوی گزینه‌های ذخیره — کنار دکمهٔ اصلی (Reset / Save As)
class _SaveMenuButton extends StatelessWidget {
  final CertDesignerController controller;
  final VoidCallback? onReset;
  final VoidCallback? onSaveAs;

  const _SaveMenuButton({
    required this.controller,
    this.onReset,
    this.onSaveAs,
  });

  @override
  Widget build(BuildContext context) {
    final hasItems = onReset != null || onSaveAs != null;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => PopupMenuButton<String>(
        tooltip: 'گزینه‌های ذخیره',
        enabled: hasItems && controller.saveStatus != CertSaveStatus.saving,
        color: _cCard,
        position: PopupMenuPosition.under,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        onSelected: (v) {
          if (v == 'reset') {
            onReset?.call();
          } else {
            onSaveAs?.call();
          }
        },
        itemBuilder: (context) => [
          if (onReset != null)
            const PopupMenuItem(
              value: 'reset',
              height: 44,
              child: Row(
                children: [
                  Icon(
                    Icons.restart_alt_rounded,
                    size: 17,
                    color: Color(0xFF17213A),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'بازیابی آخرین نسخهٔ ذخیره‌شده',
                    style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5),
                  ),
                ],
              ),
            ),
          if (onSaveAs != null)
            const PopupMenuItem(
              value: 'saveas',
              height: 44,
              child: Row(
                children: [
                  Icon(
                    Icons.file_copy_outlined,
                    size: 17,
                    color: Color(0xFF17213A),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'ذخیره به‌عنوان قالب جدید',
                    style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5),
                  ),
                ],
              ),
            ),
        ],
        child: Container(
          width: 44,
          height: 46,
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            border: Border.all(color: _cOutline),
            borderRadius: BorderRadius.circular(7),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.arrow_drop_down_rounded,
            size: 22,
            color: hasItems ? _cOnSurface : _cOnSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Pill وضعیت Active/Draft قالب — کلیک = تغییر وضعیت (API)
class _StatusPill extends StatelessWidget {
  final CertDesignerController controller;
  const _StatusPill({required this.controller});

  @override
  Widget build(BuildContext context) {
    final connected = controller.connected;
    final active = controller.isTemplateActive;
    final label = !connected
        ? 'قالب محلی'
        : switch (controller.templateStatus) {
            'active' => 'فعال',
            'archived' => 'بایگانی',
            _ => 'پیش‌نویس',
          };
    return Tooltip(
      message: connected
          ? (active
                ? 'غیرفعال کردن قالب (صدور از این قالب متوقف می‌شود)'
                : 'فعال کردن قالب — در فرآیند صدور استفاده می‌شود')
          : 'برای فعال‌سازی، قالب را از صفحه «قالب‌های گواهینامه» باز کنید',
      child: Material(
        color: active ? _kSuccessBg : _kWarnBg,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          onTap: connected ? () => controller.toggleActive() : null,
          customBorder: const StadiumBorder(),
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: active
                    ? _kActiveBorder
                    : _kWarnFg.withValues(alpha: .35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  active ? Icons.bolt_rounded : Icons.bolt_outlined,
                  size: 14,
                  color: active ? _kPrimaryDark : _kWarnFg,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: active ? _kPrimaryDark : _kWarnFg,
                    ),
                  ),
                ),
                if (controller.templateIsDefault) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.star_rounded, size: 13, color: _kWarnFg),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  final VoidCallback onBack;
  const _BackButton({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _cCard,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onBack,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 118,
          height: 46,
          decoration: BoxDecoration(
            border: Border.all(color: _cOutline),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.arrow_back_rounded, size: 17, color: _cOnSurface),
              const SizedBox(width: 6),
              Text(
                'بازگشت',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _cOnSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitleBlock extends StatefulWidget {
  final CertDesignerController controller;
  const _TitleBlock({required this.controller});

  @override
  State<_TitleBlock> createState() => _TitleBlockState();
}

class _TitleBlockState extends State<_TitleBlock> {
  bool _editing = false;
  late TextEditingController _ctrl;
  late FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.controller.templateName);
    _focus = FocusNode();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commit() {
    widget.controller.setTemplateName(_ctrl.text);
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (_editing) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: TextField(
          controller: _ctrl,
          focusNode: _focus..requestFocus(),
          maxLength: 100,
          autofocus: true,
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: _cOnSurface,
          ),
          decoration: InputDecoration(
            isDense: true,
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 10,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: _kPrimary),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: _kPrimary, width: 1.6),
            ),
          ),
          onSubmitted: (_) => _commit(),
        ),
      );
    }
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () {
        _ctrl.text = c.templateName;
        setState(() => _editing = true);
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Text(
                c.templateName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _cOnSurface,
                ),
              ),
            ),
          ),
          const SizedBox(width: 7),
          Icon(Icons.edit_outlined, size: 15, color: _cOnSurfaceVariant),
        ],
      ),
    );
  }
}

class _SaveStatusBadge extends StatelessWidget {
  final CertDesignerController controller;
  const _SaveStatusBadge({required this.controller});

  @override
  Widget build(BuildContext context) {
    final st = controller.saveStatus;
    final (bg, fg, label) = switch (st) {
      CertSaveStatus.saved => (
        _kSuccessBg,
        _kPrimaryDark,
        controller.lastSavedLabel,
      ),
      CertSaveStatus.unsaved => (_kWarnBg, _kWarnFg, 'تغییرات ذخیره نشده'),
      CertSaveStatus.saving => (_kSuccessBg, _kPrimaryDark, 'در حال ذخیره...'),
      CertSaveStatus.error => (_kDangerLight, _kDanger, 'خطا در ذخیره'),
    };

    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (st == CertSaveStatus.saving)
            SizedBox(
              width: 13,
              height: 13,
              child: CircularProgressIndicator(strokeWidth: 2, color: fg),
            )
          else
            Icon(
              st == CertSaveStatus.error
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_rounded,
              size: 15,
              color: fg,
            ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UndoRedoButtons extends StatelessWidget {
  final CertDesignerController controller;
  const _UndoRedoButtons({required this.controller});

  @override
  Widget build(BuildContext context) {
    Widget btn(String tip, IconData icon, bool enabled, VoidCallback onTap) {
      return Tooltip(
        message: tip,
        child: Material(
          color: _cCard,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 47,
              height: 46,
              decoration: BoxDecoration(
                border: Border.all(color: _cOutline),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Opacity(
                opacity: enabled ? 1 : 0.4,
                child: Icon(icon, size: 19, color: _cOnSurface),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        btn(
          'Undo (Ctrl+Z)',
          Icons.undo_rounded,
          controller.canUndo,
          controller.undo,
        ),
        const SizedBox(width: 8),
        btn(
          'Redo (Ctrl+Shift+Z)',
          Icons.redo_rounded,
          controller.canRedo,
          controller.redo,
        ),
      ],
    );
  }
}

class _PreviewButton extends StatelessWidget {
  final CertDesignerController controller;
  const _PreviewButton({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _cCard,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: () => _openDetailsPreview(context, controller),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 145,
          height: 46,
          decoration: BoxDecoration(
            border: Border.all(color: _cOutline),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.visibility_outlined, size: 18, color: _cOnSurface),
              const SizedBox(width: 7),
              Text(
                'پیش‌نمایش',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _cOnSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// باز کردن «جزئیات گواهینامه» در حالت پیش‌نمایش قالبِ فعلیِ Designer
Future<void> _openDetailsPreview(
  BuildContext context,
  CertDesignerController c,
) async {
  String? bgB64;
  final pending = c.pendingBackground;
  if (pending != null) {
    try {
      bgB64 = base64Encode(await pending.readAsBytes());
    } catch (_) {}
  }
  if (!context.mounted) return;
  final preview = CertificateTemplatePreview(
    templateId: c.templateId,
    title: c.templateName,
    canvasWidth: c.canvasSize.width,
    canvasHeight: c.canvasSize.height,
    backgroundUrl: c.backgroundUrl,
    backgroundB64: bgB64,
    values: {for (final f in c.fields) f.key: f.sample},
    elements: [
      for (final e in c.elements)
        if (e.visible)
          CertPreviewItem(
            kind: e.type,
            x: e.x,
            y: e.y,
            width: e.width,
            height: e.height,
            rotation: e.rotation,
            opacity: e.opacity,
            text: e.content,
            fieldKey: e.dynamicField,
            imageUrl: e.imageUrl,
            imageB64: e.imageData,
            fontSize: e.fontSize,
            bold: e.bold,
            color: e.color,
            textAlign: e.textAlign,
          ),
    ],
  );
  await showCertificateDetailsDialog(context, preview: preview);
}

/// API عمومی پیش‌نمایش قالب — استفاده‌شده توسط صفحه «قالب‌های گواهینامه»
Future<void> showCertPreviewDialog(
  BuildContext context,
  CertDesignerController c,
) => _openDetailsPreview(context, c);

class _SaveButton extends StatelessWidget {
  final CertDesignerController controller;
  const _SaveButton({required this.controller});

  @override
  Widget build(BuildContext context) {
    final saving = controller.saveStatus == CertSaveStatus.saving;
    return Material(
      color: saving ? _kSaveBtn.withValues(alpha: .7) : _kSaveBtn,
      borderRadius: BorderRadius.circular(7),
      child: InkWell(
        onTap: saving ? null : () => controller.save(),
        borderRadius: BorderRadius.circular(7),
        child: Container(
          width: 207,
          height: 46,
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (saving)
                SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              else
                Icon(Icons.save_outlined, size: 19, color: Colors.white),
              const SizedBox(width: 9),
              Text(
                saving ? 'در حال ذخیره…' : 'ذخیره تغییرات',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// نوار مراحل هدایت‌شده — کاربران مبتدی را قدم‌به‌قدم راهنمایی می‌کند
/// بدون محدود کردن دسترسی مستقیم کاربران حرفه‌ای.
class _GuidedStepsBar extends StatelessWidget {
  const _GuidedStepsBar({
    required this.controller,
    required this.onPreview,
    required this.onSave,
  });

  final CertDesignerController controller;
  final VoidCallback onPreview;
  final VoidCallback onSave;

  static const _steps = <(String, String)>[
    ('قالب', 'نام، جهت و پس‌زمینه'),
    ('متن‌ها', 'ویرایش نوشته‌های گواهینامه'),
    ('تصاویر', 'لوگو، مهر یا کد QR'),
    ('ظاهر', 'رنگ، اندازه و چیدمان'),
    ('پیش‌نمایش', 'دیدن نتیجه نهایی'),
    ('ذخیره', 'ثبت تغییرات روی سرور'),
  ];

  void _go(int i) {
    controller.setGuideStep(i);
    switch (i) {
      case 0:
        controller.clearSelection();
        controller.requestPanelTab(0);
        break;
      case 1:
        controller.requestPanelTab(0);
        final text = controller.elements
            .where((e) => !e.isImage && !e.isQr && e.visible)
            .firstOrNull;
        if (text != null) controller.select(text.id);
        break;
      case 2:
        controller.requestPanelTab(0);
        final img = controller.elements
            .where((e) => (e.isImage || e.isQr) && e.visible)
            .firstOrNull;
        if (img != null) {
          controller.select(img.id);
        } else {
          controller.clearSelection();
        }
        break;
      case 3:
        controller.requestPanelTab(0);
        break;
      case 4:
        onPreview();
        break;
      case 5:
        onSave();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final active = controller.guideStep;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: _cCard,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _cDivider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'راهنمای ساخت: مرحله ${active + 1} از ${_steps.length} — ${_steps[active].$2}',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: _cOnSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, cons) {
                  final compact = cons.maxWidth < 720;
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Row(
                      textDirection: TextDirection.rtl,
                      children: [
                        for (var i = 0; i < _steps.length; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          _stepChip(
                            index: i,
                            label: compact ? '${i + 1}' : '${i + 1}. ${_steps[i].$1}',
                            active: i == active,
                            done: i < active || (i == 5 && !controller.dirty),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _stepChip({
    required int index,
    required String label,
    required bool active,
    required bool done,
  }) {
    return Material(
      color: active
          ? _kPrimary
          : done
              ? _kPrimaryLight
              : _cSurfaceLow,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: () => _go(index),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: active
                  ? Colors.white
                  : done
                      ? _kActiveFg
                      : _cOnSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ② LEFT DESIGNER TOOLBAR (120px)
// ============================================================

/// حذف با تأیید فقط برای انتخاب چندتایی (§28)
Future<void> certConfirmDeleteSelection(
  BuildContext context,
  CertDesignerController c,
) async {
  if (c.selectedIds.isEmpty) return;
  if (c.selectedIds.length == 1) {
    c.deleteSelection();
    return;
  }
  final n = c.selectedIds.length;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: _cCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          'حذف $n عنصر',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: _cOnSurface,
          ),
        ),
        content: Text(
          'همه $n عنصر انتخاب‌شده حذف می‌شود. با Undo (Ctrl+Z) قابل بازگشت است.',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 12.5,
            height: 1.9,
            color: _cOnSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'انصراف',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 12.5,
                color: _cOnSurfaceVariant,
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _kDanger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'حذف $n عنصر',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    ),
  );
  if (ok == true) c.deleteSelection();
}

class _LeftToolbar extends StatelessWidget {
  final CertDesignerController controller;
  const _LeftToolbar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final hasSel = controller.hasSelection;
        return Container(
          width: 120,
          margin: EdgeInsets.zero,
          decoration: BoxDecoration(
            color: _cCard,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _cOutlineLow),
          ),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _tool(
                icon: Icons.title_rounded,
                label: 'افزودن متن',
                iconBg: _kIconGreenBg,
                iconColor: _kIconGreenFg,
                onTap: () => showCertificateTextAddDialog(
                  context,
                  onTextAdded: (p) => controller.addTextElementFromPayload(p),
                ),
              ),
              _divider(),
              // ── افزودن اطلاعات خودکار (نام، دوره، تاریخ…) ──
              PopupMenuButton<CertFieldDef>(
                tooltip: 'افزودن اطلاعات خودکار (مثل نام و عنوان دوره)',
                position: PopupMenuPosition.under,
                color: _cCard,
                elevation: 6,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                constraints: const BoxConstraints(minWidth: 200),
                onSelected: controller.addDynamicElement,
                itemBuilder: (ctx) => [
                  for (final f in controller.fields)
                    PopupMenuItem(
                      value: f,
                      height: 38,
                      child: Row(
                        children: [
                          Icon(
                            Icons.data_object_rounded,
                            size: 15,
                            color: _kPrimaryDark,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            f.label,
                            style: TextStyle(
                              fontFamily: _kFont,
                              fontSize: 12.5,
                              color: _cOnSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                child: _toolBody(
                  icon: Icons.data_object_rounded,
                  label: 'اطلاعات خودکار',
                  iconBg: _kIconGreenBg,
                  iconColor: _kIconGreenFg,
                ),
              ),
              _divider(),
              _tool(
                icon: Icons.image_outlined,
                label: 'افزودن لوگو / تصویر',
                iconBg: _kBlueBg,
                iconColor: _kBlueFg,
                onTap: controller.addImageElement,
              ),
              _divider(),
              _tool(
                icon: Icons.qr_code_2_rounded,
                label: 'افزودن کد QR',
                iconBg: _kPurpleBg,
                iconColor: _kPurpleFg,
                onTap: controller.addQrElement,
              ),
              _divider(),
              _tool(
                icon: Icons.copy_rounded,
                label: 'کپی از این مورد',
                iconBg: _kBlueBg,
                iconColor: _kBlueFg,
                enabled: hasSel,
                onTap: controller.duplicateSelection,
              ),
              _divider(),
              _tool(
                icon: Icons.delete_outline_rounded,
                label: 'حذف',
                iconBg: _kDangerLight,
                iconColor: _kDanger,
                enabled: hasSel,
                onTap: () => certConfirmDeleteSelection(context, controller),
              ),
              _divider(),
              _tool(
                icon: Icons.layers_rounded,
                label: 'فهرست عناصر',
                iconBg: _kPurpleBg,
                iconColor: _kPurpleFg,
                onTap: () => controller.requestPanelTab(1),
              ),
              _divider(),
              _tool(
                icon: Icons.bolt_rounded,
                label: 'اطلاعات خودکار',
                iconBg: _kIconGreenBg,
                iconColor: _kIconGreenFg,
                onTap: () => controller.requestPanelTab(2),
              ),
              const SizedBox(height: 14),
            ],
          ),
        );
      },
    );
  }

  Widget _divider() => Container(
    height: 1,
    margin: const EdgeInsets.symmetric(horizontal: 14),
    color: _cDivider,
  );

  Widget _tool({
    required IconData icon,
    required String label,
    required Color iconBg,
    required Color iconColor,
    bool enabled = true,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: _toolBody(
          icon: icon,
          label: label,
          iconBg: iconBg,
          iconColor: iconColor,
        ),
      ),
    );
  }

  Widget _toolBody({
    required IconData icon,
    required String label,
    required Color iconBg,
    required Color iconColor,
  }) {
    return Container(
      height: 92,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(7),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 19, color: iconColor),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 11,
              height: 1.5,
              color: _cOnSurface,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ③ CENTER WORKSPACE + ZOOM TOOLBAR
// ============================================================

class _Workspace extends StatefulWidget {
  final CertDesignerController controller;
  final bool fullscreen;
  final VoidCallback onToggleFullscreen;

  const _Workspace({
    required this.controller,
    required this.fullscreen,
    required this.onToggleFullscreen,
  });

  @override
  State<_Workspace> createState() => _WorkspaceState();
}

/// حالت ماشین Interaction — در هر لحظه فقط یک نفر Pointer را مالک است (§68)
enum _VMode { none, drag, resize, rotate, pan, marquee }

class _WorkspaceState extends State<_Workspace> {
  final GlobalKey _viewportKey = GlobalKey(debugLabel: 'certViewport');
  final ValueNotifier<int> _live = ValueNotifier<int>(0);
  Size _viewport = Size.zero;
  Offset _pan = Offset.zero; // موقعیت Canvas (px صفحه) نسبت به Viewport

  _VMode _mode = _VMode.none;
  int? _pointerId;
  Offset _downLocal = Offset.zero; // مختظهٔ Pointer در Viewport هنگام Down
  Offset _downCanvas = Offset.zero; // همان نقطه در مختصات منطقی Canvas
  bool _moved = false;
  // Double-click دستی (رویداد فلاتر tapCount ندارد)
  DateTime? _lastUpAt;
  Offset _lastUpLocal = Offset.zero;

  // Drag
  final Map<String, Offset> _grab =
      {}; // id → آفست نقطهٔ گرفته‌شده نسبت به عنصر
  final Map<String, Offset> _startPos = {}; // id → x,y شروع ژست
  String _primary = '';

  // Resize / Rotate
  String _handle = '';
  Rect _startRect = Rect.zero;
  final Map<String, Rect> _groupStart = {};
  double _rotBase = 0, _rotPointerBase = 0;
  Offset _rotCenter = Offset.zero;
  Rect? _marquee;
  Offset _panStart = Offset.zero;
  MouseCursor _cursor = MouseCursor.defer;
  Offset _hoverCanvas = Offset.zero;
  bool _fittedOnce = false;
  int _lastVpSerial = 0;

  CertDesignerController get c => widget.controller;

  @override
  void dispose() {
    _live.dispose();
    super.dispose();
  }

  // ── تبدیل مختصات واحد (§2/§3) ────────────────────────────────
  Offset _toCanvas(Offset global) {
    final ctx = _viewportKey.currentContext;
    if (ctx == null) return Offset.zero;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null) return Offset.zero;
    final local = box.globalToLocal(global);
    return (local - _pan) / c.zoom;
  }

  Offset _canvasToViewportLocal(Offset p) => p * c.zoom + _pan;

  // ── Zoom حول نشانگر (§9) ─────────────────────────────────────
  void _setZoomAt(double z, {Offset? anchorLocal}) {
    final nz = z.clamp(0.25, 3.0);
    if (nz == c.zoom) return;
    final a = anchorLocal ?? _viewport.center(Offset.zero);
    final canvasAnchor = (a - _pan) / c.zoom;
    c.setZoom(nz);
    _pan = a - canvasAnchor * nz;
    setState(() {});
  }

  void _centerPan() {
    _pan = Offset(
      (_viewport.width - c.canvasSize.width * c.zoom) / 2,
      (_viewport.height - c.canvasSize.height * c.zoom) / 2,
    );
  }

  double get _fitZoom {
    if (_viewport == Size.zero) return 1;
    final zx = (_viewport.width - 56) / c.canvasSize.width;
    final zy = (_viewport.height - 56) / c.canvasSize.height;
    final z = math.min(zx, zy);
    if (!z.isFinite || z <= 0) return c.zoom;
    return z.clamp(0.25, 3.0);
  }

  double get _fitWidthZoom {
    if (_viewport == Size.zero) return 1;
    return ((_viewport.width - 56) / c.canvasSize.width).clamp(0.25, 3.0);
  }

  void _applyViewportCmd(int cmd) {
    // 0=Fit 1=FitWidth 2=100%
    final z = switch (cmd) {
      1 => _fitWidthZoom,
      2 => 1.0,
      _ => _fitZoom,
    };
    _setZoomAt(z);
    _centerPan();
    setState(() {});
  }

  // ── Hit Testing (§24/§25/§26) ────────────────────────────────
  /// نقطه در مختصات Canvas داخل Rect چرخیده؟
  bool _hitRotated(CertElement e, Offset p) {
    final cx = e.x + e.width / 2, cy = e.y + e.height / 2;
    final t = -e.rotation * math.pi / 180;
    final dx = p.dx - cx, dy = p.dy - cy;
    final lx = dx * math.cos(t) - dy * math.sin(t) + cx;
    final ly = dx * math.sin(t) + dy * math.cos(t) + cy;
    return lx >= e.x &&
        lx <= e.x + e.width &&
        ly >= e.y &&
        ly <= e.y + e.height;
  }

  /// بالاترین عنصر مرئی زیر نقطه؛ alt → عنصر بعدی (Cycle) (§25)
  CertElement? _hitElement(Offset p, {bool alt = false}) {
    final stack = <CertElement>[];
    for (final e in c.sortedElements.reversed) {
      if (!e.visible) continue;
      if (_hitRotated(e, p)) stack.add(e);
    }
    if (stack.isEmpty) return null;
    return alt && stack.length > 1 ? stack[1] : stack.first;
  }

  /// هندل‌ها در فضای صفحه تست می‌شوند تا Hit Area مستقل از Zoom ثابت بماند (§66)
  (String, String)? _hitHandle(Offset global) {
    final ctx = _viewportKey.currentContext;
    final box = ctx?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final local = box.globalToLocal(global);
    for (final e in c.sortedElements.reversed) {
      if (!e.visible || !c.selectedIds.contains(e.id)) continue;
      for (final h in _handlePoints(e)) {
        final sp = _canvasToViewportLocal(h.$2);
        if ((sp - local).distance <= 12) {
          return (e.id, h.$1);
        }
      }
      final rot = _canvasToViewportLocal(_handlePoints(e).last.$2);
      if ((rot - local).distance <= 13) return (e.id, 'rot');
    }
    return null;
  }

  /// ۸ هندل + هندل Rotate (آخرین) در مختصات Canvas با احتساب Rotation
  List<(String, Offset)> _handlePoints(CertElement e) {
    final t = e.rotation * math.pi / 180;
    final ca = math.cos(t), sa = math.sin(t);
    final cx = e.x + e.width / 2, cy = e.y + e.height / 2;
    Offset rot(double px, double py) {
      final dx = px - cx, dy = py - cy;
      return Offset(cx + dx * ca - dy * sa, cy + dx * sa + dy * ca);
    }

    final pts = <(String, Offset)>[
      ('nw', rot(e.x, e.y)),
      ('n', rot(e.x + e.width / 2, e.y)),
      ('ne', rot(e.x + e.width, e.y)),
      ('w', rot(e.x, e.y + e.height / 2)),
      ('e', rot(e.x + e.width, e.y + e.height / 2)),
      ('sw', rot(e.x, e.y + e.height)),
      ('s', rot(e.x + e.width / 2, e.y + e.height)),
      ('se', rot(e.x + e.width, e.y + e.height)),
      ('rot', rot(e.x + e.width / 2, e.y - 28)),
    ];
    return pts;
  }

  // ── رویدادهای Pointer (§4/§5/§6/§69/§70) ─────────────────────
  void _onPointerDown(PointerDownEvent e) {
    if (e.buttons == 0) return;
    final ctx = _viewportKey.currentContext;
    final box = ctx?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final local = box.globalToLocal(e.position);
    final p = _toCanvas(e.position);

    // Right-click → Context Menu
    if (e.buttons & kSecondaryMouseButton != 0) {
      final hit = _hitElement(p);
      if (hit != null) {
        c.select(hit.id);
        c.showContextMenu(context, hit, e.position);
      }
      return;
    }

    // Middle button یا Hand/Space → Pan (§7/§8)
    final wantsPan = e.buttons & kMiddleMouseButton != 0 || c.handMode;
    if (wantsPan) {
      _mode = _VMode.pan;
      _pointerId = e.pointer;
      _downLocal = local;
      _panStart = _pan;
      setState(() {});
      return;
    }

    // Double-click روی متن → ویرایش (§50)
    final isDouble =
        _lastUpAt != null &&
        DateTime.now().difference(_lastUpAt!) <
            const Duration(milliseconds: 350) &&
        (local - _lastUpLocal).distance < 14;
    if (isDouble) {
      _lastUpAt = null;
      final hit = _hitElement(p);
      if (hit != null && !hit.isImage && !hit.isQr) {
        c.requestTextEdit(hit.id);
        return;
      }
    }

    final handle = _hitHandle(e.position);
    if (handle != null) {
      final el = c.elements.firstWhereOrNull((x) => x.id == handle.$1);
      if (el != null && !el.locked) {
        _mode = handle.$2 == 'rot' ? _VMode.rotate : _VMode.resize;
        _pointerId = e.pointer;
        _handle = handle.$2;
        _primary = el.id;
        _downCanvas = p;
        _startRect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
        _groupStart.clear();
        for (final o in c.elements) {
          if (o.locked || !c.selectedIds.contains(o.id)) continue;
          _groupStart[o.id] = Rect.fromLTWH(o.x, o.y, o.width, o.height);
        }
        if (_mode == _VMode.rotate) {
          _rotCenter = Offset(el.x + el.width / 2, el.y + el.height / 2);
          _rotBase = el.rotation;
          _rotPointerBase =
              math.atan2(p.dy - _rotCenter.dy, p.dx - _rotCenter.dx) *
              180 /
              math.pi;
        }
        c.pushHistory(burst: false); // یک ژست = یک Undo (§40)
        _moved = false;
        setState(() {});
        return;
      }
    }

    final hitEl = _hitElement(p, alt: HardwareKeyboard.instance.isAltPressed);
    if (hitEl != null) {
      final multi =
          HardwareKeyboard.instance.isControlPressed ||
          HardwareKeyboard.instance.isMetaPressed ||
          HardwareKeyboard.instance.isShiftPressed;
      if (multi) {
        c.toggleSelect(hitEl.id);
      } else if (!c.selectedIds.contains(hitEl.id)) {
        c.select(hitEl.id);
      }
      if (hitEl.locked) return; // قفل: فقط انتخاب (§26)
      _mode = _VMode.drag;
      _pointerId = e.pointer;
      _primary = hitEl.id;
      _downCanvas = p;
      _grab.clear();
      _startPos.clear();
      for (final o in c.elements) {
        if (o.locked || !c.selectedIds.contains(o.id) || !o.visible) {
          continue;
        }
        _grab[o.id] = Offset(p.dx - o.x, p.dy - o.y); // Grab Offset (§4)
        _startPos[o.id] = Offset(o.x, o.y);
      }
      c.pushHistory(burst: false); // یک ژست = یک Undo (§40)
      _moved = false;
      setState(() {});
      return;
    }

    // فضای خالی → Marquee (کلیک بدون حرکت = Deselect) (§31/§75)
    _mode = _VMode.marquee;
    _pointerId = e.pointer;
    _downCanvas = p;
    _marquee = Rect.fromPoints(p, p);
    _moved = false;
    setState(() {});
  }

  void _onPointerMove(PointerMoveEvent e) {
    final ctx = _viewportKey.currentContext;
    final box = ctx?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final local = box.globalToLocal(e.position);

    if (_pointerId != e.pointer || _mode == _VMode.none) {
      // Hover: Cursor + مختصات Status Bar بدون notify کنترلر (§67)
      final p = _toCanvas(e.position);
      _hoverCanvas = p;
      final next = _cursorFor(e.position, p);
      if (next != _cursor) setState(() => _cursor = next);
      return;
    }

    if ((local - _downLocal).distance > 3) _moved = true;
    final p = _toCanvas(e.position);

    switch (_mode) {
      case _VMode.pan:
        _pan = _panStart + (local - _downLocal);
        setState(() {});
        break;
      case _VMode.drag:
        _applyDrag(p);
        break;
      case _VMode.resize:
        _applyResize(p);
        break;
      case _VMode.rotate:
        _applyRotate(p);
        break;
      case _VMode.marquee:
        _marquee = Rect.fromPoints(_downCanvas, p);
        _live.value++;
        break;
      case _VMode.none:
        break;
    }
  }

  MouseCursor _cursorFor(Offset global, Offset p) {
    if (c.handMode) return SystemMouseCursors.grab;
    final h = _hitHandle(global);
    if (h != null && h.$2 != 'rot') {
      return switch (h.$2) {
        'nw' || 'se' => SystemMouseCursors.resizeUpLeftDownRight,
        'ne' || 'sw' => SystemMouseCursors.resizeUpRightDownLeft,
        'n' || 's' => SystemMouseCursors.resizeUpDown,
        _ => SystemMouseCursors.resizeLeftRight,
      };
    }
    if (h != null && h.$2 == 'rot') return SystemMouseCursors.grab;
    final el = _hitElement(p);
    if (el == null) return MouseCursor.defer;
    return el.locked ? SystemMouseCursors.basic : SystemMouseCursors.move;
  }

  void _applyDrag(Offset p) {
    final prim = c.elements.firstWhereOrNull((e) => e.id == _primary);
    final grab = _grab[_primary];
    final start = _startPos[_primary];
    if (prim == null || grab == null || start == null) return;
    // Snap فقط روی عنصر اصلی؛ بقیه همان دلتا را می‌گیرند (§29/§34)
    final (sx, sy, vg, hg) = c.snapPosition(
      prim,
      p.dx - grab.dx,
      p.dy - grab.dy,
    );
    final dx = sx - start.dx, dy = sy - start.dy;
    for (final entry in _startPos.entries) {
      final o = c.elements.firstWhereOrNull((e) => e.id == entry.key);
      if (o == null) continue;
      o.x = _cl(entry.value.dx + dx, 0.0, c.cw - o.width);
      o.y = _cl(entry.value.dy + dy, 0.0, c.ch - o.height);
    }
    c.vGuides = vg;
    c.hGuides = hg;
    _live.value++; // فقط Canvas/Overlay repaint — پنل‌ها rebuild نمی‌شوند (§36)
  }

  void _applyResize(Offset p) {
    final d = p - _downCanvas;
    final r0 = _startRect;
    double x = r0.left, y = r0.top, w = r0.width, h = r0.height;
    const min = 10.0;
    if (_handle.contains('w')) {
      x = r0.left + d.dx;
      w = r0.width - d.dx;
    }
    if (_handle.contains('e')) {
      w = r0.width + d.dx;
    }
    if (_handle.contains('n')) {
      y = r0.top + d.dy;
      h = r0.height - d.dy;
    }
    if (_handle.contains('s')) {
      h = r0.height + d.dy;
    }
    if (w < min) {
      if (_handle.contains('w')) x = r0.right - min;
      w = min;
    }
    if (h < min) {
      if (_handle.contains('n')) y = r0.bottom - min;
      h = min;
    }
    final prim = c.elements.firstWhereOrNull((e) => e.id == _primary);
    final shift = HardwareKeyboard.instance.isShiftPressed;
    final corner = _handle.length == 2;
    final lockAspect =
        prim != null &&
        corner &&
        ((prim.aspectLock && prim.isImage && prim.aspectRatio > 0) ||
            (shift && prim.aspectRatio > 0));
    if (lockAspect) {
      final ratio = prim.aspectRatio > 0
          ? prim.aspectRatio
          : (r0.height > 0 ? r0.width / r0.height : 1);
      h = w / ratio;
      if (_handle.contains('n')) y = r0.bottom - h;
    }
    // Clamp فقط روی مقدار نهایی (§21)
    w = w.clamp(min, c.cw).toDouble();
    h = h.clamp(min, c.ch).toDouble();
    if (lockAspect) {
      final ratio = prim.aspectRatio > 0
          ? prim.aspectRatio
          : (r0.height > 0 ? r0.width / r0.height : 1);
      h = (w / ratio).clamp(min, c.ch).toDouble();
      w = (h * ratio).clamp(min, c.cw).toDouble();
    }
    x = x.clamp(0.0, c.cw - w);
    y = y.clamp(0.0, c.ch - h);
    final fx = r0.width > 0 ? w / r0.width : 1.0;
    final fy = r0.height > 0 ? h / r0.height : 1.0;
    if (_groupStart.length <= 1) {
      prim
        ?..x = x
        ..y = y
        ..width = w
        ..height = h;
    } else {
      // Multi Resize: همه بر اساس ضریب گروه، با حفظ موقعیت نسبی (§30)
      var g0 = _groupStart.values.first;
      for (final r in _groupStart.values.skip(1)) {
        g0 = Rect.fromLTRB(
          math.min(g0.left, r.left),
          math.min(g0.top, r.top),
          math.max(g0.right, r.right),
          math.max(g0.bottom, r.bottom),
        );
      }
      final gx = g0.left, gy = g0.top;
      for (final entry in _groupStart.entries) {
        final o = c.elements.firstWhereOrNull((e) => e.id == entry.key);
        if (o == null) continue;
        final r = entry.value;
        o
          ..width = (r.width * fx).clamp(min, c.cw).toDouble()
          ..height = (r.height * fy).clamp(min, c.ch).toDouble()
          ..x = (gx + (r.left - gx) * fx).clamp(0.0, c.cw - o.width)
          ..y = (gy + (r.top - gy) * fy).clamp(0.0, c.ch - o.height);
      }
    }
    _live.value++;
  }

  void _applyRotate(Offset p) {
    final prim = c.elements.firstWhereOrNull((e) => e.id == _primary);
    if (prim == null) return;
    final ang =
        math.atan2(p.dy - _rotCenter.dy, p.dx - _rotCenter.dx) * 180 / math.pi;
    var rot = _rotBase + (ang - _rotPointerBase);
    if (HardwareKeyboard.instance.isShiftPressed) {
      rot = (rot / 15).roundToDouble() * 15; // Snap 15° (§23)
    }
    if (!rot.isFinite) return;
    prim.rotation = rot.clamp(-360.0, 360.0);
    _live.value++;
  }

  void _onPointerUp(PointerUpEvent e) {
    if (_pointerId != e.pointer) return;
    final mode = _mode;
    _mode = _VMode.none;
    _pointerId = null;
    // ثبت آخرین Up برای تشخیص Double-click
    final ctx = _viewportKey.currentContext;
    final box = ctx?.findRenderObject() as RenderBox?;
    if (box != null && !_moved) {
      _lastUpAt = DateTime.now();
      _lastUpLocal = box.globalToLocal(e.position);
    } else {
      _lastUpAt = null;
    }
    switch (mode) {
      case _VMode.drag:
      case _VMode.resize:
      case _VMode.rotate:
        c.endDrag(); // پاک‌سازی Guides + markDirty (ذخیره فقط دستی)
        break;
      case _VMode.marquee:
        final rect = _marquee;
        _marquee = null;
        if (rect != null && _moved && rect.width > 2 && rect.height > 2) {
          final ids = <String>[];
          for (final o in c.elements) {
            if (!o.visible) continue;
            final r = Rect.fromLTWH(o.x, o.y, o.width, o.height);
            if (rect.overlaps(r) || rect.contains(r.center)) ids.add(o.id);
          }
          if (HardwareKeyboard.instance.isControlPressed) {
            c.selectedIds.addAll(ids);
            c.notifySelection();
          } else {
            c.selectMany(ids);
          }
        } else if (!_moved) {
          c.clearSelection(); // کلیک روی فضای خالی (§75)
        }
        _live.value++;
        break;
      case _VMode.pan:
      case _VMode.none:
        break;
    }
    setState(() {});
  }

  void _onPointerCancel(PointerCancelEvent e) {
    if (_pointerId != e.pointer) return;
    // وضعیت نیمه‌کاره باقی نمی‌ماند (§70) — geometry اعمال‌شده می‌ماند
    _mode = _VMode.none;
    _pointerId = null;
    _marquee = null;
    c.clearGuides();
    _live.value++;
    setState(() {});
  }

  void _onPointerSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    final ctx = _viewportKey.currentContext;
    final box = ctx?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final local = box.globalToLocal(e.position);
    if (HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed) {
      // Ctrl + Wheel → Zoom حول نشانگر (§9/§10)
      final step = e.scrollDelta.dy > 0 ? -0.10 : 0.10;
      _setZoomAt(c.zoom + step * c.zoom.clamp(0.4, 1.6), anchorLocal: local);
    } else if (HardwareKeyboard.instance.isShiftPressed) {
      _pan = Offset(_pan.dx - e.scrollDelta.dy, _pan.dy);
      setState(() {});
    } else {
      // Wheel → Scroll (Pan) — هرگز هم Scroll هم Zoom (§10)
      _pan = Offset(_pan.dx, _pan.dy - e.scrollDelta.dy);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        // فرمان‌های Viewport از Toolbar/Keyboard
        if (ctrl.viewportCmdSerial != _lastVpSerial) {
          _lastVpSerial = ctrl.viewportCmdSerial;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _applyViewportCmd(ctrl.viewportCmd);
          });
        }
        return Column(
          children: [
            // ── Zoom Toolbar ──
            Align(alignment: Alignment.centerLeft, child: _zoomBar(ctrl)),
            const SizedBox(height: 14),
            // ── Viewport (ثابت — Canvas داخلش حرکت می‌کند §11/§12) ──
            Expanded(
              child: LayoutBuilder(
                key: _viewportKey,
                builder: (context, cons) {
                  _viewport = Size(cons.maxWidth, cons.maxHeight);
                  if (!_fittedOnce && _viewport != Size.zero) {
                    _fittedOnce = true;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      _setZoomAt(_fitZoom);
                      _centerPan();
                    });
                  }
                  return ClipRect(
                    child: MouseRegion(
                      cursor: _cursor,
                      child: Listener(
                        behavior: HitTestBehavior.translucent,
                        onPointerDown: _onPointerDown,
                        onPointerMove: _onPointerMove,
                        onPointerUp: _onPointerUp,
                        onPointerCancel: _onPointerCancel,
                        onPointerSignal: _onPointerSignal,
                        child: Stack(
                          children: [
                            // لایهٔ رندر Canvas (منطقی) — RepaintBoundary (§37)
                            Positioned(
                              left: _pan.dx,
                              top: _pan.dy,
                              width: c.canvasSize.width * c.zoom,
                              height: c.canvasSize.height * c.zoom,
                              child: RepaintBoundary(
                                child: Transform.scale(
                                  scale: c.zoom,
                                  alignment: Alignment.topLeft,
                                  child: _CanvasLayers(
                                    controller: c,
                                    live: _live,
                                  ),
                                ),
                              ),
                            ),
                            // لایهٔ Interaction Overlay (Selection/Handles/Guides)
                            Positioned.fill(
                              child: RepaintBoundary(
                                child: AnimatedBuilder(
                                  animation: Listenable.merge([c, _live]),
                                  builder: (context, _) => CustomPaint(
                                    painter: _OverlayPainter(
                                      controller: c,
                                      live: _live.value,
                                      pan: _pan,
                                      zoom: c.zoom,
                                      marquee: _marquee,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            // ── Status Bar (§79) ──
            _statusBar(ctrl),
          ],
        );
      },
    );
  }

  Widget _statusBar(CertDesignerController c) {
    final sel = c.selected;
    return AnimatedBuilder(
      animation: Listenable.merge([c, _live]),
      builder: (context, _) {
        return Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            height: 22,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                Icon(
                  Icons.center_focus_strong_outlined,
                  size: 11,
                  color: _cOnSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  'X ${_hoverCanvas.dx.round()}  '
                  'Y ${_hoverCanvas.dy.round()}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: Color(0xFF6E7C91),
                  ),
                ),
                if (sel != null) ...[
                  const SizedBox(width: 14),
                  Text(
                    'SEL  x ${sel.x.round()}  y ${sel.y.round()}  '
                    'w ${sel.width.round()}  h ${sel.height.round()}',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      color: Color(0xFF6E7C91),
                    ),
                  ),
                ],
                const Spacer(),
                Text(
                  '${(c.zoom * 100).round()}%',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF6E7C91),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _zoomBar(CertDesignerController c) {
    Widget btn(
      IconData icon,
      String tip,
      VoidCallback onTap, {
      bool active = false,
      bool enabled = true,
    }) {
      return Tooltip(
        message: tip,
        child: Material(
          color: active ? _kPrimaryLight : _cCard,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              width: 40,
              height: 38,
              decoration: BoxDecoration(
                border: Border.all(color: _cOutline),
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 17,
                color: active ? _kPrimaryDark : _cOnSurface,
              ),
            ),
          ),
        ),
      );
    }

    Widget textBtn(String label, String tip, VoidCallback onTap) {
      return Tooltip(
        message: tip,
        child: Material(
          color: _cCard,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                border: Border.all(color: _cOutline),
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _cOnSurface,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 40,
      child: Row(
        textDirection: TextDirection.ltr,
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(
            Icons.remove_rounded,
            'کوچک‌نمایی (-10%)',
            () => _setZoomAt(c.zoom * 0.9),
          ),
          const SizedBox(width: 5),
          _ZoomDropdown(zoom: c.zoom, onSelect: (z) => _setZoomAt(z)),
          const SizedBox(width: 5),
          btn(
            Icons.add_rounded,
            'بزرگ‌نمایی (+10%)',
            () => _setZoomAt(c.zoom * 1.1),
          ),
          const SizedBox(width: 5),
          textBtn('100%', 'بزرگنمایی واقعی ۱۰۰٪', () => _setZoomAt(1.0)),
          const SizedBox(width: 5),
          textBtn('عرض کامل', 'تنظیم اندازه نمایش بر اساس عرض', () {
            _setZoomAt(_fitWidthZoom);
            _centerPan();
          }),
          const SizedBox(width: 5),
          btn(Icons.fit_screen_rounded, 'جا دادن در صفحه', () {
            _setZoomAt(_fitZoom);
            _centerPan();
          }),
          const SizedBox(width: 5),
          btn(Icons.pan_tool_rounded, 'جابه‌جایی صفحه (دست)', () {
            c.setHandMode(!c.handMode);
          }, active: c.handMode),
          const SizedBox(width: 5),
          btn(
            Icons.grid_4x4_rounded,
            'نمایش خطوط راهنما',
            c.toggleGrid,
            active: c.showGrid,
          ),
          const SizedBox(width: 5),
          btn(
            Icons.grid_on_rounded,
            'چسبیدن به خطوط راهنما',
            c.toggleSnap,
            active: c.snapEnabled,
          ),
          const SizedBox(width: 5),
          btn(
            widget.fullscreen
                ? Icons.fullscreen_exit_rounded
                : Icons.fullscreen_rounded,
            'تمام‌صفحه',
            widget.onToggleFullscreen,
            active: widget.fullscreen,
          ),
        ],
      ),
    );
  }
}

/// Dropdown مقدار Zoom (25% ... 300%)
class _ZoomDropdown extends StatelessWidget {
  final double zoom;
  final ValueChanged<double> onSelect;

  const _ZoomDropdown({required this.zoom, required this.onSelect});

  static const List<double> _kZooms = [
    0.25,
    0.50,
    0.75,
    1.0,
    1.25,
    1.50,
    2.0,
    3.0,
  ];

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _cCard,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: () async {
          final rb = context.findRenderObject() as RenderBox;
          final tl = rb.localToGlobal(Offset.zero);
          final picked = await showMenu<double>(
            context: context,
            color: _cCard,
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            position: RelativeRect.fromLTRB(
              tl.dx,
              tl.dy + rb.size.height + 4,
              tl.dx + rb.size.width,
              0,
            ),
            items: [
              for (final z in _kZooms)
                PopupMenuItem(
                  value: z,
                  height: 34,
                  child: Text(
                    '${(z * 100).round()}%',
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _cOnSurface,
                    ),
                  ),
                ),
            ],
          );
          if (picked != null) onSelect(picked);
        },
        borderRadius: BorderRadius.circular(6),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border.all(color: _cOutline),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${(zoom * 100).round()}%',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _cOnSurface,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 15,
                color: _cOnSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ④ CANVAS — پس‌زمینه + عناصر + Selection + Guides
// ============================================================

/// لایهٔ رندر Canvas (منطقی) — بدون هیچ Gesture؛ Interaction بیرون از اینجا
/// است. فقط به controller + سیگنال زندهٔ Gesture واکنش نشان می‌دهد.
class _CanvasLayers extends StatelessWidget {
  final CertDesignerController controller;
  final ValueNotifier<int> live;
  const _CanvasLayers({required this.controller, required this.live});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return AnimatedBuilder(
      animation: Listenable.merge([c, live]),
      builder: (context, _) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              top: 0,
              width: c.cw,
              height: c.ch,
              child: Container(
                decoration: BoxDecoration(
                  color: _cCard,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0x0F142846),
                      offset: const Offset(0, 2),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: ClipRect(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // ── پس‌زمینه: تصویر واقعی قالب یا نقاشی برداری ──
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _CertificateBgPainter(size: c.canvasSize),
                        ),
                      ),
                      if (c.backgroundUrl != null &&
                          c.backgroundUrl!.isNotEmpty)
                        Positioned.fill(
                          child: CachedNetImage(
                            MediaUrl.resolve(c.backgroundUrl) ?? '',
                            fit: BoxFit.fill,
                            cacheWidth: (c.canvasSize.width * 2).round(),
                            gaplessPlayback: true,
                            errorBuilder: (ctx, err, st) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                      // ── Grid (صرفاً راهنمای Editor) ──
                      if (c.showGrid)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _GridPainter(
                                cell: CertDesignerController.gridSize,
                                color: _kSelection.withValues(alpha: .10),
                              ),
                            ),
                          ),
                        ),
                      // ── عناصر — فقط رندر (§Interaction جدا) ──
                      for (final e in c.sortedElements)
                        if (e.visible) _ElementPaint(element: e, controller: c),
                    ],
                  ),
                ),
              ),
            ),
            // ── Empty State ──
            if (c.elements.isEmpty)
              Positioned.fill(
                child: Center(
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 26,
                        vertical: 22,
                      ),
                      decoration: BoxDecoration(
                        color: _cCard.withValues(alpha: .93),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _cOutline),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.add_rounded,
                            size: 34,
                            color: _cOnSurfaceVariant.withValues(alpha: .5),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'قالب شما هنوز عنصری ندارد',
                            style: TextStyle(
                              fontFamily: _kFont,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: _cOnSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'با نوار ابزار سمت چپ یا تب فیلدها اضافه کنید',
                            style: TextStyle(
                              fontFamily: _kFont,
                              fontSize: 11,
                              color: _cOnSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Overlay مستقل Interaction (§14): کادر Selection (حتی چرخیده)، هندل‌ها،
/// هندل Rotate، چیپ نام، Guides و Marquee — همه نقاشی‌شده؛ هیچ Layout Shift
/// ایجاد نمی‌کند و Pointer را نمی‌گیرد (§13/§16).
class _OverlayPainter extends CustomPainter {
  _OverlayPainter({
    required this.controller,
    required this.live,
    required this.pan,
    required this.zoom,
    required this.marquee,
  });

  final CertDesignerController controller;
  final int live;
  final Offset pan;
  final double zoom;
  final Rect? marquee;

  Offset _toViewport(Offset p) => p * zoom + pan;

  @override
  void paint(Canvas canvas, Size size) {
    final c = controller;
    final selected = c.elements
        .where((e) => e.visible && c.selectedIds.contains(e.id))
        .toList();

    // باکس گروهی (Multi) — §15
    if (selected.length > 1) {
      Rect? bbox;
      for (final e in selected) {
        final corners = [
          _toViewport(Offset(e.x, e.y)),
          _toViewport(Offset(e.x + e.width, e.y)),
          _toViewport(Offset(e.x + e.width, e.y + e.height)),
          _toViewport(Offset(e.x, e.y + e.height)),
        ];
        for (final pt in corners) {
          bbox = bbox == null
              ? Rect.fromLTWH(pt.dx, pt.dy, 0, 0)
              : bbox.expandToInclude(Rect.fromLTWH(pt.dx, pt.dy, 0, 0));
        }
      }
      if (bbox != null && !bbox.isEmpty) {
        final g = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = _kSelection.withValues(alpha: .55);
        canvas.drawRect(bbox.inflate(4 / zoom.clamp(0.5, 2)), g);
      }
    }

    for (final e in selected) {
      _paintElementBox(canvas, e);
    }

    // Guides (§33) — فقط هنگام Interaction
    final gp = Paint()
      ..color = _kSelection.withValues(alpha: .45)
      ..strokeWidth = 1.2;
    for (final v in c.vGuides) {
      final x = _toViewport(Offset(v, 0)).dx;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gp);
    }
    for (final h in c.hGuides) {
      final y = _toViewport(Offset(0, h)).dy;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gp);
    }

    // Marquee
    if (marquee != null) {
      final a = _toViewport(marquee!.topLeft);
      final b = _toViewport(marquee!.bottomRight);
      final r = Rect.fromPoints(a, b);
      canvas.drawRect(
        r,
        Paint()
          ..color = _kSelection.withValues(alpha: .9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      canvas.drawRect(
        r,
        Paint()
          ..color = _kSelection.withValues(alpha: .10)
          ..style = PaintingStyle.fill,
      );
    }
  }

  void _paintElementBox(Canvas canvas, CertElement e) {
    final center = _toViewport(Offset(e.x + e.width / 2, e.y + e.height / 2));
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(e.rotation * math.pi / 180);
    canvas.translate(-center.dx, -center.dy);
    final box = Rect.fromLTWH(
      center.dx - e.width * zoom / 2,
      center.dy - e.height * zoom / 2,
      e.width * zoom,
      e.height * zoom,
    );
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = e.locked ? _kWarnFg.withValues(alpha: .85) : _kSelection;
    canvas.drawRect(box, border);

    // هندل‌ها (visual) — Hit Test در Listener و در فضای صفحه است (§17)
    if (!e.locked) {
      const hv = 8.0;
      final hp = Paint()..color = Colors.white;
      final hs = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _kSelection;
      final localPts = <Offset>[
        Offset(box.left, box.top),
        Offset(box.center.dx, box.top),
        Offset(box.right, box.top),
        Offset(box.left, box.center.dy),
        Offset(box.right, box.center.dy),
        Offset(box.left, box.bottom),
        Offset(box.center.dx, box.bottom),
        Offset(box.right, box.bottom),
      ];
      // هندل‌ها در فضای چرخ‌خورده نقاشی می‌شوند (بدون apply چرخش اینجا
      // چون canvas.save/rotate فعال است)
      for (final p in localPts) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: p, width: hv, height: hv),
            const Radius.circular(2),
          ),
          hp,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: p, width: hv, height: hv),
            const Radius.circular(2),
          ),
          hs,
        );
      }
      // دسته + دایره Rotate
      final stem = Paint()
        ..color = _kSelection
        ..strokeWidth = 1.6;
      canvas.drawLine(
        Offset(box.center.dx, box.top),
        Offset(box.center.dx, box.top - 22),
        stem,
      );
      final rc = Offset(box.center.dx, box.top - 30);
      canvas.drawCircle(rc, 9, hp);
      canvas.drawCircle(rc, 9, hs);
      final iconTp = TextPainter(
        text: TextSpan(
          text: '\u21bb', // ↻
          style: TextStyle(
            color: _kSelection,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      iconTp.paint(canvas, rc - Offset(iconTp.width / 2, iconTp.height / 2));
    }

    // چیپ نام/نوع بالای عنصر انتخابی (§65 — نقاشی، نه Widget)
    final label = (e.name.isEmpty ? e.kindLabel : e.name);
    final chip = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.rtl,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 200);
    final chipRect = Rect.fromLTWH(
      box.right - chip.width - 12,
      box.top - 34,
      chip.width + 12,
      17,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(chipRect, const Radius.circular(4)),
      Paint()..color = _kSelection,
    );
    chip.paint(canvas, chipRect.centerLeft - Offset(0, chip.height / 2));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter old) =>
      old.live != live ||
      old.pan != pan ||
      old.zoom != zoom ||
      old.marquee != marquee ||
      !identical(old.controller, controller) ||
      old.controller.selectedIds.length != controller.selectedIds.length ||
      !old.controller.selectedIds.containsAll(controller.selectedIds);
}

// ── Grid Painter (راهنمای Editor) ────────────────────────────
class _GridPainter extends CustomPainter {
  const _GridPainter({required this.cell, required this.color});
  final double cell;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 0.7;
    for (var x = cell; x < size.width; x += cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (var y = cell; y < size.height; y += cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter old) =>
      old.cell != cell || old.color != color;
}

// ── یک عنصر روی Canvas ──────────────────────────────────────

IconData _kindIcon(CertKind kind) {
  switch (kind) {
    case CertKind.image:
      return Icons.image_outlined;
    case CertKind.qrCode:
      return Icons.qr_code_2_rounded;
    case CertKind.dynamicText:
      return Icons.data_object_rounded;
    case CertKind.text:
      return Icons.title_rounded;
  }
}

/// جعبه پیش‌نمایش کد QR (روی Canvas و Preview) — نمونه واقعی از qr_flutter،
/// محتوای نهایی هنگام صدور توسط Backend روی verification_code ساخته می‌شود.
class _QrPreviewBox extends StatelessWidget {
  final CertElement element;
  const _QrPreviewBox({required this.element});

  @override
  Widget build(BuildContext context) {
    const sample = 'https://example.org/course/certificates/verify/SAMPLE/';
    return Container(
      width: element.width,
      height: element.height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: const Color(0xFFD8DEE9)),
      ),
      alignment: Alignment.center,
      child: element.width < 24 || element.height < 24
          ? const Icon(Icons.qr_code_2_rounded, size: 14)
          : SizedBox(
              width: element.width,
              height: element.height,
              child: QrImageView(
                data: sample,
                version: QrVersions.auto,
                size: math.min(element.width, element.height),
                padding: EdgeInsets.all(element.width > 90 ? 6.0 : 3.0),
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Color(0xFF0B3B2E),
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Color(0xFF0B3B2E),
                ),
              ),
            ),
    );
  }
}

class _ElementPaint extends StatelessWidget {
  final CertElement element;
  final CertDesignerController controller;

  const _ElementPaint({required this.element, required this.controller});

  /// محتوای بصری Element بر اساس نوع
  Widget _content() {
    final e = element;
    switch (e.kind) {
      case CertKind.image:
        return _imageContent();
      case CertKind.qrCode:
        return Opacity(
          opacity: e.opacity.clamp(0.05, 1),
          child: _QrPreviewBox(element: e),
        );
      case CertKind.text:
      case CertKind.dynamicText:
        return _textContent();
    }
  }

  Widget _imageContent() {
    final e = element;
    final Widget img;
    if (e.imageData != null && e.imageData!.isNotEmpty) {
      img = Image.memory(
        base64Decode(e.imageData!),
        fit: BoxFit.fill,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (ctx, err, st) => _brokenImage(),
      );
    } else if (e.imageUrl != null && e.imageUrl!.isNotEmpty) {
      img = CachedNetImage(
        MediaUrl.resolve(e.imageUrl) ?? '',
        fit: BoxFit.fill,
        gaplessPlayback: true,
        cacheWidth: math.max(64, (e.width * 2).round()),
        errorBuilder: (ctx, err, st) => _brokenImage(),
      );
    } else {
      img = _brokenImage();
    }
    return Opacity(
      opacity: e.opacity.clamp(0.05, 1),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: SizedBox(width: e.width, height: e.height, child: img),
      ),
    );
  }

  Widget _brokenImage() {
    return Container(
      color: _kInfoBg,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        size: 22,
        color: _cOnSurfaceVariant.withValues(alpha: .6),
      ),
    );
  }

  Widget _textContent() {
    final e = element;
    final content = e.content;
    final hAlign = switch (e.textAlign) {
      'right' => TextAlign.right,
      'left' => TextAlign.left,
      _ => TextAlign.center,
    };
    final vAlign = switch (e.vAlign) {
      'top' => Alignment.topCenter,
      'bottom' => Alignment.bottomCenter,
      _ => Alignment.center,
    };
    final def = e.kind == CertKind.dynamicText
        ? controller.fields.firstWhereOrNull((f) => f.key == e.dynamicField)
        : null;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Align(
          alignment: vAlign,
          child: SizedBox(
            width: double.infinity,
            child: Opacity(
              opacity: e.opacity.clamp(0.05, 1),
              child: Text(
                toPersianDigits(content),
                textAlign: hAlign,
                softWrap: true,
                textDirection: detectTextDirection(content),
                style: TextStyle(
                  fontFamily: e.fontFamily,
                  fontFamilyFallback: _kFontFallback,
                  fontSize: e.fontSize,
                  color: e.color,
                  fontWeight: e.bold ? FontWeight.w700 : FontWeight.w400,
                  fontStyle: e.italic ? FontStyle.italic : FontStyle.normal,
                  decoration: e.underline
                      ? TextDecoration.underline
                      : (e.strike ? TextDecoration.lineThrough : null),
                  height: e.lineHeight,
                  letterSpacing: e.letterSpacing,
                ),
              ),
            ),
          ),
        ),
        // برچسب فیلد پویا — مشخص می‌کند Element به چه داده‌ای وصل است
        if (def != null)
          PositionedDirectional(
            top: -16,
            start: 0,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: _kPurpleBg,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.data_object_rounded, size: 9, color: _kPurpleFg),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        def.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: _kPurpleFg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = element;
    // فقط رندر — هیچ GestureDetector اینجا نیست؛ Interaction کامل در
    // _WorkspaceState (Listener مرکزی + ماشین حالت) انجام می‌شود.
    return Positioned(
      left: e.x,
      top: e.y,
      width: e.width,
      height: e.height,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: Transform.rotate(
            angle: e.rotation * math.pi / 180,
            alignment: Alignment.center,
            child: _content(),
          ),
        ),
      ),
    );
  }
}

class _PropertiesPanel extends StatefulWidget {
  final CertDesignerController controller;
  const _PropertiesPanel({required this.controller});

  @override
  State<_PropertiesPanel> createState() => _PropertiesPanelState();
}

class _PropertiesPanelState extends State<_PropertiesPanel> {
  String? _trackedId;
  bool _dynamicTab = false;
  bool _advancedOpen = false;
  late TextEditingController _contentCtrl;
  late TextEditingController _hexCtrl;
  late TextEditingController _tplNameCtrl;
  late TextEditingController _tplDescCtrl;
  late TextEditingController _elNameCtrl;
  final FocusNode _contentFocus = FocusNode();
  int _lastEditSerial = 0;
  bool _hexInvalid = false;

  @override
  void initState() {
    super.initState();
    _contentCtrl = TextEditingController();
    _hexCtrl = TextEditingController();
    _elNameCtrl = TextEditingController();
    _tplNameCtrl = TextEditingController(text: widget.controller.templateName);
    _tplDescCtrl = TextEditingController(text: widget.controller.description);
    _syncForSelection();
  }

  @override
  void dispose() {
    _contentCtrl.dispose();
    _hexCtrl.dispose();
    _tplNameCtrl.dispose();
    _tplDescCtrl.dispose();
    _elNameCtrl.dispose();
    _contentFocus.dispose();
    super.dispose();
  }

  void _syncForSelection() {
    final el = widget.controller.selected;
    final changed = _trackedId != el?.id;
    _trackedId = el?.id;
    _dynamicTab = el?.dynamicField != null;
    if (changed) _advancedOpen = false;
    // هرگز متنِ در حال تایپ را پاک نکن — فقط هنگام تغییر انتخاب یا خالی بودن
    if (changed || _contentCtrl.text.isEmpty) {
      _contentCtrl.text = el?.content ?? '';
    }
    if (changed || _elNameCtrl.text.isEmpty) {
      _elNameCtrl.text = el?.name ?? '';
    }
    _hexCtrl.text = el == null ? '' : _colorToHex(el.color);
    _hexInvalid = false;
    if (el == null) {
      if (changed || _tplNameCtrl.text.isEmpty) {
        _tplNameCtrl.text = widget.controller.templateName;
      }
      if (changed || _tplDescCtrl.text.isEmpty) {
        _tplDescCtrl.text = widget.controller.description;
      }
    }
  }

  // ── انتخاب تصویر Background (ImagePicker — دسکتاپ: File Picker) ──
  Future<void> _pickBackground() async {
    final c = widget.controller;
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked != null) c.setPendingBackground(picked);
    } catch (e) {
      c.onToast?.call('خطا در انتخاب تصویر پس‌زمینه', error: true);
    }
  }

  Future<void> _confirmRemoveBackground() async {
    final c = widget.controller;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: _cCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: Text(
            'حذف پس‌زمینه',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _cOnSurface,
            ),
          ),
          content: Text(
            'تصویر پس‌زمینهٔ قالب با ذخیره بعدی حذف می‌شود.',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 13,
              color: _cOnSurfaceVariant,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                'انصراف',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  color: _cOnSurfaceVariant,
                ),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _kDanger),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                'حذف',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (ok == true) c.requestRemoveBackground();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final el = c.selected;
        // Double-click روی عنصر → فوکوس خودکار فیلد محتوا (§50)
        if (c.textEditSerial != _lastEditSerial) {
          _lastEditSerial = c.textEditSerial;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _contentFocus.hasFocus == false) {
              _contentFocus.requestFocus();
            }
          });
        }
        // فقط تغییر «عنصر» استپ بازنویسی می‌کند؛ تغییر تب پنل نباید
        // مقادیر در حال تایپ را پاک کند (رفع پرش/پرشِ متن تایپ‌شده)
        final jumpKey = '${el?.id ?? 'tpl'}|${c.panelTab}';
        if (jumpKey != _panelJumpKey) {
          final selectionChanged = el?.id != _trackedId;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _panelJumpKey = jumpKey;
            if (selectionChanged || c.panelTab == 0) {
              _syncForSelection();
            }
            setState(() {});
          });
        }
        return SizedBox(
          width: 318,
          child: Container(
            decoration: BoxDecoration(
              color: _cCard,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: _cOutlineLow),
            ),
            child: Column(
              children: [
                _PanelTabBar(controller: c),
                Expanded(
                  child: switch (c.panelTab) {
                    1 => _layersTab(c),
                    2 => _fieldsTab(c),
                    // بدون PageStorageKey ثابت — ExpansionTile مقدار bool می‌نویسد
                    // و اگر اسلات اسکرول همان کلید را داشته باشد، TextField با
                    // TypeError: bool ↛ double? می‌ترکد.
                    _ => SingleChildScrollView(
                      padding: const EdgeInsets.all(14),
                      child: el == null ? _templatePanel(c) : _panelBody(c, el),
                    ),
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _panelJumpKey = '';

  // ── تب Layers (پنل دائمی §13) ────────────────────────────────
  Widget _layersTab(CertDesignerController c) {
    final layers = [...c.elements]
      ..sort((a, b) {
        final z = b.zIndex.compareTo(a.zIndex);
        return z != 0 ? z : b.id.compareTo(a.id);
      });
    if (layers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.layers_clear_outlined,
                size: 30,
                color: _cOnSurfaceVariant.withValues(alpha: .5),
              ),
              const SizedBox(height: 10),
              Text(
                'هنوز عنصری برای نمایش لایه‌ها نیست',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 11.5,
                  color: _cOnSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
      itemCount: layers.length,
      onReorderItem: c.reorderLayers,
      proxyDecorator: (child, index, anim) => AnimatedBuilder(
        animation: anim,
        builder: (context, _) => Material(
          color: _kPrimaryLight,
          borderRadius: BorderRadius.circular(8),
          elevation: 2,
          child: child,
        ),
      ),
      itemBuilder: (context, i) {
        final e = layers[i];
        final isSel = c.selectedIds.contains(e.id);
        return Container(
          key: ValueKey(e.id),
          margin: const EdgeInsets.symmetric(vertical: 2),
          child: Material(
            color: isSel ? _kPrimaryLight : _cCard,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => c.select(e.id),
              onSecondaryTapDown: (d) =>
                  c.showContextMenu(context, e, d.globalPosition),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Row(
                  children: [
                    ReorderableDragStartListener(
                      index: i,
                      child: Icon(
                        Icons.drag_indicator,
                        size: 15,
                        color: _cOnSurfaceVariant.withValues(alpha: .7),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      _kindIcon(e.kind),
                      size: 14,
                      color: e.kind == CertKind.dynamicText
                          ? _kPurpleFg
                          : _cOnSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.name.isEmpty ? e.kindLabel : e.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: _kFont,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _cOnSurface,
                            ),
                          ),
                          Text(
                            e.kindLabel,
                            style: TextStyle(
                              fontFamily: _kFont,
                              fontSize: 9,
                              color: _cOnSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (e.locked)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Icon(
                          Icons.lock_rounded,
                          size: 13,
                          color: _kWarnFg,
                        ),
                      ),
                    IconButton(
                      tooltip: e.visible ? 'مخفی کردن' : 'نمایش',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        e.visible
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_rounded,
                        size: 15,
                        color: _cOnSurfaceVariant,
                      ),
                      onPressed: () => c.toggleVisible(e.id),
                    ),
                    IconButton(
                      tooltip: e.locked ? 'باز کردن قفل' : 'قفل کردن',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        e.locked ? Icons.lock_open_rounded : Icons.lock_rounded,
                        size: 15,
                        color: e.locked ? _kWarnFg : _cOnSurfaceVariant,
                      ),
                      onPressed: () => c.toggleLock(e.id),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ── تب Dynamic Fields (§15/§16) ─────────────────────────────
  Widget _fieldsTab(CertDesignerController c) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      children: [
        Text(
          'این موارد هنگام صدور گواهینامه به‌صورت خودکار با اطلاعات واقعی '
          '(مثل نام فرد و عنوان دوره) پر می‌شوند. روی هر کدام بزنید تا به گواهینامه اضافه شود.',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 10.5,
            height: 1.8,
            color: _cOnSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        for (final f in c.fields) _fieldRow(c, f),
        if (c.fields.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _cSurfaceLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              c.connected
                  ? 'فیلدی تعریف نشده — با دکمه زیر فیلدهای پیش‌فرض را بسازید.'
                  : 'در حالت محلی، فیلدهای پیش‌فرض ویزه‌لیست فعال‌اند.',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 11,
                height: 1.8,
                color: _cOnSurfaceVariant,
              ),
            ),
          ),
        if (c.connected && c.fields.isEmpty) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => c.seedDefaultFieldsNow(),
            icon: Icon(
              Icons.playlist_add_rounded,
              size: 15,
              color: _kPrimaryDark,
            ),
            label: Text(
              'افزودن فیلدهای پیش‌فرض',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: _kActiveBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
        if (c.connected) ...[
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => _showCreateFieldDialog(c),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: Text(
              'ایجاد فیلد جدید',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: _kPrimary,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _fieldRow(CertDesignerController c, CertFieldDef f) {
    final usage = c.elements.where((e) => e.dynamicField == f.key).length;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _cSurfaceLow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _cOutlineLow),
      ),
      child: Row(
        children: [
          Icon(Icons.data_object_rounded, size: 14, color: _kPurpleFg),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  f.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _cOnSurface,
                  ),
                ),
                Text(
                  '{{${f.key}}}'
                  '${f.isCustom ? ' · ثابت: ${f.defaultValue}' : ''}',
                  textDirection: TextDirection.ltr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9.5,
                    color: Color(0xFF6E7C91),
                  ),
                ),
              ],
            ),
          ),
          if (usage > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _kPurpleBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$usage روی لوح',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: _kPurpleFg,
                ),
              ),
            ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'افزودن به گواهینامه',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.add_box_outlined, size: 16, color: _kPrimaryDark),
            onPressed: () => c.addDynamicElement(f),
          ),
        ],
      ),
    );
  }

  /// افزودن فیلد پویا — با همان دیالوگ استاندارد پروژه
  Future<void> _showCreateFieldDialog(CertDesignerController c) async {
    final key = await showDynamicFieldSelectDialog(context);
    if (key == null || !mounted) return;
    await c.addDynamicFieldFromDialogKey(key);
  }

  // ── تنظیمات قالب (بدون انتخاب عنصر) ──────────────────────────
  Widget _templatePanel(CertDesignerController c) {
    final sizeLabel =
        '${c.apiWidth}×${c.apiHeight} pt (${c.orientation == 'portrait' ? 'عمودی A4' : 'افقی A4'})';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.tune_rounded, size: 16, color: _kPrimaryDark),
            const SizedBox(width: 7),
            Text(
              'تنظیمات قالب',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _cOnSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _label('نام قالب'),
        const SizedBox(height: 6),
        TextField(
          controller: _tplNameCtrl,
          maxLength: 190,
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 13,
            color: _cOnSurface,
          ),
          decoration: _inputDecoration().copyWith(counterText: ''),
          onChanged: (v) => c.setTemplateName(v),
        ),
        const SizedBox(height: 12),
        _label('توضیحات قالب'),
        const SizedBox(height: 6),
        TextField(
          controller: _tplDescCtrl,
          maxLines: 2,
          maxLength: 500,
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 12.5,
            color: _cOnSurface,
          ),
          decoration: _inputDecoration().copyWith(counterText: ''),
          onChanged: (v) => c.setDescription(v),
        ),
        const SizedBox(height: 14),
        _label('جهت صفحه (Orientation)'),
        const SizedBox(height: 6),
        Row(
          children: [
            _orientBtn(
              'عمودی — Portrait',
              Icons.smartphone_rounded,
              c.orientation == 'portrait',
              () => c.setOrientation('portrait'),
            ),
            const SizedBox(width: 8),
            _orientBtn(
              'افقی — Landscape',
              Icons.landscape_rounded,
              c.orientation == 'landscape',
              () => c.setOrientation('landscape'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'ابعاد خروجی: $sizeLabel — نسبت A4 در بک‌اند اعتبارسنجی می‌شود',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 10,
            color: _cOnSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        _divider(),
        const SizedBox(height: 12),
        // ── Background ──
        Text(
          'پس‌زمینه قالب',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _cOnSurface,
          ),
        ),
        const SizedBox(height: 10),
        _backgroundBlock(c),
        const SizedBox(height: 8),
        Text(
          'تصویر باید نسبت دقیق A4 داشته باشد (۲۱۰×۲۹۷ یا ۲۹۷×۲۱۰ با تلورانس ۲٪)؛ '
          'لوگو، امضا و QR را داخل همین تصویر لوح قرار دهید — بک‌اند کل طرح را '
          'به‌صورت یک Background رندر می‌کند.',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 9.5,
            height: 1.9,
            color: _cOnSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        _divider(),
        const SizedBox(height: 12),
        // ── وضعیت ──
        Text(
          'وضعیت',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _cOnSurface,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text(
              'وضعیت قالب:',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 11.5,
                color: _cOnSurfaceVariant,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: c.isTemplateActive ? _kSuccessBg : _kWarnBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                c.connected ? c.templateStatusLabel : 'محلی',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: c.isTemplateActive ? _kPrimaryDark : _kWarnFg,
                ),
              ),
            ),
            if (c.templateIsDefault) ...[
              const SizedBox(width: 6),
              Icon(Icons.star_rounded, size: 14, color: _kWarnFg),
            ],
          ],
        ),
        if (c.connected) ...[
          const SizedBox(height: 6),
          // فعال/غیرفعال + پیش‌فرض — API واقعی (§23)
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.trailing,
            title: Text(
              'فعال (در صدور استفاده شود)',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _cOnSurface,
              ),
            ),
            activeThumbColor: _kPrimary,
            value: c.isTemplateActive,
            onChanged: (_) => c.toggleActive(),
          ),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.trailing,
            title: Text(
              'قالب پیش‌فرض',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _cOnSurface,
              ),
            ),
            activeThumbColor: _kPrimary,
            value: c.templateIsDefault,
            onChanged: (v) => c.setDefaultTemplate(v),
          ),
        ],
        const SizedBox(height: 14),
        _divider(),
        const SizedBox(height: 12),
        // ── فیلدهای پویا (از API) ──
        Row(
          children: [
            Text(
              'اطلاعات خودکار',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _cOnSurface,
              ),
            ),
            const Spacer(),
            Text(
              '${c.fields.length}',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _cOnSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final f in c.fields)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _kPurpleBg,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  f.label,
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: _kPurpleFg,
                  ),
                ),
              ),
          ],
        ),
        if (c.connected && c.fields.isEmpty) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => c.seedDefaultFieldsNow(),
            icon: Icon(
              Icons.playlist_add_rounded,
              size: 15,
              color: _kPrimaryDark,
            ),
            label: Text(
              'افزودن فیلدهای پیش‌فرض',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: _kActiveBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          'برای ویرایش، روی یکی از نوشته‌ها یا تصاویر گواهینامه کلیک کنید. '
          'پس از اتمام، دکمه «ذخیره تغییرات» را بزنید.',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 10.5,
            height: 1.8,
            color: _cOnSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _orientBtn(
    String label,
    IconData icon,
    bool active,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          height: 38,
          decoration: BoxDecoration(
            color: active ? _kPrimaryLight : _cCard,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: active ? _kActiveBorder : _cOutline),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: active ? _kActiveFg : _cOnSurfaceVariant,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 10.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? _kActiveFg : _cOnSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _backgroundBlock(CertDesignerController c) {
    final url = c.backgroundUrl;
    final hasBg = url != null && url.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _cSurfaceLow,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: _cOutline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Thumbnail نسبت درست
              Container(
                width: 56,
                height: c.orientation == 'portrait' ? 79 : 56,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: _cOutline),
                ),
                child: hasBg
                    ? CachedNetImage(
                        MediaUrl.resolve(url) ?? '',
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (ctx, e, s) =>
                            const Icon(Icons.broken_image_outlined, size: 18),
                      )
                    : CustomPaint(
                        painter: _CertificateBgPainter(size: c.canvasSize),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasBg
                          ? 'تصویر پس‌زمینه متصل است'
                          : 'بدون تصویر — طرح برداری پیش‌فرض',
                      style: TextStyle(
                        fontFamily: _kFont,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: _cOnSurface,
                      ),
                    ),
                    if (c.pendingBackground != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'فایل جدید آمادهٔ آپلود — با ذخیره اعمال می‌شود',
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: _kWarnFg,
                        ),
                      ),
                    ] else if (c.removeBackgroundRequested) ...[
                      const SizedBox(height: 4),
                      Text(
                        'حذف پس‌زمینه در ذخیره بعدی ثبت شده',
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: _kDanger,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _pickBackground,
                  icon: Icon(
                    hasBg ? Icons.refresh_rounded : Icons.upload_rounded,
                    size: 15,
                  ),
                  label: Text(
                    hasBg ? 'تغییر تصویر' : 'بارگذاری تصویر',
                    style: TextStyle(
                      fontFamily: _kFont,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _kPrimary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 34),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                ),
              ),
              if (hasBg || c.pendingBackground != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'حذف پس‌زمینه',
                  onPressed: _confirmRemoveBackground,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: _kDanger,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ── بدنه پنل ────────────────────────────────────────────────
  Widget _panelBody(CertDesignerController c, CertElement el) {
    final isDynamic = el.dynamicField != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Header ──
        Row(
          children: [
            Text(
              'ویرایش این مورد',
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _cOnSurface,
              ),
            ),
            const Spacer(),
            Tooltip(
              message: 'کپی از این مورد',
              child: InkWell(
                onTap: c.duplicateSelection,
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: _kBlueBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(Icons.copy_rounded, size: 15, color: _kBlueFg),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Tooltip(
              message: 'حذف',
              child: InkWell(
                onTap: () => certConfirmDeleteSelection(context, c),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: _kDangerLight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    size: 16,
                    color: _kDanger,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'می‌توانید این مورد را روی گواهینامه بکشید تا جابه‌جا شود.',
          style: TextStyle(
            fontFamily: _kFont,
            fontSize: 10.5,
            height: 1.6,
            color: _cOnSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        // ── ترتیب نمایش (ساده) ──
        Row(
          children: [
            Expanded(
              child: _miniBtn(
                c,
                Icons.vertical_align_top_rounded,
                'بیاور جلو',
                c.bringToFront,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _miniBtn(
                c,
                Icons.keyboard_arrow_up_rounded,
                'یک پله جلو',
                c.bringForward,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _miniBtn(
                c,
                Icons.keyboard_arrow_down_rounded,
                'یک پله عقب',
                c.sendBackward,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _miniBtn(
                c,
                Icons.vertical_align_bottom_rounded,
                'ببر عقب',
                c.sendToBack,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // ── نام عنصر + Visibility/Lock (§13/§14) ──
        _nameRow(c, el),
        const SizedBox(height: 10),
        // ── Align / Distribute (§10) ──
        _alignRow(c),
        const SizedBox(height: 12),
        if (el.isImage)
          ..._imageProps(c, el)
        else if (el.isQr)
          ..._qrProps(c, el)
        else ...[
          _tabs(isDynamic),
          const SizedBox(height: 14),
          if (_dynamicTab)
            _dynamicTabBody(c, el)
          else ...[
            _label('متن'),
            const SizedBox(height: 6),
            TextField(
              controller: _contentCtrl,
              focusNode: _contentFocus,
              maxLines: 3,
              style: TextStyle(
                fontFamily: _kFont,
                fontSize: 13,
                color: _cOnSurface,
              ),
              decoration: _inputDecoration().copyWith(
                hintText: 'متن را اینجا بنویسید…',
              ),
              onChanged: (v) =>
                  c.updateElement(el.id, (e) => e.content = v, burst: true),
            ),
            const SizedBox(height: 14),
            // ── Font / Size ──
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('قلم'),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        key: ValueKey('font_${el.id}_${el.fontFamily}'),
                        initialValue: kFontOptions.contains(el.fontFamily)
                            ? el.fontFamily
                            : kFontOptions.first,
                        items: [
                          for (final f in kFontOptions)
                            DropdownMenuItem(
                              value: f,
                              child: Text(
                                f,
                                style: TextStyle(
                                  fontFamily:
                                      (f == 'Nastaliq' || f == 'نستعلیق')
                                      ? 'Nastaliq'
                                      : _kFont,
                                  fontFamilyFallback: _kFontFallback,
                                  fontSize:
                                      (f == 'Nastaliq' || f == 'نستعلیق')
                                      ? 15
                                      : 12,
                                  height:
                                      (f == 'Nastaliq' || f == 'نستعلیق')
                                      ? 1.7
                                      : null,
                                  color: _cOnSurface,
                                ),
                              ),
                            ),
                        ],
                        isDense: true,
                        menuMaxHeight: 300,
                        decoration: _inputDecoration(),
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 12.5,
                          color: _cOnSurface,
                        ),
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 14,
                          color: _cOnSurfaceVariant,
                        ),
                        isExpanded: true,
                        dropdownColor: _cCard,
                        borderRadius: BorderRadius.circular(8),
                        onChanged: (v) {
                          if (v == null) return;
                          c.updateElement(el.id, (e) => e.fontFamily = v);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('اندازه نوشته'),
                      const SizedBox(height: 6),
                      _NumField(
                        value: el.fontSize,
                        min: 8,
                        max: 120,
                        onChanged: (v) => c.updateElement(
                          el.id,
                          (e) => e.fontSize = v,
                          burst: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // ── استایل فونت ──
            _label('ظاهر نوشته'),
            const SizedBox(height: 6),
            Row(
              children: [
                _styleBtn(
                  el,
                  Icons.format_italic_rounded,
                  'کج',
                  el.italic,
                  (v) => c.updateElement(el.id, (e) => e.italic = v),
                ),
                const SizedBox(width: 6),
                _styleBtn(
                  el,
                  Icons.format_bold_rounded,
                  'پررنگ',
                  el.bold,
                  (v) => c.updateElement(el.id, (e) => e.bold = v),
                ),
                const SizedBox(width: 6),
                _styleBtn(
                  el,
                  Icons.format_underline_rounded,
                  'زیرخط',
                  el.underline,
                  (v) => c.updateElement(el.id, (e) => e.underline = v),
                ),
                const SizedBox(width: 6),
                _styleBtn(
                  el,
                  Icons.strikethrough_s_rounded,
                  'خط‌خورده',
                  el.strike,
                  (v) => c.updateElement(el.id, (e) => e.strike = v),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // ── ترازبندی ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _alignGroup(
                    'تراز افقی',
                    [
                      (Icons.format_align_right_rounded, 'right'),
                      (Icons.format_align_center_rounded, 'center'),
                      (Icons.format_align_left_rounded, 'left'),
                    ],
                    el.textAlign,
                    (v) => c.updateElement(el.id, (e) => e.textAlign = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _alignGroup(
                    'تراز عمودی',
                    [
                      (Icons.vertical_align_top_rounded, 'top'),
                      (Icons.vertical_align_center_rounded, 'middle'),
                      (Icons.vertical_align_bottom_rounded, 'bottom'),
                    ],
                    el.vAlign,
                    (v) => c.updateElement(el.id, (e) => e.vAlign = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // ── رنگ متن ──
            _label('رنگ متن'),
            _colorRow(c, el),
          ],
        ],
        const SizedBox(height: 16),
        _divider(),
        const SizedBox(height: 8),
        // ── تنظیمات پیشرفته (موقعیت عددی و جزئیات) ──
        // به‌جای ExpansionTile: آن ویجت bool را در PageStorage می‌نویسد و با
        // offset اسکرول/TextField تداخل می‌کند (bool ↛ double?).
        InkWell(
          onTap: () => setState(() => _advancedOpen = !_advancedOpen),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تنظیمات پیشرفته',
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _cOnSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'موقعیت دقیق، اندازه، چرخش و فاصله حروف',
                        style: TextStyle(
                          fontFamily: _kFont,
                          fontSize: 10.5,
                          color: _cOnSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  _advancedOpen
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 22,
                  color: _cOnSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        if (_advancedOpen) ...[
          const SizedBox(height: 8),
          if (!el.isImage && !el.isQr && !_dynamicTab) ...[
            _sliderRow(
              label: 'فاصله بین حروف',
              value: el.letterSpacing,
              min: 0,
              max: 30,
              decimals: 0,
              onChanged: (v) => c.updateElement(
                el.id,
                (e) => e.letterSpacing = v,
                burst: true,
              ),
            ),
            const SizedBox(height: 10),
            _sliderRow(
              label: 'فاصله بین خطوط',
              value: el.lineHeight,
              min: 0.8,
              max: 3,
              decimals: 2,
              onChanged: (v) => c.updateElement(
                el.id,
                (e) => e.lineHeight = v,
                burst: true,
              ),
            ),
            const SizedBox(height: 14),
          ],
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('موقعیت افقی'),
                    const SizedBox(height: 6),
                    _NumField(
                      value: el.x,
                      min: 0,
                      max: c.cw,
                      onChanged: (v) => c.updateElement(
                        el.id,
                        (e) => e.x = v,
                        burst: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('موقعیت عمودی'),
                    const SizedBox(height: 6),
                    _NumField(
                      value: el.y,
                      min: 0,
                      max: c.ch,
                      onChanged: (v) => c.updateElement(
                        el.id,
                        (e) => e.y = v,
                        burst: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('عرض'),
                    const SizedBox(height: 6),
                    _NumField(
                      value: el.width,
                      min: 10,
                      onChanged: (v) => c.updateElement(
                        el.id,
                        (e) => e.width = v,
                        burst: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('ارتفاع'),
                    const SizedBox(height: 6),
                    _NumField(
                      value: el.height,
                      min: 10,
                      onChanged: (v) => c.updateElement(
                        el.id,
                        (e) => e.height = v,
                        burst: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('چرخش (درجه)'),
                    const SizedBox(height: 6),
                    _NumField(
                      value: el.rotation,
                      min: -360,
                      max: 360,
                      onChanged: (v) => c.updateElement(
                        el.id,
                        (e) => e.rotation = v,
                        burst: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('ترتیب نمایش'),
                    const SizedBox(height: 6),
                    _NumField(
                      value: el.zIndex.toDouble(),
                      min: 0,
                      max: 999,
                      isInt: true,
                      onChanged: (v) => c.updateElement(
                        el.id,
                        (e) => e.zIndex = v.round(),
                        burst: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }

  // ── Tabs ────────────────────────────────────────────────────
  Widget _tabs(bool isDynamic) {
    Widget tab(String label, IconData icon, bool active, VoidCallback onTap) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 42,
            decoration: BoxDecoration(
              color: active ? _kPrimaryLight : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: active ? _kActiveFg : _cOnSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 12.5,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? _kActiveFg : _cOnSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      height: 42,
      padding: const EdgeInsets.all(0),
      decoration: BoxDecoration(
        color: _cSurfaceLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          tab('متن ثابت', Icons.title_rounded, !_dynamicTab, () {
            setState(() => _dynamicTab = false);
          }),
          tab('اطلاعات خودکار', Icons.data_object_rounded, _dynamicTab, () {
            setState(() => _dynamicTab = true);
          }),
        ],
      ),
    );
  }

  Widget _dynamicTabBody(CertDesignerController c, CertElement el) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('نوع فیلد'),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          key: ValueKey('dyn_${el.id}_${el.dynamicField}'),
          initialValue: el.dynamicField,
          items: [
            for (final f in c.fields)
              DropdownMenuItem(
                value: f.key,
                child: Text(
                  f.label,
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 12.5,
                    color: _cOnSurface,
                  ),
                ),
              ),
          ],
          decoration: _inputDecoration(),
          dropdownColor: _cCard,
          borderRadius: BorderRadius.circular(8),
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 16,
            color: _cOnSurfaceVariant,
          ),
          onChanged: (key) {
            if (key == null) return;
            final def = c.fields.firstWhereOrNull((f) => f.key == key);
            if (def != null) c.setDynamicField(el.id, def);
          },
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _kInfoBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _kInfoBorder),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 15, color: _kPrimaryDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'در پیش‌نمایش و گواهینامهٔ نهایی، این مورد با اطلاعات واقعی فرد جایگزین می‌شود.',
                  style: TextStyle(
                    fontFamily: _kFont,
                    fontSize: 10.5,
                    height: 1.8,
                    color: _cOnSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _label('پیش‌نمایش مقدار'),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(color: _cOutline),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            toPersianDigits(
              c.fields
                      .firstWhereOrNull((f) => f.key == el.dynamicField)
                      ?.sample ??
                  '—',
            ),
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _cOnSurface,
            ),
          ),
        ),
      ],
    );
  }

  // ── اجزا کوچک ───────────────────────────────────────────────
  // ── نام عنصر + Visibility/Lock ──
  Widget _nameRow(CertDesignerController c, CertElement el) {
    return Row(
      children: [
        Icon(
          _kindIcon(el.kind),
          size: 15,
          color: el.kind == CertKind.dynamicText
              ? _kPurpleFg
              : _cOnSurfaceVariant,
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 90,
          child: Text(
            el.kindLabel,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _cOnSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _elNameCtrl,
            maxLength: 60,
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 12,
              color: _cOnSurface,
            ),
            decoration: _inputDecoration().copyWith(
              counterText: '',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 8,
              ),
            ),
            onChanged: (v) =>
                c.updateElement(el.id, (e) => e.name = v.trim(), burst: true),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: el.visible ? 'مخفی کردن' : 'نمایش',
          visualDensity: VisualDensity.compact,
          onPressed: () => c.toggleVisible(el.id),
          icon: Icon(
            el.visible
                ? Icons.visibility_rounded
                : Icons.visibility_off_rounded,
            size: 16,
            color: _cOnSurfaceVariant,
          ),
        ),
        IconButton(
          tooltip: el.locked ? 'باز کردن قفل' : 'قفل کردن',
          visualDensity: VisualDensity.compact,
          onPressed: () => c.toggleLock(el.id),
          icon: Icon(
            el.locked ? Icons.lock_rounded : Icons.lock_open_rounded,
            size: 15,
            color: el.locked ? _kWarnFg : _cOnSurfaceVariant,
          ),
        ),
      ],
    );
  }

  // ── ردیف ترازبندی/توزیع (چندانتخاب یا تک‌انتخاب نسبت به Canvas) ──
  Widget _alignRow(CertDesignerController c) {
    Widget a(IconData icon, String tip, VoidCallback onTap) =>
        Expanded(child: _miniBtn(c, icon, tip, onTap));
    return Column(
      children: [
        Row(
          children: [
            a(Icons.align_horizontal_left_rounded, 'تراز چپ', c.alignLeft),
            const SizedBox(width: 6),
            a(
              Icons.align_horizontal_center_rounded,
              'تراز وسط افقی',
              c.alignCenterH,
            ),
            const SizedBox(width: 6),
            a(Icons.align_horizontal_right_rounded, 'تراز راست', c.alignRight),
            const SizedBox(width: 6),
            a(Icons.align_vertical_top_rounded, 'تراز بالا', c.alignTop),
            const SizedBox(width: 6),
            a(
              Icons.align_vertical_center_rounded,
              'تراز وسط عمودی',
              c.alignMiddle,
            ),
            const SizedBox(width: 6),
            a(Icons.align_vertical_bottom_rounded, 'تراز پایین', c.alignBottom),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _miniBtn(
                c,
                Icons.swap_horiz_rounded,
                'توزیع افقی (۳ عنصر به بالا)',
                c.distributeH,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _miniBtn(
                c,
                Icons.swap_vert_rounded,
                'توزیع عمودی (۳ عنصر به بالا)',
                c.distributeV,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── خصوصیات Element تصویری ──
  List<Widget> _imageProps(CertDesignerController c, CertElement el) {
    return [
      _label('تصویر'),
      const SizedBox(height: 6),
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _cSurfaceLow,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _cOutline),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              height: 56,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: (el.imageData != null && el.imageData!.isNotEmpty)
                    ? Image.memory(
                        base64Decode(el.imageData!),
                        fit: BoxFit.cover,
                        errorBuilder: (a, b, e) => _noImg(),
                      )
                    : (el.imageUrl != null && el.imageUrl!.isNotEmpty)
                    ? CachedNetImage(
                        MediaUrl.resolve(el.imageUrl) ?? '',
                        fit: BoxFit.cover,
                        errorBuilder: (a, b, e) => _noImg(),
                      )
                    : _noImg(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => c.replaceElementImage(el.id),
                icon: const Icon(Icons.upload_rounded, size: 15),
                label: const Text(
                  'تغییر تصویر',
                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: _kActiveBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _sliderRow(
        label: 'شفافیت',
        value: el.opacity,
        min: 0.1,
        max: 1,
        decimals: 2,
        onChanged: (v) =>
            c.updateElement(el.id, (e) => e.opacity = v, burst: true),
      ),
      const SizedBox(height: 6),
      Row(
        children: [
          Checkbox(
            value: el.aspectLock,
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (v) =>
                c.updateElement(el.id, (e) => e.aspectLock = v ?? false),
          ),
          const SizedBox(width: 4),
          Text(
            'قفل نسبت تصویر (هندل گوشه)',
            style: TextStyle(
              fontFamily: _kFont,
              fontSize: 11,
              color: _cOnSurface,
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      _divider(),
      const SizedBox(height: 12),
    ];
  }

  Widget _noImg() => Container(
    color: _kInfoBg,
    alignment: Alignment.center,
    child: const Icon(Icons.broken_image_outlined, size: 20),
  );

  // ── خصوصیات Element کد QR ──
  List<Widget> _qrProps(CertDesignerController c, CertElement el) {
    return [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _kInfoBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _kInfoBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, size: 15, color: _kPrimaryDark),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'محتوای QR هنگام صدور گواهینامه، خودکار از URL '
                'اعتبارسنجی واقعی و کد همین گواهینامه ساخته می‌شود '
                '(در بک‌اند رندر می‌گردد — اینجا فقط جای‌گذاری است).',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 10.5,
                  height: 1.9,
                  color: _cOnSurface,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _sliderRow(
        label: 'شفافیت',
        value: el.opacity,
        min: 0.1,
        max: 1,
        decimals: 2,
        onChanged: (v) =>
            c.updateElement(el.id, (e) => e.opacity = v, burst: true),
      ),
      const SizedBox(height: 10),
      _divider(),
      const SizedBox(height: 12),
    ];
  }

  Widget _miniBtn(
    CertDesignerController c,
    IconData icon,
    String tip,
    VoidCallback onTap,
  ) {
    return Tooltip(
      message: tip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          height: 32,
          decoration: BoxDecoration(
            color: _cSurfaceLow,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: _cOutline),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 16, color: _cOnSurface),
        ),
      ),
    );
  }

  Widget _label(String t) => Text(
    t,
    style: TextStyle(
      fontFamily: _kFont,
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: _cOnSurface,
    ),
  );

  Widget _divider() => Container(height: 1, color: _cDivider);

  InputDecoration _inputDecoration() => InputDecoration(
    isDense: true,
    filled: true,
    fillColor: _cCard,
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(7),
      borderSide: BorderSide(color: _cOutline),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(7),
      borderSide: BorderSide(color: _kPrimary, width: 1.4),
    ),
  );

  Widget _styleBtn(
    CertElement el,
    IconData icon,
    String tip,
    bool active,
    ValueChanged<bool> onToggle,
  ) {
    return Expanded(
      child: Tooltip(
        message: tip,
        child: InkWell(
          onTap: () => onToggle(!active),
          borderRadius: BorderRadius.circular(7),
          child: Container(
            height: 36,
            decoration: BoxDecoration(
              color: active ? _kPrimaryLight : _cCard,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: active ? _kActiveBorder : _cOutline),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 17,
              color: active ? _kActiveFg : _cOnSurface,
            ),
          ),
        ),
      ),
    );
  }

  Widget _alignGroup(
    String label,
    List<(IconData, String)> items,
    String current,
    ValueChanged<String> onSel,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: _cOutline),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) Container(width: 1, height: 24, color: _cDivider),
                Expanded(
                  child: InkWell(
                    onTap: () => onSel(items[i].$2),
                    child: Container(
                      height: 36,
                      color: current == items[i].$2
                          ? _kPrimaryLight
                          : Colors.transparent,
                      alignment: Alignment.center,
                      child: Icon(
                        items[i].$1,
                        size: 16,
                        color: current == items[i].$2
                            ? _kActiveFg
                            : _cOnSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _sliderRow({
    required String label,
    required double value,
    required double min,
    required double max,
    required int decimals,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _label(label)),
            SizedBox(
              width: 58,
              child: _NumField(
                value: value,
                min: min,
                max: max,
                decimals: decimals,
                onChanged: onChanged,
                dense: true,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            activeTrackColor: _kPrimary,
            inactiveTrackColor:
                _certPalette?.surfaceContainerHighest ??
                const Color(0xFFE3EAF2),
            thumbColor: Colors.white,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            overlayColor: _kPrimary.withValues(alpha: .15),
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _colorRow(CertDesignerController c, CertElement el) {
    return Row(
      children: [
        // Swatch
        InkWell(
          onTap: () async {
            final picked = await showColorPickerDialog(
              context,
              el.color,
              title: Text(
                'انتخاب رنگ متن',
                style: TextStyle(
                  fontFamily: _kFont,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _cOnSurface,
                ),
              ),
              showColorCode: true,
              backgroundColor: _cCard,
              pickersEnabled: const <ColorPickerType, bool>{
                ColorPickerType.primary: true,
                ColorPickerType.wheel: true,
              },
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            );
            if (!mounted) return;
            c.updateElement(el.id, (e) => e.color = picked);
          },
          borderRadius: BorderRadius.circular(7),
          child: Container(
            width: 52,
            height: 38,
            decoration: BoxDecoration(
              color: el.color,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: _cOutline),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _hexCtrl,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              color: _hexInvalid ? _kDanger : _cOnSurface,
            ),
            decoration: _inputDecoration().copyWith(
              hintText: '#1F2937',
              errorText: _hexInvalid ? 'کد رنگ نامعتبر است' : null,
            ),
            onSubmitted: (v) {
              final reg = RegExp(r'^#?[0-9a-fA-F]{6}$');
              if (reg.hasMatch(v.trim())) {
                _hexInvalid = false;
                c.updateElement(el.id, (e) => e.color = _hexToColor(v));
                _hexCtrl.text = _colorToHex(_hexToColor(v));
              } else {
                setState(() => _hexInvalid = true);
              }
              if (mounted) setState(() {});
            },
          ),
        ),
      ],
    );
  }
}

// ── سربرگ پنل راست (§2 — ارتفاع قفل‌شده، بدون پرش Layout) ──────
class _PanelTabBar extends StatelessWidget {
  const _PanelTabBar({required this.controller});

  final CertDesignerController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final c = controller;
          Widget tab(int idx, IconData icon, String label, {int? badge}) {
            final active = c.panelTab == idx;
            return Expanded(
              child: Tooltip(
                message: label,
                child: InkWell(
                  onTap: () => c.requestPanelTab(idx),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: active ? _kPrimary : _cDivider,
                          width: 2,
                        ),
                      ),
                      color: active
                          ? _kPrimaryLight.withValues(alpha: .45)
                          : Colors.transparent,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icon,
                          size: 15,
                          color: active ? _kActiveFg : _cOnSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: _kFont,
                              fontSize: 11,
                              fontWeight: active
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: active ? _kActiveFg : _cOnSurfaceVariant,
                            ),
                          ),
                        ),
                        if (badge != null && badge > 0) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: active ? _kPrimary : _cSurfaceLow,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '$badge',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                color: active
                                    ? Colors.white
                                    : _cOnSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          return Row(
            children: [
              tab(0, Icons.tune_rounded, 'ویرایش'),
              tab(1, Icons.layers_rounded, 'عناصر', badge: c.elements.length),
              tab(2, Icons.bolt_rounded, 'اطلاعات', badge: c.fields.length),
            ],
          );
        },
      ),
    );
  }
}

// ── فیلد عددی کوچک با Sync دوطرفه ───────────────────────────

class _NumField extends StatefulWidget {
  final double value;
  final double min;
  final double max;
  final int decimals;
  final bool isInt;
  final bool dense;
  final ValueChanged<double> onChanged;

  const _NumField({
    required this.value,
    required this.onChanged,
    this.min = -100000,
    this.max = 100000,
    this.decimals = 0,
    this.isInt = false,
    this.dense = false,
  });

  @override
  State<_NumField> createState() => _NumFieldState();
}

class _NumFieldState extends State<_NumField> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: _fmt(widget.value));
    _focus = FocusNode();
  }

  String _fmt(double v) {
    if (widget.isInt) return v.round().toString();
    return v.toStringAsFixed(widget.decimals == 0 ? 0 : widget.decimals);
  }

  @override
  void didUpdateWidget(_NumField old) {
    super.didUpdateWidget(old);
    final parsed = double.tryParse(_ctrl.text.replaceAll(',', '.')) ?? -99999;
    if (!_focus.hasFocus && (parsed - widget.value).abs() > 0.001) {
      _ctrl.text = _fmt(widget.value);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      focusNode: _focus,
      keyboardType: TextInputType.numberWithOptions(decimal: !widget.isInt),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d*')),
      ],
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: _cOnSurface,
      ),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: _cCard,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 8,
          vertical: widget.dense ? 7 : 10,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: BorderSide(color: _cOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: BorderSide(color: _kPrimary, width: 1.4),
        ),
      ),
      onChanged: (v) {
        final d = double.tryParse(v.replaceAll(',', '.'));
        if (d == null) return;
        final clamped = d.clamp(widget.min, widget.max);
        widget.onChanged(clamped);
      },
      onSubmitted: (v) {
        final d = double.tryParse(v.replaceAll(',', '.'));
        _ctrl.text = _fmt(
          d == null ? widget.value : d.clamp(widget.min, widget.max),
        );
      },
    );
  }
}

// ============================================================
// ⑧ نقاشی پس‌زمینه برداری گواهینامه (Static Art — فقط وقتی تصویر
// واقعی Background آپلود نشده باشد؛ در PDF هرگز نقاشی نمی‌شود)
// ============================================================

class _CertificateBgPainter extends CustomPainter {
  const _CertificateBgPainter({this.size = const Size(_kCanvasW, _kCanvasH)});

  final Size size;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;

    // ── کاغذ کرم ──
    canvas.drawPaint(Paint()..color = _kCertPaper);

    // Thumbnailهای ریز (مثل پنل Background): نسخه ساده و بی‌خطر
    if (w < 160 || h < 160) {
      final g = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _kCertGold;
      final inset = math.min(w, h) * 0.08;
      canvas.drawRect(
        Rect.fromLTWH(inset, inset, w - inset * 2, h - inset * 2),
        g,
      );
      return;
    }

    // ── Texture بسیار ظریف ──
    final dot = Paint()..color = const Color(0x05000000);
    final rnd = math.Random(7);
    for (var i = 0; i < 260; i++) {
      canvas.drawCircle(
        Offset(rnd.nextDouble() * w, rnd.nextDouble() * h),
        rnd.nextDouble() * 0.8 + 0.2,
        dot,
      );
    }

    // ── حاشیه داخلی طلایی باریک ──
    final goldStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = _kCertGoldLight;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(12, 12, w - 24, h - 24),
        const Radius.circular(8),
      ),
      goldStroke,
    );

    // ── گوشه‌سازی‌های طلایی ──
    final goldThick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = _kCertGold;
    final cl = math.min(26.0, math.min(w, h) / 20);
    final ci = math.min(20.0, cl);
    final corners = <List<Offset>>[
      [
        Offset(ci, ci + cl),
        const Offset(0, 0) + Offset(ci, ci),
        Offset(ci + cl, ci),
      ],
      [Offset(w - ci - cl, ci), Offset(w - ci, ci), Offset(w - ci, ci + cl)],
      [Offset(ci, h - ci - cl), Offset(ci, h - ci), Offset(ci + cl, h - ci)],
      [
        Offset(w - ci - cl, h - ci),
        Offset(w - ci, h - ci),
        Offset(w - ci, h - ci - cl),
      ],
    ];
    for (final cn in corners) {
      final path = Path()
        ..moveTo(cn[0].dx, cn[0].dy)
        ..lineTo(cn[1].dx, cn[1].dy)
        ..lineTo(cn[2].dx, cn[2].dy);
      canvas.drawPath(path, goldThick);
    }

    // ── نوار سبز گوشه بالا (Portrait ساده‌تر) ──
    final landscape = w >= h;
    final bandLen = math.min(338.0, w * 0.34);
    final bandW = math.min(292.0, h * 0.4);
    final green = Path()
      ..moveTo(0, 0)
      ..lineTo(bandLen, 0)
      ..cubicTo(
        bandLen * .72,
        bandW * .12,
        bandLen * .44,
        bandW * .24,
        bandLen * .3,
        bandW * .55,
      )
      ..cubicTo(
        bandLen * .2,
        bandW * .72,
        bandLen * .17,
        bandW * .82,
        bandLen * .16,
        bandW,
      )
      ..lineTo(0, bandW)
      ..close();
    canvas.drawPath(green, Paint()..color = _kCertGreen);
    canvas.save();
    canvas.clipPath(green);
    final pat = Paint()..color = _kCertGold.withValues(alpha: .12);
    for (var j = 0; j < 14; j++) {
      for (var i = 0; i < 14; i++) {
        canvas.drawCircle(
          Offset(i * 26.0 + (j.isOdd ? 13.0 : 0.0), j * 22.0),
          1.6,
          pat,
        );
      }
    }
    canvas.restore();
    final goldLine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _kCertGold;
    final g1 = Path()
      ..moveTo(bandLen * .95, 8)
      ..cubicTo(
        bandLen * .7,
        bandW * .16,
        bandLen * .42,
        bandW * .3,
        bandLen * .32,
        bandW * .58,
      )
      ..cubicTo(
        bandLen * .22,
        bandW * .78,
        bandLen * .19,
        bandW * .86,
        bandLen * .185,
        bandW * .96,
      );
    canvas.drawPath(g1, goldLine);
    if (!landscape) {
      // Portrait: راهنمای بارگذاری تصویر واقعی A4
      _text(
        canvas,
        'برای طراحی کامل لوح در جهت عمودی، تصویر پس‌زمینه A4 '
        '(نسبت 210×297) را از پنل تنظیمات قالب بارگذاری کنید.',
        Offset(w / 2, h / 2 + 20),
        fs: 11.5,
        color: const Color(0xFF9AA4B5),
        align: TextAlign.center,
        boxW: math.max(80.0, math.min(420.0, w - 80)),
      );
    }

    // ── لوگوی انتزاعی + نام مؤسسه (بالا وسط) ──
    final cx = w / 2, ly = landscape ? 42.0 : 130.0;
    canvas.drawCircle(Offset(cx, ly + 10), 7, Paint()..color = _kCertGold);
    final body = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round
      ..color = _kCertGreen;
    canvas.drawArc(
      Rect.fromLTWH(cx - 22, ly + 16, 44, 46),
      math.pi,
      math.pi,
      false,
      body,
    );
    final swoosh = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = _kCertGold;
    canvas.drawArc(
      Rect.fromLTWH(cx - 14, ly + 26, 28, 32),
      math.pi * 1.1,
      math.pi * 0.8,
      false,
      swoosh,
    );
    _text(
      canvas,
      'موسسه جانا گستر',
      Offset(cx, ly + 54),
      fs: 21,
      weight: FontWeight.w700,
      color: const Color(0xFF0B4A3F),
      align: TextAlign.center,
      boxW: 300,
    );
    _text(
      canvas,
      'همراهی برای آینده‌ای بهتر',
      Offset(cx, ly + 84),
      fs: 10,
      color: const Color(0xFF6F7883),
      align: TextAlign.center,
      boxW: 300,
    );
  }

  void _text(
    Canvas canvas,
    String s,
    Offset anchor, {
    double fs = 12,
    FontWeight weight = FontWeight.w400,
    required Color color,
    TextAlign align = TextAlign.center,
    double boxW = 200,
  }) {
    boxW = boxW < 20 ? 20 : boxW;
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: fs,
          fontWeight: weight,
          color: color,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: boxW);
    Offset at = anchor;
    if (align == TextAlign.center) {
      at = Offset(anchor.dx - tp.width / 2, anchor.dy);
    } else if (align == TextAlign.right) {
      at = Offset(anchor.dx - tp.width, anchor.dy);
    }
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant _CertificateBgPainter oldDelegate) =>
      oldDelegate.size != size;
}
