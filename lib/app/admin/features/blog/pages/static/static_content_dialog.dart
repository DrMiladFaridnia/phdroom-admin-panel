// lib/app/pages/blog/static/static_content_dialog.dart
//
// 🧱 دیالوگ مدیریت محتوای ثابت — Shell مشترک، فرم متناسب با نوع محتوا
//
// اصول (قوانین #۹/#۱۰/#۱۲/#۱۳):
//   - مدیریت محتوای ثابت از دیالوگ انجام می‌شود، نه از فرم «ایجاد خبر».
//   - Shell همان شل مشترک همهٔ دیالوگ‌های ادمین است (`showAdminDialog` →
//     KitModal/Bottom-sheet)؛ این فایل فقط «بدنهٔ فرم» را می‌سازد و هیچ
//     هدر/دکمهٔ اختصاصی ندارد. فیلدها بر اساس `ContentPresentationType`
//     بخش (از رجیستری بک‌اند) تغییر می‌کنند.
//   - key / category / sort_order پشت صحنه و خودکار ست می‌شوند (قانون #۵۶/#۵۷).
//   - ذخیره در همان Blog/Post و همان API بلاگ (قانون #۵۵) — جدول جدید نیست.
//   - تصاویر از همان PostImage / cover_image / upload-images infrastructure
//     بلاگ استفاده می‌کنند (قانون #۲۵/#۲۶).
//
// فرم‌ها: متن / متن غنی / تصویر / مجموعه ۳ تصویر / بنر / بخش اصلی / کارت‌ها

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_maps/maps.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static_content.dart';
import 'package:smart_admin_app/shared/_host/app/core/static/static_sections.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/blog/models/blog_html_document.dart';
import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/static_content_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/blog/pages/blog_quill_editor.dart';

// محدودیت‌های فایل — هم‌راستا با بک‌اند
const int _kMaxImageSize = 5 * 1024 * 1024; // ۵ مگابایت
const Set<String> _kAllowedImageExtensions = {
  '.jpg', '.jpeg', '.png', '.gif', '.webp', '.svg',
};

String _fileExt(String name) {
  final i = name.lastIndexOf('.');
  return i < 0 ? '' : name.substring(i).toLowerCase();
}

String _plainToHtml(String plain) {
  final lines = plain
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  if (lines.isEmpty) return '<p></p>';
  return lines.map((l) => '<p>$l</p>').join();
}

/// مسیری که در محتوا ذخیره می‌شود: دامنه نباید در body بنشیند (با تغییر
/// محیط/دامنه همه‌ی ردیف‌ها می‌شکند)، پس فقط «/media/...» نگه داشته می‌شود.
String _mediaPath(String url) {
  final s = url.trim();
  if (s.isEmpty) return '';
  if (s.startsWith('http://') || s.startsWith('https://')) {
    final uri = Uri.tryParse(s);
    if (uri != null && uri.path.isNotEmpty) return uri.path;
  }
  return s;
}

// ── فرمت ردیف‌های تکرارشونده «ستون1|ستون2|...» (قانون #۹/#۱۱/#۱۲) ──
//
// FAQ و کارت‌ها در همان body بلاگ ذخیره می‌شوند: هر خط یک آیتم و
// ستون‌ها با «|» جدا می‌شوند. اگر خودِ متن کاراکتر «|» داشته باشد آن را
// با «\|» escape می‌کنیم تا یک آیتم به دو ستون تقسیم نشود.

const String _pipeSep = '|';

/// «a|b» → «a\|b» (برای نوشتن در body)
String _escapePipe(String value) => value.replaceAll(_pipeSep, '\\$_pipeSep');

/// برعکس `_escapePipe` — «\|» را به «|» برمی‌گرداند
String _unescapePipe(String value) => value.replaceAll('\\$_pipeSep', _pipeSep);

/// تقسیم یک خط به ستون‌ها، با احترام به «\|»
List<String> _splitPipeLine(String line) {
  final cells = <String>[];
  final buf = StringBuffer();
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (ch == r'\' && i + 1 < line.length && line[i + 1] == _pipeSep) {
      buf.write(_pipeSep);
      i++;
      continue;
    }
    if (ch == _pipeSep) {
      cells.add(buf.toString().trim());
      buf.clear();
      continue;
    }
    buf.write(ch);
  }
  cells.add(buf.toString().trim());
  return cells.map(_unescapePipe).toList();
}

/// هر آیتم در یک ستون «خط بدنه» دارد: ردیف‌های pipe را از HTML بیرون می‌کشد.
List<List<String>> _pipeRowsFromHtml(String? html) {
  if (html == null || html.trim().isEmpty) return const [];
  final blocks = html
      .split(RegExp(r'</(p|li|div|h[1-6])>|<br\s*/?>', caseSensitive: false))
      .map(BlogHtmlDocument.plainText)
      .map((l) => l.replaceFirst(RegExp(r'^[•*\-\s]+'), '').trim())
      .where((l) => l.isNotEmpty)
      .toList();
  final rows = <List<String>>[
    for (final b in blocks)
      if (_splitPipeLine(b).any((c) => c.isNotEmpty)) _splitPipeLine(b),
  ];
  if (rows.isNotEmpty) return rows;
  final single = BlogHtmlDocument.plainText(html).trim();
  if (single.isEmpty || single == _pipeSep) return const [];
  return [_splitPipeLine(single)];
}

/// ردیف‌ها را به HTML قابل ذخیره در `body` تبدیل می‌کند.
/// خروجی خالی یعنی «بخش خالی شد» — همان الگوی `_plainToHtml`.
String _pipeRowsToHtml(List<List<String>> rows) {
  final nonEmpty = rows.where((r) => r.any((c) => c.trim().isNotEmpty)).toList();
  if (nonEmpty.isEmpty) return '<p></p>';
  return nonEmpty
      .map((r) => '<p>${r.map((c) => _escapePipe(c.trim())).join(_pipeSep)}</p>')
      .join();
}

/// باز کردن دیالوگ ویرایش یک بخش محتوای ثابت.
/// خروجی: true اگر محتوا تغییر کرد (فراخوان‌کننده لیست را رفرش می‌کند).
///
/// Shell همان شل مشترک دیالوگ‌های ادمین است (showAdminDialog → KitModal روی
/// دسکتاپ، Bottom Sheet کیت موبایل) — دقیقاً مثل فرم تخفیف؛ فرم فقط `body`
/// است و دکمه‌های «ذخیره/انصراف» در فوتر شل قرار می‌گیرند.
Future<bool?> showStaticContentDialog(
  BuildContext context,
  StaticSection section, {
  int centerId = -1,
  int regionId = -1,
  BlogService? service,
}) {
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_StaticContentFormState>();
  return showAdminDialog<bool>(
    context,
    title: section.title,
    subtitle: 'نوع محتوا: ${section.type.label}',
    icon: _dialogIconFor(section.type),
    width: 760,
    height: 860,
    // قانون #۱۰/#۱۷: خروج از «X» هم باید تایید تغییرات ذخیره‌نشده بخواهد.
    onClose: () => formKey.currentState?.attemptClose(),
    body: _StaticContentForm(
      key: formKey,
      busy: busy,
      section: section,
      centerId: centerId,
      regionId: regionId,
      service: service,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => formKey.currentState?.attemptClose(),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ذخیره',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

/// آیکون هدر دیالوگ بر اساس نوع محتوا (قانون: هر دیالوگ هدر آیکون‌دار).
IconData _dialogIconFor(ContentPresentationType type) {
  switch (type) {
    case ContentPresentationType.image:
    case ContentPresentationType.imageTrio:
      return Icons.image_outlined;
    case ContentPresentationType.banner:
    case ContentPresentationType.hero:
      return Icons.photo_library_outlined;
    case ContentPresentationType.cards:
      return Icons.grid_view_rounded;
    case ContentPresentationType.faq:
      return Icons.help_outline_rounded;
    case ContentPresentationType.link:
      return Icons.link_rounded;
    case ContentPresentationType.richText:
      return Icons.article_outlined;
    case ContentPresentationType.text:
      return Icons.notes_rounded;
  }
}

class _StaticContentForm extends StatefulWidget {
  const _StaticContentForm({
    super.key,
    required this.busy,
    required this.section,
    this.centerId = -1,
    this.regionId = -1,
    this.service,
  });

  /// همان ValueNotifier شل — «ذخیره» (AdminPrimaryButton) حالت loading را
  /// از همین می‌خواند.
  final ValueNotifier<bool> busy;

  final StaticSection section;
  final int centerId;
  final int regionId;
  final BlogService? service;

  @override
  State<_StaticContentForm> createState() => _StaticContentFormState();
}

class _StaticContentFormState extends State<_StaticContentForm> {
  late final BlogService _service = widget.service ?? BlogService();
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _summaryCtrl = TextEditingController(); // زیرعنوان / توضیح کوتاه / متن جایگزین
  final TextEditingController _bodyCtrl = TextEditingController(); // متن ساده (TEXT)
  final TextEditingController _ctaLabelCtrl = TextEditingController();
  final TextEditingController _ctaTargetCtrl = TextEditingController();
  final TextEditingController _linkCtrl = TextEditingController(); // فرم «لینک» (قانون #۱۲)
  late final QuillController _editorCtrl;

  List<BlogCategory> _categories = const [];
  final Map<String, String> _errors = {};

  // تصویر شاخص (image / banner / hero)
  XFile? _coverFile;
  Uint8List? _coverBytes;
  String? _existingCoverUrl;

  // مجموعه ۳ تصویر (image_trio) — تصاویرِ نگه‌داشته‌شده؛ آپلود و حذف
  // فوراً روی سرور اعمال می‌شوند، پس «حذف در انتظار» وجود ندارد.
  List<BlogPostImage> _trioImages = const [];

  // کارت‌ها (cards) و سوال و پاسخ‌ها (faq) — باید قابل تغییر باشند
  List<_CardRow> _cardRows = <_CardRow>[];
  List<_FaqRow> _faqRows = <_FaqRow>[];

  /// انتخاب مشاوران صفحهٔ اصلی (حداکثر ۴)
  List<Map<String, dynamic>> _consultantCandidates = const [];
  final Set<int> _selectedConsultantIds = <int>{};
  bool _loadingConsultants = false;

  /// انتخاب موقعیت نقشهٔ صفحه تماس (`web_contact_map`)
  static const double _kDefaultMapLat = 35.7219;
  static const double _kDefaultMapLng = 51.4081;
  static const double _kDefaultMapZoom = 15;
  double _mapLat = _kDefaultMapLat;
  double _mapLng = _kDefaultMapLng;
  double _mapZoom = _kDefaultMapZoom;
  bool _mapHasMarker = false;
  bool _mapLayerReady = false;
  MapTileLayerController? _mapTileCtrl;
  _TapMapZoomPanBehavior? _mapZoomPan;
  static const Color _kMapPinColor = Color(0xFF006DB2);

  /// id پست — بعد از اولین ذخیره (یا آپلود تصویر) مقدار می‌گیرد تا
  /// عملیات بعدی تصویر روی همان پست انجام شود و پست تکراری ساخته نشود.
  int? _postId;

  bool _isActive = true;
  bool _showAdvanced = false;
  bool _isUploading = false;
  bool _dirty = false; // قانون #۱۰/#۱۷: تایید «تغییرات ذخیره‌نشده»
  String _scope = 'global'; // global | center | region

  StaticSection get _section => widget.section;
  ContentPresentationType get _type => _section.type;

  /// ردیفی که فرم رویش می‌نشیند: نسخهٔ اختصاصی همین محدوده اگر باشد،
  /// وگرنه همان محتوای نمایش‌داده‌شده (ذخیره‌اش بک‌اند را کپی می‌کند).
  BlogPost? get _post => _section.editablePost;

  @override
  void initState() {
    super.initState();
    _editorCtrl = QuillController(
      document: Document.fromDelta(blogHtmlToDelta(_post?.body ?? '')),
      selection: const TextSelection.collapsed(offset: 0),
    );
    _isActive = _post?.isActive ?? true;
    _postId = _post?.id;
    // محتوای کانال وب (hatefWeb3) فقط سراسری سرو می‌شود؛ فیلتر مرکز/منطقه
    // پنل نباید کاور را روی نسخهٔ منطقه‌ای بنشاند و از سایت پنهان کند.
    _scope = _section.key.startsWith('web_')
        ? 'global'
        : (widget.centerId > 0
            ? 'center'
            : (widget.regionId > 0 ? 'region' : 'global'));
    _prefill();
    if (_section.key == 'web_contact_map') {
      _initMapPicker();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
      if (_section.key == 'web_home_consultants') {
        _loadConsultantCandidates();
        if (_ctaLabelCtrl.text.trim().isEmpty ||
            _ctaLabelCtrl.text.trim() == 'رزرو مشاوره') {
          _ctaLabelCtrl.text = 'مشاهده پروفایل';
        }
      }
    });
  }

  @override
  void dispose() {
    _editorCtrl.dispose();
    _titleCtrl.dispose();
    _summaryCtrl.dispose();
    _bodyCtrl.dispose();
    _ctaLabelCtrl.dispose();
    _ctaTargetCtrl.dispose();
    _linkCtrl.dispose();
    for (final r in _cardRows) {
      r.dispose();
    }
    for (final r in _faqRows) {
      r.dispose();
    }
    super.dispose();
  }

  // ── پر کردن فرم از محتوای فعلی (در صورت وجود) ──────────────

  void _prefill() {
    final post = _post;
    if (post == null) return;
    _titleCtrl.text = post.title;
    _summaryCtrl.text = post.summary ?? '';
    _ctaLabelCtrl.text = post.ctaLabel ?? '';
    _ctaTargetCtrl.text = post.ctaTarget ?? '';
    _existingCoverUrl = MediaUrl.resolve(post.coverImage);

    switch (_type) {
      case ContentPresentationType.text:
        _bodyCtrl.text = BlogHtmlDocument.plainText(post.body);
        break;
      case ContentPresentationType.hero:
        // متن هدر با همان ویرایشگر غنی اخبار (Quill) پر می‌شود؛
        // _editorCtrl در initState از body ساخته شده است.
        break;
      case ContentPresentationType.cards:
        if (_section.key == 'web_contact_map') {
          _hydrateMapFromBody(post.body);
          break;
        }
        // ستون‌ها از رجیستری می‌آیند؛ ستون تصویر با تشخیص منبع تصویر
        // جدا می‌شود تا ردیف‌های قدیمی (ترتیب دیگر) هم درست بخوانده شوند.
        _cardRows = [
          for (final r in _pipeRowsFromHtml(post.body)) _cardRowFromCells(r),
        ];
        break;
      case ContentPresentationType.faq:
        _faqRows = [
          for (final r in _pipeRowsFromHtml(post.body))
            _FaqRow(
              question: r.isNotEmpty ? r[0] : '',
              answer: r.length > 1 ? r[1] : '',
            ),
        ];
        break;
      case ContentPresentationType.link:
        _linkCtrl.text = post.ctaTarget ?? '';
        break;
      case ContentPresentationType.imageTrio:
        _trioImages = List.of(post.images);
        break;
      case ContentPresentationType.richText:
      case ContentPresentationType.image:
      case ContentPresentationType.banner:
        break;
    }
  }

  Future<void> _loadCategories() async {
    final result = await _service.getAllCategories();
    if (!mounted) return;
    if (result['success'] == true) {
      setState(() {
        _categories = (result['data'] as List? ?? const []).cast<BlogCategory>();
      });
    }
  }

  /// دسته: تلاش برای تطبیق عنوان فارسی رجیستری با دسته‌های سرور.
  /// بک‌اند در نبود `category` آن را از `key` خودکار ست می‌کند، پس
  /// تطبیق ناموفق نباید ذخیره را متوقف کند (null = ارسال نشود).
  int? get _categoryId {
    final wanted = _section.category.trim().toLowerCase();
    if (wanted.isNotEmpty) {
      for (final c in _categories) {
        if (c.title.trim().toLowerCase() == wanted) return c.id;
      }
    }
    final owned = _post?.category;
    if (owned != null && owned > 0) return owned;
    return null;
  }

  /// ستون‌های ردیف کارت، آن‌طور که رجیستری اعلام کرده.
  /// در پاسخ‌های قدیمی (بدون row_fields) همان قرارداد دو ستون متنی می‌ماند.
  List<String> get _cardTextLabels {
    final labels = _section.textFieldLabels;
    return labels.isEmpty ? const ['عنوان', 'توضیح'] : labels;
  }

  /// شمارهٔ ستون تصویری ردیف (−1 = این بخش ستون تصویر ندارد).
  int get _cardImageIndex => _section.imageFieldIndex;

  /// آیا فرم کارت باید input تصویر نشان دهد؟
  bool get _cardHasImage => _cardImageIndex >= 0;

  /// ردیف ذخیره‌شده (ستون‌های pipe) → ردیف فرم.
  _CardRow _cardRowFromCells(List<String> cells) {
    final parts = staticRowParts(cells, imageIndex: _cardImageIndex);
    return _CardRow(
      textCount: _cardTextLabels.length,
      texts: parts.texts,
      image: parts.image,
    );
  }

  // ── جایگاه‌های مجموعه تصویر (قانون #۲۸/#۲۹) ──────────────────

  /// تعداد جایگاه‌های پر — فقط تصاویرِ نگه‌داشته‌شده (آپلود/حذف فوراً روی
  /// سرور اعمال می‌شوند، پس ردیف «در انتظار حذف» وجود ندارد).
  int get _trioFilledSlots => _trioImages.length;

  int get _trioMaxSlots => _section.maxImages < 1 ? 1 : _section.maxImages;

  /// آیا این بخش «دقیقاً سه تصویر» می‌خواهد؟ رجیستری بک‌اند این را در
  /// `description` اعلام می‌کند (مثلاً «دقیقاً سه تصویر اسلاید…»).
  bool get _trioRequiresAll =>
      _type == ContentPresentationType.imageTrio &&
      _section.description.contains('دقیقاً');

  void _markDirty() => _dirty = true;

  // ── انتخاب تصویر (همان image_picker بلاگ) ────────────────────

  /// انتخاب فایل از گالری با همان محدودیت‌های بک‌اند (پسوند + حجم).
  /// `null` یعنی کاربر منصرف شده یا فایل رد شده (پیامش نمایش داده می‌شود).
  Future<XFile?> _pickValidatedImage() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery);
      if (file == null) return null;
      final ext = _fileExt(file.name);
      if (ext.isNotEmpty && !_kAllowedImageExtensions.contains(ext)) {
        ToastService().showErrorGlobal(
          'فرمت تصویر مجاز نیست. فرمت‌های مجاز: jpg، png، gif، webp، svg',
        );
        return null;
      }
      if (await file.length() > _kMaxImageSize) {
        ToastService().showErrorGlobal(
          'حجم تصویر بیش از حد مجاز است (حداکثر ۵ مگابایت).',
        );
        return null;
      }
      return file;
    } catch (_) {
      ToastService().showErrorGlobal('انتخاب تصویر در این پلتفرم پشتیبانی نمی‌شود');
      return null;
    }
  }

  Future<bool> _pickCoverImage() async {
    final file = await _pickValidatedImage();
    if (file == null) return false;
    try {
      final preview = await file.readAsBytes();
      if (!mounted) return false;
      setState(() {
        _coverFile = file;
        _coverBytes = preview;
        _existingCoverUrl = null;
        _errors.remove('cover_image');
        _markDirty();
      });
      return true;
    } catch (_) {
      ToastService().showErrorGlobal('خواندن فایل تصویر ناموفق بود');
      return false;
    }
  }

  Future<void> _pickTrioImage(int slot) async {
    if (_isUploading) return;
    if (_trioFilledSlots >= _trioMaxSlots) {
      ToastService().showErrorGlobal(
        'حداکثر $_trioMaxSlots تصویر قابل ثبت است.',
      );
      return;
    }
    final file = await _pickValidatedImage();
    if (file == null) return;
    try {
      setState(() => _isUploading = true);
      // اگر پست هنوز وجود ندارد، ابتدا آن را می‌سازیم تا تصویر به پست وصل شود
      final postId = await _ensurePost(forImageUpload: true);
      if (postId == null) {
        if (mounted) setState(() => _isUploading = false);
        return;
      }
      _postId = postId;
      final result = await _service.uploadImages(postId, [file]);
      if (!mounted) return;
      setState(() => _isUploading = false);
      if (result['success'] == true) {
        final created = result['data'] as List? ?? const [];
        setState(() {
          _trioImages = [..._trioImages, ...created.cast<BlogPostImage>()];
          _errors.remove('images');
          _markDirty();
        });
        await _syncTrioFromServer(postId);
        ToastService().showSuccessGlobal('تصویر با موفقیت آپلود شد');
      } else {
        _handleError(result);
      }
    } catch (_) {
      if (mounted) setState(() => _isUploading = false);
      ToastService().showErrorGlobal('انتخاب فایل در این پلتفرم پشتیبانی نمی‌شود');
    }
  }

  Future<void> _removeTrioImage(BlogPostImage image) async {
    if (_isUploading) return;
    final postId = _postId;
    setState(() {
      _trioImages = _trioImages.where((i) => i.id != image.id).toList();
      _markDirty();
    });
    if (postId == null) return;
    setState(() => _isUploading = true);
    final result = await _service.removeImages(postId, [image.id]);
    if (!mounted) return;
    setState(() => _isUploading = false);
    if (result['success'] == true) {
      await _syncTrioFromServer(postId);
      ToastService().showSuccessGlobal('تصویر حذف شد');
    } else {
      // بازگرداندن تصویرِ حذف‌شده در حالت محلی؛ سرور آن را نگه داشته است
      setState(() {
        _trioImages = [
          ..._trioImages.where((i) => i.id != image.id),
          image,
        ]..sort((a, b) => a.order.compareTo(b.order));
      });
      _handleError(result);
    }
  }

  /// جابه‌جایی تصویر بین جایگاه‌ها (قانون #۲۸): به‌روزرسانی خوش‌بینانه
  /// محلی + `reorder-images` روی سرور؛ در خطا ترتیب قبلی برمی‌گردد.
  Future<void> _moveTrioImage(int index, int delta) async {
    if (_isUploading) return;
    final target = index + delta;
    if (target < 0 || target >= _trioImages.length) return;
    final previous = List<BlogPostImage>.of(_trioImages);
    final reordered = List<BlogPostImage>.of(_trioImages);
    final tmp = reordered[index];
    reordered[index] = reordered[target];
    reordered[target] = tmp;
    final postId = _postId;
    if (postId == null) {
      // پست هنوز ساخته نشده: ترتیب محلی کافی است (همراه ذخیره ساخته می‌شود)
      setState(() {
        _trioImages = reordered;
        _markDirty();
      });
      return;
    }
    setState(() {
      _trioImages = reordered;
      _isUploading = true;
      _markDirty();
    });
    final result = await _service.reorderImages(
      postId,
      reordered.map((i) => i.id).toList(),
    );
    if (!mounted) return;
    setState(() => _isUploading = false);
    if (result['success'] == true) {
      await _syncTrioFromServer(postId);
      ToastService().showSuccessGlobal('ترتیب تصاویر ذخیره شد');
    } else {
      setState(() => _trioImages = previous);
      _handleError(result);
    }
  }

  /// هم‌گام‌سازی ترتیب/تعداد تصاویر با سرور (best-effort).
  Future<void> _syncTrioFromServer(int postId) async {
    final result = await _service.getPost(postId);
    if (!mounted) return;
    if (result['success'] == true) {
      final post = result['data'];
      if (post is BlogPost) {
        setState(() => _trioImages = List.of(post.images));
      }
    }
  }

  // ── اعتبارسنجی فارسی (قانون #۶۶) ─────────────────────────────

  /// مسیر داخلی («/...»)، لینک http/https، یا تماس/ایمیل (tel:/mailto:) — قانون #۶۸
  bool _isValidLinkTarget(String value) =>
      value.startsWith('/') ||
      value.startsWith('http://') ||
      value.startsWith('https://') ||
      value.startsWith('tel:') ||
      value.startsWith('mailto:') ||
      value.startsWith('#');

  bool _validate() {
    _errors.clear();
    if (_titleCtrl.text.trim().isEmpty) {
      _errors['title'] = 'عنوان نمی‌تواند خالی باشد.';
    }
    switch (_type) {
      case ContentPresentationType.text:
        if (_bodyCtrl.text.trim().isEmpty) {
          _errors['body'] = 'متن نمی‌تواند خالی باشد.';
        }
        break;
      case ContentPresentationType.hero:
        final heroPlain = BlogHtmlDocument.plainText(
          blogDeltaToHtml(_editorCtrl.document.toDelta()),
        );
        if (heroPlain.trim().isEmpty) {
          _errors['body'] = 'متن نمی‌تواند خالی باشد.';
        }
        // برای هدر تازه تصویر الزامی است؛ ویرایش رکورد موجود بدون کاور قفل نمی‌شود
        // تا مدیر بتواند اول عنوان/متن را تنظیم کند و بعد تصویر بگذارد.
        if (_postId == null) {
          final hasHeroCover = _coverFile != null ||
              (_existingCoverUrl != null && _existingCoverUrl!.isNotEmpty);
          if (!hasHeroCover) {
            _errors['cover_image'] = 'لطفاً تصویر را انتخاب کنید.';
          }
        }
        break;
      case ContentPresentationType.cards:
        if (_section.key == 'web_contact_map') {
          if (_mapLat < -90 || _mapLat > 90 || _mapLng < -180 || _mapLng > 180) {
            _errors['map'] = 'مختصات انتخاب‌شده نامعتبر است.';
          } else if (!_mapHasMarker) {
            _errors['map'] = 'روی نقشه بزنید تا موقعیت دفتر را انتخاب کنید.';
          }
          break;
        }
        final firstLabel = _cardTextLabels.first;
        for (final row in _cardRows) {
          if (row.textCtrls.isEmpty ||
              row.textCtrls.first.text.trim().isEmpty) {
            _errors['cards'] =
                '«$firstLabel» هر کارت نمی‌تواند خالی باشد.';
            break;
          }
        }
        break;
      case ContentPresentationType.faq:
        if (_faqRows.isEmpty) {
          _errors['faq'] = 'حداقل یک سؤال اضافه کنید.';
        } else {
          for (final row in _faqRows) {
            if (row.questionCtrl.text.trim().isEmpty ||
                row.answerCtrl.text.trim().isEmpty) {
              _errors['faq'] = 'سؤال و پاسخ هر ردیف الزامی است.';
              break;
            }
          }
        }
        break;
      case ContentPresentationType.link:
        final link = _linkCtrl.text.trim();
        if (link.isEmpty) {
          _errors['link'] = 'لینک نمی‌تواند خالی باشد.';
        } else if (!_isValidLinkTarget(link)) {
          _errors['link'] = 'لینک واردشده معتبر نیست.';
        }
        break;
      case ContentPresentationType.image:
      case ContentPresentationType.banner:
        final hasCover = _coverFile != null ||
            (_existingCoverUrl != null && _existingCoverUrl!.isNotEmpty);
        if (!hasCover) {
          _errors['cover_image'] = 'لطفاً تصویر را انتخاب کنید.';
        }
        break;
      case ContentPresentationType.imageTrio:
        // قانون #۲۸/#۲۹/#۶۶: شمارش جایگاه‌ها فقط تصاویر نگه‌داشته‌شده است
        final total = _trioFilledSlots;
        if (total > _trioMaxSlots) {
          _errors['images'] =
              'حداکثر $_trioMaxSlots تصویر قابل ثبت است.';
        } else if (total == 0) {
          _errors['images'] = 'حداقل یک تصویر لازم است.';
        } else if (_trioRequiresAll && total < _trioMaxSlots) {
          _errors['images'] = 'هر سه تصویر باید انتخاب شوند.';
        }
        break;
      case ContentPresentationType.richText:
        break;
    }
    // CTA target (قانون #۶۸) — فقط وقتی بخش واقعاً دکمه دارد؛
    // در نوع «لینک» همین مقدار در فیلد لینک اعتبارسنجی می‌شود.
    final wantsCta = _section.needsCta && _type.needsCta;
    final target = wantsCta ? _ctaTargetCtrl.text.trim() : '';
    if (target.isNotEmpty && !_isValidLinkTarget(target)) {
      _errors['cta_target'] = 'لینک واردشده معتبر نیست.';
    }
    setState(() {});
    return _errors.isEmpty;
  }

  // ─ـ ساخت body بر اساس نوع محتوا ──────────────────────────────
  //
  /// `null` یعنی body نباید ارسال شود؛ محتوای موجود بخش خراب نمی‌شود
  /// (قانون #۹/#۱۲: فرم‌های faq/link دیگر '<p></p>' روی محتوا نمی‌نویسند).
  Future<String?> _buildBodyHtml() async {
    switch (_type) {
      case ContentPresentationType.text:
        return _plainToHtml(_bodyCtrl.text);
      case ContentPresentationType.hero:
        // همان ویرایشگر اخبار — HTML غنی برای توضیح هدر صفحه
        final raw = blogDeltaToHtml(_editorCtrl.document.toDelta());
        return BlogHtmlDocument.normalizeForStorage(raw);
      case ContentPresentationType.cards:
        if (_section.key == 'web_home_consultants') {
          return _pipeRowsToHtml(_selectedConsultantRows());
        }
        if (_section.key == 'web_contact_map') {
          final z = (_mapZoomPan?.zoomLevel ?? _mapZoom).round().clamp(1, 19);
          return _pipeRowsToHtml([
            [
              _mapLat.toStringAsFixed(6),
              _mapLng.toStringAsFixed(6),
              '$z',
            ],
          ]);
        }
        // ستون‌ها به همان ترتیب رجیستری نوشته می‌شوند (تصویر = مسیر رسانه)
        return _pipeRowsToHtml([
          for (final r in _cardRows)
            if (r.textCtrls.isNotEmpty &&
                r.textCtrls.first.text.trim().isNotEmpty)
              _cardCells(r),
        ]);
      case ContentPresentationType.faq:
        return _pipeRowsToHtml([
          for (final r in _faqRows)
            if (r.questionCtrl.text.trim().isNotEmpty ||
                r.answerCtrl.text.trim().isNotEmpty)
              [r.questionCtrl.text.trim(), r.answerCtrl.text.trim()],
        ]);
      case ContentPresentationType.richText:
        final raw = blogDeltaToHtml(_editorCtrl.document.toDelta());
        return BlogHtmlDocument.normalizeForStorage(raw);
      case ContentPresentationType.link:
        // لینک در `cta_target` ذخیره می‌شود؛ body دست‌نخورده می‌ماند
        return null;
      case ContentPresentationType.image:
      case ContentPresentationType.imageTrio:
      case ContentPresentationType.banner:
        return '<p></p>';
    }
  }

  /// ستون‌های یک کارت به همان ترتیب اعلام‌شده در رجیستری؛ ستون‌های خالی
  /// انتهایی نوشته نمی‌شوند تا ردیف‌های دو-ستونی قدیمی بدون تغییر بمانند.
  List<String> _cardCells(_CardRow row) {
    final fields = _section.rowFields;
    final cells = <String>[];
    if (fields.isEmpty) {
      // رجیستری ستونی اعلام نکرده: همان «عنوان|توضیح» (بدون تصویر)
      for (final c in row.textCtrls) {
        cells.add(c.text.trim());
      }
      return cells;
    }
    var text = 0;
    for (final f in fields) {
      if (f.isImage) {
        cells.add(row.imageValue);
      } else {
        cells.add(text < row.textCtrls.length
            ? row.textCtrls[text].text.trim()
            : '');
        text++;
      }
    }
    while (cells.isNotEmpty && cells.last.isEmpty) {
      cells.removeLast();
    }
    return cells;
  }

  /// کلید خطای عمومی سرور در `_errors` (نمایش در بنر بالای فرم)
  static const String _serverErrorKey = '_server';

  /// ساخت یا به‌روزرسانی پست (همان API بلاگ) و بازگرداندن id آن.
  /// `forImageUpload` فقط برای image_trio در حین افزودن تصویر استفاده می‌شود.
  Future<int?> _ensurePost({bool forImageUpload = false, String? bodyOverride}) async {
    final body = bodyOverride ?? await _buildBodyHtml();
    final categoryId = _categoryId;
    final key = _section.key;
    final sortOrder = _post?.sortOrder ?? 0;
    final existingId = _postId;

    // محدودهٔ نمایش از انتخاب فرم می‌آید؛ بک‌اند آن را هم در ایجاد و هم در
    // ویرایش اعمال می‌کند (داخل دامنهٔ دسترسی خود ادمین).
    final (scopeCenter, scopeRegion) = _scopeValues();

    final wantsCta = _section.needsCta && _type.needsCta;
    var ctaLabel = wantsCta ? _ctaLabelCtrl.text.trim() : null;
    // «لینک» فرم اختصاصی دارد و در همان cta_target ذخیره می‌شود (قانون #۱۲)
    var ctaTarget = _type == ContentPresentationType.link
        ? _linkCtrl.text.trim()
        : (wantsCta ? _ctaTargetCtrl.text.trim() : null);
    if (_section.key == 'web_contact_map') {
      final z = (_mapZoomPan?.zoomLevel ?? _mapZoom).round().clamp(1, 19);
      final label = _ctaLabelCtrl.text.trim();
      ctaLabel = label.isEmpty ? 'مشاهده در نقشه' : label;
      ctaTarget =
          'https://www.openstreetmap.org/?mlat=$_mapLat&mlon=$_mapLng#map=$z/$_mapLat/$_mapLng';
    }

    final title = _titleCtrl.text.trim().isEmpty && forImageUpload
        ? _section.title
        : _titleCtrl.text.trim();

    // متن‌های اتصال‌یافتهٔ HTML گاهی از title و گاهی از summary خوانده می‌شوند؛
    // اگر یکی خالی باشد، دیگری را کپی می‌کنیم تا ویرایش در سایت دیده شود.
    final isWebBound = _section.key.startsWith('web_') &&
        (RegExp(r'_[xyzr]\d+$').hasMatch(_section.key) ||
            RegExp(r'^web_common_\d+$').hasMatch(_section.key));
    var summary = _summaryCtrl.text.trim();
    if (isWebBound) {
      if (summary.isEmpty && title.isNotEmpty) summary = title;
      if (title.isEmpty && summary.isNotEmpty) {
        // title الزامی است؛ از summary پر می‌شود
      }
    }
    final effectiveTitle =
        title.isEmpty && isWebBound && summary.isNotEmpty ? summary : title;

    if (existingId == null) {
      final result = await _service.createPost(
        title: effectiveTitle,
        // body نبودِ محتوا یعنی «چیزی برای نوشتن نیست» — همان '<p></p>'
        body: body ?? '<p></p>',
        summary: summary,
        tagsText: 'محتوای ثابت',
        isActive: _isActive,
        publishAtIso: '',
        cover: _coverFile,
        // اگر تطبیق دسته ممکن نشد category ارسال نمی‌شود؛ بک‌اند آن را از
        // روی `key` خودکار ست می‌کند.
        category: categoryId,
        key: key,
        sortOrder: sortOrder,
        ctaLabel: ctaLabel,
        ctaTarget: ctaTarget,
        scopeCenter: scopeCenter,
        scopeRegion: scopeRegion,
      );
      if (result['success'] == true) {
        return (result['data'] as BlogPost).id;
      }
      _handleError(result);
      return null;
    }
    final result = await _service.updatePost(
      id: existingId,
      scopeCenter: scopeCenter,
      scopeRegion: scopeRegion,
      title: effectiveTitle,
      // null ⇒ فیلد body ارسال نمی‌شود و محتوای فعلی حفظ می‌گردد
      body: body,
      summary: summary,
      isActive: _isActive,
      cover: _coverFile,
      category: categoryId,
      key: key,
      sortOrder: sortOrder,
      ctaLabel: ctaLabel,
      ctaTarget: ctaTarget,
    );
    if (result['success'] == true) {
      // بک‌اند هنگام ویرایش ردیفِ محدودهٔ دیگر، نسخهٔ اختصاصی همین محدوده را
      // می‌سازد و همان را برمی‌گرداند؛ id جدید باید به کار رود تا آپلودهای
      // بعدی روی کپی بنشینند نه پیش‌فرض سراسری.
      final updated = result['data'];
      if (updated is BlogPost && updated.id != 0) return updated.id;
      return existingId;
    }
    _handleError(result);
    return null;
  }

  (int, int) _scopeValues() {
    if (_section.key.startsWith('web_')) return (-1, -1);
    switch (_scope) {
      case 'center':
        return (widget.centerId > 0 ? widget.centerId : -1, -1);
      case 'region':
        return (-1, widget.regionId > 0 ? widget.regionId : -1);
      default:
        return (-1, -1);
    }
  }

  /// خطای سرور: پیام فارسی `message` در حالت خطای دیالوگ نمایش داده می‌شود
  /// و خطاهای فیلدی روی کلید خودشان می‌نشینند (قانون #۷).
  void _handleError(Map<String, dynamic> result) {
    final message = (result['message'] ?? result['error'])?.toString().trim() ?? '';
    final errors = result['errors'];
    setState(() {
      _errors.remove(_serverErrorKey);
      if (errors is Map) {
        errors.forEach((k, v) {
          final list = v is List ? v : [v];
          _errors[k.toString()] = list.map((e) => e.toString()).join(' ');
        });
      }
      if (message.isNotEmpty) {
        _errors[_serverErrorKey] = message;
        ToastService().showErrorGlobal(message);
      } else {
        ToastService().showErrorGlobal('خطا در ذخیره محتوا');
      }
    });
  }

  // ── ذخیره نهایی (دکمهٔ «ذخیره» در فوتر شل این را صدا می‌زند) ──

  Future<void> submit() async {
    if (widget.busy.value) return;
    if (!_validate()) return;
    widget.busy.value = true;
    try {
      final postId = await _ensurePost();
      if (postId == null) {
        widget.busy.value = false;
        return;
      }
      _postId = postId;
      // اعتبارزدایی cache محتوای ثابت (سمت کلاینت)
      if (mounted) {
        try {
          Provider.of<StaticContentProvider>(context, listen: false).invalidate();
        } catch (_) {}
      }
      _coverFile = null;
      _coverBytes = null;
      _dirty = false; // ذخیره شد ⇒ تایید «تغییرات ذخیره‌نشده» لازم نیست
      ToastService().showSuccessGlobal('محتوای «${_section.title}» ذخیره شد');
      if (mounted) Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      final message = e.toString();
      widget.busy.value = false;
      setState(() => _errors[_serverErrorKey] = message);
      ToastService().showErrorGlobal('خطا در ذخیره محتوا');
    }
  }

  // ── بستن دیالوگ با تایید تغییرات ذخیره‌نشده (قانون #۱۰/#۱۷) ───

  Future<void> attemptClose() async {
    if (widget.busy.value) return;
    if (_dirty) {
      final leave = await DialogService().confirmAction(
        context: context,
        title: 'تغییرات ذخیره‌نشده',
        message: 'تغییرات ذخیره‌نشده‌ای وجود دارد. از خروج مطمئن هستید؟',
        confirmText: 'خروج',
        cancelText: 'انصراف',
        icon: Icons.warning_amber_rounded,
      );
      if (leave != true || !mounted) return;
    }
    if (mounted) Navigator.of(context, rootNavigator: true).pop(false);
  }

  // ============================================================
  // 🎨 رابط کاربری
  // ============================================================

  @override
  Widget build(BuildContext context) {
    // فرم فقط «body» است؛ هدر/فوتر/بستن از شل مشترک showAdminDialog می‌آید.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTypeInfo(),
          const SizedBox(height: 16),
          _buildServerError(),
          _buildContent(),
          const SizedBox(height: 8),
          _buildPublishSwitch(),
          _buildAdvanced(),
        ],
      ),
    );
  }

  /// بنر پیام فارسی سرور (قانون #۷) — به‌جای متن کلی «خطا در ذخیره محتوا»
  Widget _buildServerError() {
    final message = _errors[_serverErrorKey];
    if (message == null || message.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, size: 16, color: Colors.red),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: Colors.red,
                fontFamily: 'Vazirmatn',
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── توضیح بخش (عنوان و نوع محتوا در هدر شل نمایش داده می‌شوند) ──

  Widget _buildTypeInfo() {
    if (_section.description.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.tune_rounded, size: 16, color: context.primary700),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _section.description,
              style: TextStyle(
                fontSize: 12.5,
                color: context.onSurfaceVariant,
                fontFamily: 'Vazirmatn',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── محتوای فرم بر اساس نوع ──

  Widget _buildContent() {
    switch (_type) {
      case ContentPresentationType.text:
        return _textForm();
      case ContentPresentationType.richText:
        return _richTextForm();
      case ContentPresentationType.image:
        return _imageForm();
      case ContentPresentationType.imageTrio:
        return _imageTrioForm();
      case ContentPresentationType.banner:
        return _bannerForm();
      case ContentPresentationType.hero:
        return _heroForm();
      case ContentPresentationType.cards:
        if (_section.key == 'web_home_consultants') {
          return _consultantPickerForm();
        }
        if (_section.key == 'web_contact_map') {
          return _locationPickerForm();
        }
        return _cardsForm();
      case ContentPresentationType.faq:
        return _faqForm();
      case ContentPresentationType.link:
        return _linkForm();
    }
  }

  Widget _label(String text, {bool requiredMark = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
            fontSize: DialogKit.fieldLabelSize,
            fontWeight: FontWeight.w800,
            color: DialogKit.labelDark,
            fontFamily: DialogKit.font,
            height: 1.4,
          ),
          children: [
            TextSpan(text: text),
            if (requiredMark)
              const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
          ],
        ),
      ),
    );
  }

  InputDecoration _decoration({
    String? hint,
    IconData? prefixIcon,
    String? errorText,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: context.outline),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: context.onSurfaceVariant.withValues(alpha: 0.6),
        fontFamily: 'Vazirmatn',
      ),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, size: 18, color: context.onSurfaceVariant)
          : null,
      filled: true,
      fillColor: context.inputBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: context.primary600, width: 1.5),
      ),
      errorBorder: border.copyWith(
        borderSide: const BorderSide(color: Colors.red, width: 1.2),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
      errorText: errorText,
      errorStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? icon,
    String? errorKey,
    int maxLines = 1,
    bool ltr = false,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label, requiredMark: errorKey != null),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          minLines: maxLines == 1 ? 1 : 2,
          keyboardType: keyboardType,
          textAlign: ltr ? TextAlign.left : TextAlign.right,
          textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
            color: context.onSurface,
          ),
          decoration: _decoration(
            hint: hint,
            prefixIcon: icon,
            errorText: _errors[errorKey],
          ),
          onChanged: (_) {
            _markDirty();
            if (errorKey != null && _errors.containsKey(errorKey)) {
              setState(() => _errors.remove(errorKey));
            }
          },
        ),
      ],
    );
  }

  // ── ۱) متن ساده ──

  Widget _textForm() {
    final isWebBound = _section.key.startsWith('web_') &&
        (RegExp(r'_[xyzr]\d+$').hasMatch(_section.key) ||
            RegExp(r'^web_common_\d+$').hasMatch(_section.key));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _textField(
          controller: _titleCtrl,
          label: isWebBound ? 'متن نمایشی (عنوان)' : 'عنوان',
          hint: isWebBound
              ? 'متنی که در قالب HTML نشان داده می‌شود…'
              : 'عنوان این بخش...',
          icon: Icons.title_rounded,
          errorKey: 'title',
        ),
        const SizedBox(height: 16),
        if (isWebBound) ...[
          _textField(
            controller: _summaryCtrl,
            label: 'متن جایگزین (خلاصه)',
            hint: 'اگر قالب از فیلد خلاصه می‌خواند، اینجا را هم پر کنید…',
            icon: Icons.short_text_rounded,
            maxLines: 4,
          ),
          const SizedBox(height: 16),
        ],
        _textField(
          controller: _bodyCtrl,
          label: isWebBound ? 'متن بدنه (اختیاری)' : 'متن',
          hint: 'متن این بخش را وارد کنید...',
          errorKey: 'body',
          maxLines: 6,
        ),
      ],
    );
  }

  // ── ۲) متن غنی (همان ویرایشگر بلاگ — reuse) ──

  Widget _richTextForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _textField(
          controller: _titleCtrl,
          label: 'عنوان',
          hint: 'عنوان این بخش...',
          icon: Icons.title_rounded,
          errorKey: 'title',
        ),
        const SizedBox(height: 16),
        _label('متن کامل', requiredMark: true),
        BlogQuillEditor(
          controller: _editorCtrl,
          initialHtml: _post?.body,
          height: 320,
          errorText: _errors['body'],
          onChanged: (_) => _markDirty(),
        ),
      ],
    );
  }

  // ── ۳) تصویر ──

  Widget _imageForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _textField(
          controller: _titleCtrl,
          label: 'عنوان',
          hint: 'عنوان این تصویر...',
          icon: Icons.title_rounded,
          errorKey: 'title',
        ),
        const SizedBox(height: 16),
        _label('تصویر', requiredMark: true),
        _imagePickerArea(errorKey: 'cover_image'),
        const SizedBox(height: 16),
        _textField(
          controller: _summaryCtrl,
          label: 'متن جایگزین',
          hint: 'توضیح کوتاه تصویر (برای دسترسی‌پذیری)',
          icon: Icons.accessibility_new_rounded,
        ),
      ],
    );
  }

  /// ناحیه انتخاب/پیش‌نمایش تصویر شاخص (cover) — reuse شده توسط image/banner/hero
  Widget _imagePickerArea({String? errorKey}) {
    final hasImage = _coverFile != null ||
        (_existingCoverUrl != null && _existingCoverUrl!.isNotEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!hasImage)
          InkWell(
            onTap: _pickCoverImage,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 140,
              decoration: BoxDecoration(
                color: context.inputBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: errorKey != null && _errors.containsKey(errorKey)
                      ? Colors.red
                      : context.outline,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_outlined,
                      size: 40, color: context.onSurfaceVariant),
                  const SizedBox(height: 8),
                  Text(
                    'تصویری انتخاب نشده است',
                    style: TextStyle(
                      color: context.onSurfaceVariant,
                      fontFamily: 'Vazirmatn',
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'برای انتخاب تصویر کلیک کنید (حداکثر ۵ مگابایت)',
                    style: TextStyle(
                      color: context.onSurfaceVariant.withValues(alpha: 0.7),
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 160,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _coverFile != null
                      ? Image.memory(_coverBytes!, fit: BoxFit.cover)
                      : CachedNetImage(_existingCoverUrl!, fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: context.inputBackground,
                            child: Icon(Icons.broken_image_outlined, size: 40),
                          )),
                  PositionedDirectional(
                    end: 8,
                    bottom: 8,
                    child: Row(
                      children: [
                        _miniButton(
                          'تغییر تصویر',
                          Icons.swap_horiz_rounded,
                          _pickCoverImage,
                        ),
                        const SizedBox(width: 8),
                        _miniButton(
                          'حذف تصویر',
                          Icons.delete_outline_rounded,
                          () => setState(() {
                            _coverFile = null;
                            _coverBytes = null;
                            _existingCoverUrl = null;
                            _markDirty();
                          }),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (errorKey != null && _errors.containsKey(errorKey))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _errors[errorKey]!,
              style: const TextStyle(color: Colors.red, fontSize: 12, fontFamily: 'Vazirmatn'),
            ),
          ),
      ],
    );
  }

  Widget _miniButton(String label, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 11.5, fontFamily: 'Vazirmatn'),
            ),
          ],
        ),
      ),
    );
  }

  // ── ۴) مجموعه ۳ تصویر (همان PostImage gallery بلاگ) ──

  Widget _imageTrioForm() {
    final int maxSlots = _trioMaxSlots;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('تصاویر (حداکثر $maxSlots تصویر)', requiredMark: true),
        if (_errors.containsKey('images'))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _errors['images']!,
              style: const TextStyle(color: Colors.red, fontSize: 12, fontFamily: 'Vazirmatn'),
            ),
          ),
        SizedBox(
          height: 190,
          child: ReorderableListView.builder(
            scrollDirection: Axis.horizontal,
            buildDefaultDragHandles: false,
            itemCount: _trioImages.length + (_trioFilledSlots < maxSlots ? 1 : 0),
            onReorder: (oldIndex, newIndex) {
              if (oldIndex >= _trioImages.length) return;
              if (newIndex > _trioImages.length) newIndex = _trioImages.length;
              if (newIndex > oldIndex) newIndex -= 1;
              _moveTrioImage(oldIndex, newIndex - oldIndex);
            },
            itemBuilder: (context, i) {
              if (i >= _trioImages.length) {
                return KeyedSubtree(
                  key: const ValueKey('trio-add'),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    child: _trioAddSlot(_trioFilledSlots + 1),
                  ),
                );
              }
              return KeyedSubtree(
                key: ValueKey('trio-${_trioImages[i].id}'),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: _trioSlot(_trioImages[i], i),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'هر تصویر در جایگاه خود نمایش داده می‌شود. پیش‌نمایش مستقیماً از سرور است.',
          style: TextStyle(
            fontSize: 11.5,
            color: context.onSurfaceVariant.withValues(alpha: 0.8),
            fontFamily: 'Vazirmatn',
          ),
        ),
      ],
    );
  }

  Widget _trioSlot(BlogPostImage image, int index) {
    final url = MediaUrl.resolve(image.imageUrl);
    return SizedBox(
      width: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  height: 100,
                  width: double.infinity,
                  child: url != null
                      ? CachedNetImage(url, fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: context.inputBackground,
                            child: Icon(Icons.broken_image_outlined, size: 30),
                          ))
                      : Container(
                          color: context.inputBackground,
                          child: Icon(Icons.image_outlined, size: 30),
                        ),
                ),
              ),
              PositionedDirectional(
                top: 6,
                start: 6,
                child: ReorderableDragStartListener(
                  index: index,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.drag_indicator_rounded, size: 12, color: Colors.white),
                        const SizedBox(width: 2),
                        Text(
                          'تصویر ${index + 1}',
                          style: const TextStyle(color: Colors.white, fontSize: 10.5, fontFamily: 'Vazirmatn'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _miniButton2(
                  'تغییر',
                  Icons.swap_horiz_rounded,
                  _isUploading ? null : () => _replaceTrioImage(image),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _miniButton2(
                  'حذف',
                  Icons.delete_outline_rounded,
                  _isUploading ? null : () => _removeTrioImage(image),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _replaceTrioImage(BlogPostImage image) async {
    // حذف تصویر فعلی سپس انتخاب تصویر جدید در همان جایگاه
    await _removeTrioImage(image);
    if (!mounted) return;
    await _pickTrioImage(_trioImages.length);
  }

  Widget _trioAddSlot(int index) {
    return InkWell(
      onTap: _isUploading ? null : () => _pickTrioImage(index),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 150,
        height: 100,
        decoration: BoxDecoration(
          color: context.inputBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: context.outline),
        ),
        child: _isUploading
            ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)))
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_outlined, size: 28, color: context.onSurfaceVariant),
                  const SizedBox(height: 4),
                  Text(
                    'انتخاب تصویر $index',
                    style: TextStyle(
                      fontSize: 11,
                      color: context.onSurfaceVariant,
                      fontFamily: 'Vazirmatn',
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _miniButton2(String label, IconData icon, VoidCallback? onTap) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: context.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.outlineVariant),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 13,
              color: context.onSurfaceVariant
                  .withValues(alpha: enabled ? 1 : 0.35),
            ),
            const SizedBox(width: 3),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    color: context.onSurface.withValues(alpha: enabled ? 1 : 0.4),
                    fontFamily: 'Vazirmatn',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── ۵) بنر ──

  Widget _bannerForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('تصویر بنر', requiredMark: true),
        _imagePickerArea(errorKey: 'cover_image'),
        const SizedBox(height: 16),
        _textField(
          controller: _titleCtrl,
          label: 'عنوان',
          hint: 'عنوان بنر...',
          icon: Icons.title_rounded,
          errorKey: 'title',
        ),
        const SizedBox(height: 16),
        _textField(
          controller: _summaryCtrl,
          label: 'توضیح کوتاه',
          hint: 'توضیح کوتاه بنر...',
          maxLines: 2,
        ),
        const SizedBox(height: 16),
        _textField(
          controller: _ctaLabelCtrl,
          label: 'عنوان دکمه',
          hint: 'مثلاً مشاهده پلن‌ها',
          icon: Icons.smart_button_outlined,
        ),
        const SizedBox(height: 16),
        _textField(
          controller: _ctaTargetCtrl,
          label: 'لینک دکمه',
          hint: '/customer-dashboard/support یا https://...',
          icon: Icons.link_outlined,
          errorKey: 'cta_target',
          ltr: true,
        ),
        const SizedBox(height: 8),
        _ctaHint(),
      ],
    );
  }

  // ── ۶) بخش اصلی / هدر صفحه (Hero) ──
  // عنوان + زیرعنوان + متن غنی (ویرایشگر اخبار) + تصویر + دکمه

  Widget _heroForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _textField(
          controller: _titleCtrl,
          label: 'عنوان',
          hint: 'عنوان اصلی هدر...',
          icon: Icons.title_rounded,
          errorKey: 'title',
        ),
        const SizedBox(height: 16),
        _textField(
          controller: _summaryCtrl,
          label: 'زیرعنوان',
          hint: 'زیرعنوان کوتاه...',
          maxLines: 2,
        ),
        const SizedBox(height: 16),
        _label('متن هدر', requiredMark: true),
        BlogQuillEditor(
          controller: _editorCtrl,
          initialHtml: _post?.body,
          height: 280,
          errorText: _errors['body'],
          onChanged: (_) => _markDirty(),
        ),
        const SizedBox(height: 16),
        _label('تصویر هدر', requiredMark: _postId == null),
        _imagePickerArea(errorKey: 'cover_image'),
        if (_section.needsCta) ...[
          const SizedBox(height: 16),
          _textField(
            controller: _ctaLabelCtrl,
            label: 'عنوان دکمه',
            hint: 'مثلاً شروع همسان‌گزینی',
            icon: Icons.smart_button_outlined,
          ),
          const SizedBox(height: 16),
          _textField(
            controller: _ctaTargetCtrl,
            label: 'لینک دکمه',
            hint: '/customer-dashboard یا https://...',
            icon: Icons.link_outlined,
            errorKey: 'cta_target',
            ltr: true,
          ),
          const SizedBox(height: 8),
          _ctaHint(),
        ],
      ],
    );
  }

  Widget _ctaHint() {
    return Text(
      'برای مسیر داخلی از «/» شروع کنید. برای لینک خارجی از «https://» استفاده کنید.',
      style: TextStyle(
        fontSize: 11.5,
        color: context.onSurfaceVariant.withValues(alpha: 0.8),
        fontFamily: 'Vazirmatn',
      ),
    );
  }

  Future<void> _loadConsultantCandidates() async {
    setState(() => _loadingConsultants = true);
    try {
      final res = await ApiClient().dio.get(
        '/api/site/consultant-candidates/',
        queryParameters: {
          'center_id': widget.centerId,
          'region_id': widget.regionId,
        },
      );
      final data = res.data is Map ? res.data as Map : const {};
      final payload = data['data'] is Map ? data['data'] as Map : data;
      final list = (payload['results'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final candidateIds = <int>{
        for (final c in list)
          if (int.tryParse('${c['id']}') != null) int.parse('${c['id']}'),
      };
      // انتخاب قبلی از body — فقط شناسه‌هایی که هنوز در فهرست کاندیدا هستند
      // (در غیر این صورت تیک‌ها خالی می‌مانند ولی سقف ۴ نفر پر می‌شود)
      final selected = <int>{};
      for (final row in _pipeRowsFromHtml(_post?.body)) {
        for (final cell in row.reversed) {
          final id = int.tryParse(cell.trim());
          if (id != null && id > 0 && candidateIds.contains(id)) {
            selected.add(id);
            break;
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _consultantCandidates = list;
        _selectedConsultantIds
          ..clear()
          ..addAll(selected.take(4));
        _loadingConsultants = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingConsultants = false);
      ToastService().showErrorGlobal('دریافت فهرست مشاوران ممکن نشد.');
    }
  }

  static const _consultantDefaultAvatars = [
    'assets/images/consultants/default-01.jpg',
    'assets/images/consultants/default-02.jpg',
    'assets/images/consultants/default-03.jpg',
    'assets/images/consultants/default-04.jpg',
  ];

  List<List<String>> _selectedConsultantRows() {
    final byId = {
      for (final c in _consultantCandidates)
        if (c['id'] is int)
          c['id'] as int: c
        else if (int.tryParse('${c['id']}') != null)
          int.parse('${c['id']}'): c,
    };
    final rows = <List<String>>[];
    var index = 0;
    for (final id in _selectedConsultantIds.take(4)) {
      final c = byId[id];
      final fallback =
          _consultantDefaultAvatars[index % _consultantDefaultAvatars.length];
      index++;
      if (c == null) {
        rows.add([fallback, '', '', '$id']);
        continue;
      }
      final avatar = (c['avatar_url'] ?? '').toString().trim();
      rows.add([
        avatar.isEmpty ? fallback : avatar,
        (c['public_display_name'] ?? c['full_name'] ?? '').toString(),
        (c['specialty'] ?? '').toString(),
        '$id',
      ]);
    }
    return rows;
  }

  void _hydrateMapFromBody(String? body) {
    final rows = _pipeRowsFromHtml(body);
    if (rows.isEmpty) return;
    final cells = rows.first;
    final lat = double.tryParse(cells.isNotEmpty ? cells[0] : '');
    final lng = double.tryParse(cells.length > 1 ? cells[1] : '');
    final zoom = double.tryParse(cells.length > 2 ? cells[2] : '');
    if (lat != null) _mapLat = lat;
    if (lng != null) _mapLng = lng;
    if (zoom != null && zoom > 0) _mapZoom = zoom.clamp(1, 19);
    _mapHasMarker = lat != null && lng != null;
  }

  void _initMapPicker() {
    _mapTileCtrl = MapTileLayerController();
    _mapZoomPan = _TapMapZoomPanBehavior(
      onMapTap: _onMapTap,
      zoomLevel: _mapZoom.clamp(1, 19),
      focalLatLng: MapLatLng(_mapLat, _mapLng),
      minZoomLevel: 3,
      maxZoomLevel: 19,
      enableDoubleTapZooming: true,
    );
    // Syncfusion TileLayer نباید در همان فریمِ اولِ دیالوگ mount شود
    // (Theme.of قبل از اتمام initState لایه باعث کرش می‌شود).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _mapLayerReady = true);
    });
  }

  void _onMapTap(Offset local) {
    final ctrl = _mapTileCtrl;
    if (ctrl == null || !_mapLayerReady) return;
    final pos = ctrl.pixelToLatLng(local);
    setState(() {
      _mapLat = pos.latitude;
      _mapLng = pos.longitude;
      _mapZoom = _mapZoomPan?.zoomLevel ?? _mapZoom;
      _mapHasMarker = true;
      _markDirty();
    });
    // بعد از rebuild لایه، پین را تازه کن (نه داخل build/initState)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _mapTileCtrl == null) return;
      final c = _mapTileCtrl!;
      if (c.markersCount > 0) c.clearMarkers();
      c.insertMarker(0);
    });
  }

  Widget _locationPickerForm() {
    final zoomPan = _mapZoomPan;
    final tileCtrl = _mapTileCtrl;
    final borderColor =
        _errors.containsKey('map') ? Colors.red : context.outlineVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _textField(
          controller: _titleCtrl,
          label: 'عنوان بخش',
          hint: 'موقعیت روی نقشه',
          icon: Icons.title_rounded,
          errorKey: 'title',
        ),
        const SizedBox(height: 12),
        _textField(
          controller: _summaryCtrl,
          label: 'آدرس نمایشی (اختیاری)',
          hint: 'تهران، …',
          icon: Icons.place_outlined,
          maxLines: 2,
        ),
        const SizedBox(height: 12),
        _textField(
          controller: _ctaLabelCtrl,
          label: 'متن دکمهٔ نقشه',
          hint: 'مشاهده در نقشه',
          icon: Icons.smart_button_outlined,
        ),
        const SizedBox(height: 12),
        Text(
          'روی نقشه بزنید تا پین موقعیت دفتر جابه‌جا شود؛ زوم با چرخ موس یا دابل‌تپ.',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12.5,
            color: context.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        if (_errors.containsKey('map'))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _errors['map']!,
              style: const TextStyle(
                color: Colors.red,
                fontSize: 12,
                fontFamily: 'Vazirmatn',
              ),
            ),
          ),
        Container(
          height: 320,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: (!_mapLayerReady || zoomPan == null || tileCtrl == null)
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
              : SfMaps(
                  layers: <MapLayer>[
                    MapTileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      controller: tileCtrl,
                      zoomPanBehavior: zoomPan,
                      initialFocalLatLng: MapLatLng(_mapLat, _mapLng),
                      initialZoomLevel: _mapZoom.round().clamp(1, 19),
                      initialMarkersCount: _mapHasMarker ? 1 : 0,
                      markerBuilder: (BuildContext _, int index) {
                        // رنگ ثابت (بدون Theme.of) تا initState لایهٔ کاشی نشکند
                        return MapMarker(
                          latitude: _mapLat,
                          longitude: _mapLng,
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: _kMapPinColor,
                            size: 36,
                          ),
                        );
                      },
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 10),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            'lat: ${_mapLat.toStringAsFixed(5)}   lng: ${_mapLng.toStringAsFixed(5)}   zoom: ${(_mapZoomPan?.zoomLevel ?? _mapZoom).toStringAsFixed(0)}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: context.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _consultantPickerForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _textField(
          controller: _titleCtrl,
          label: 'عنوان بخش',
          hint: 'مشاوران مرکز',
          icon: Icons.title_rounded,
          errorKey: 'title',
        ),
        const SizedBox(height: 12),
        Text(
          'حداکثر ۴ نفر از کاربران با نقش واسط/مشاور گردش‌کار این مرکز را انتخاب کنید. '
          '(انتخاب‌شده: ${_selectedConsultantIds.length} از ۴)',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12.5,
            color: context.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        if (_loadingConsultants)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else if (_consultantCandidates.isEmpty)
          Text(
            'کاربری با نقش واسط/مشاور برای این مرکز پیدا نشد.',
            style: TextStyle(fontFamily: 'Vazirmatn', color: context.onSurfaceVariant),
          )
        else
          ..._consultantCandidates.map((c) {
            final id = int.tryParse('${c['id']}') ?? 0;
            if (id <= 0) return const SizedBox.shrink();
            final selected = _selectedConsultantIds.contains(id);
            final name = (c['public_display_name'] ?? c['full_name'] ?? '').toString();
            final specialty = (c['specialty'] ?? '').toString();
            return CheckboxListTile(
              value: selected,
              onChanged: (v) {
                setState(() {
                  if (v == true) {
                    if (_selectedConsultantIds.length >= 4 && !selected) {
                      ToastService().showErrorGlobal('حداکثر ۴ مشاور قابل انتخاب است.');
                      return;
                    }
                    _selectedConsultantIds.add(id);
                  } else {
                    _selectedConsultantIds.remove(id);
                  }
                  _markDirty();
                });
              },
              title: Text(name, style: const TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700)),
              subtitle: specialty.isEmpty
                  ? null
                  : Text(specialty, style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12)),
              controlAffinity: ListTileControlAffinity.leading,
            );
          }),
        const SizedBox(height: 12),
        _textField(
          controller: _ctaLabelCtrl,
          label: 'متن دکمه کارت',
          hint: 'مشاهده پروفایل',
          icon: Icons.smart_button_rounded,
        ),
        const SizedBox(height: 8),
        Text(
          'هر کارت مستقیم به پروفایل همان مشاور لینک می‌شود؛ نیازی به لینک جدا نیست.',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            color: context.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  // ── ۷) کارت‌ها (تکرارشونده) ──

  Widget _cardsForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _textField(
          controller: _titleCtrl,
          label: 'عنوان بخش',
          hint: 'عنوان این مجموعه...',
          icon: Icons.title_rounded,
          errorKey: 'title',
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _label('کارت‌ها'),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    final maxItems = _section.maxItems;
                    if (maxItems > 0 && _cardRows.length >= maxItems) {
                      ToastService().showErrorGlobal(
                        'حداکثر $maxItems مورد قابل ثبت است.',
                      );
                      return;
                    }
                    setState(() {
                      _cardRows.insert(
                        0,
                        _CardRow(textCount: _cardTextLabels.length),
                      );
                      _markDirty();
                    });
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(
                    _section.maxItems > 0
                        ? 'افزودن کارت (${_cardRows.length}/${_section.maxItems})'
                        : 'افزودن کارت',
                    style: const TextStyle(fontFamily: 'Vazirmatn'),
                  ),
                ),
              ],
            ),
          ],
        ),
        if (_errors.containsKey('cards'))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _errors['cards']!,
              style: const TextStyle(color: Colors.red, fontSize: 12, fontFamily: 'Vazirmatn'),
            ),
          ),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: _cardRows.length,
          onReorder: (oldIndex, newIndex) {
            setState(() {
              if (newIndex > oldIndex) newIndex -= 1;
              final item = _cardRows.removeAt(oldIndex);
              _cardRows.insert(newIndex, item);
              _markDirty();
            });
          },
          itemBuilder: (context, i) => KeyedSubtree(
            key: ValueKey('card-row-$i-${identityHashCode(_cardRows[i])}'),
            child: _cardRowTile(i, _cardRows[i]),
          ),
        ),
        if (_cardHasImage)
          Text(
            'تصویر هر کارت با انتخاب فایل آپلود می‌شود؛ لینک را تایپ نکنید.',
            style: TextStyle(
              fontSize: 11.5,
              color: context.onSurfaceVariant.withValues(alpha: 0.8),
              fontFamily: 'Vazirmatn',
            ),
          ),
        if (_cardRows.isEmpty)
          Text(
            'هنوز کارتی اضافه نشده است. روی «افزودن کارت» بزنید.',
            style: TextStyle(
              fontSize: 12.5,
              color: context.onSurfaceVariant,
              fontFamily: 'Vazirmatn',
            ),
          ),
      ],
    );
  }

  Widget _cardRowTile(int index, _CardRow row) {
    final labels = _cardTextLabels;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.inputBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(top: 8, left: 2, right: 4),
              child: Icon(Icons.drag_indicator_rounded, color: context.onSurfaceVariant),
            ),
          ),
          // ستون تصویر: input واقعی تصویر (انتخاب فایل + آپلود)، نه لینک
          if (_cardHasImage) ...[
            _cardImageField(row),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              children: [
                for (int i = 0; i < row.textCtrls.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  TextFormField(
                    controller: row.textCtrls[i],
                    maxLines: i == 0 ? 1 : 2,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13.5, color: context.onSurface),
                    decoration: _decoration(
                      hint: i < labels.length ? labels[i] : null,
                    ),
                    onChanged: (_) => _markDirty(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'حذف',
            onPressed: () => setState(() {
              row.dispose();
              _cardRows.removeAt(index);
              _markDirty();
            }),
            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red),
          ),
        ],
      ),
    );
  }

  /// input تصویر یک کارت: پیش‌نمایش + انتخاب فایل (آپلود واقعی روی سرور).
  /// خروجی آپلود همان endpoint تصویر inline بلاگ است، پس برای ساخت ردیف
  /// لازم نیست پست از قبل وجود داشته باشد و تصویر به پست گره نمی‌خورد.
  Widget _cardImageField(_CardRow row) {
    final path = row.imageValue;
    final url = path.isEmpty ? null : MediaUrl.resolve(path);
    return SizedBox(
      width: 92,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: _isUploading ? null : () => _pickCardImage(row),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 92,
              decoration: BoxDecoration(
                color: context.inputBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: url == null ? context.outline : context.outlineVariant,
                ),
              ),
              child: url == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 24,
                          color: context.onSurfaceVariant,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'انتخاب تصویر',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: context.onSurfaceVariant,
                            fontFamily: 'Vazirmatn',
                          ),
                        ),
                      ],
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: CachedNetImage(
                            url,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.broken_image_outlined,
                              color: context.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (_isUploading)
                          const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
          if (url != null)
            TextButton(
              onPressed: _isUploading ? null : () => _clearCardImage(row),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 2),
                foregroundColor: Colors.red,
              ),
              child: const Text(
                'حذف تصویر',
                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 10.5),
              ),
            ),
        ],
      ),
    );
  }

  /// انتخاب و آپلود تصویر یک کارت (jpg/png/gif/webp/svg، حداکثر ۵ مگابایت).
  Future<void> _pickCardImage(_CardRow row) async {
    if (_isUploading) return;
    final file = await _pickValidatedImage();
    if (file == null) return;
    setState(() => _isUploading = true);
    try {
      final result = await _service.uploadInlineImage(file);
      if (!mounted) return;
      setState(() => _isUploading = false);
      if (result['success'] == true) {
        final path = _mediaPath(result['data']?.toString() ?? '');
        if (path.isEmpty) {
          ToastService().showErrorGlobal('سرور آدرس تصویر را برنگرداند');
          return;
        }
        setState(() {
          row.imageCtrl.text = path;
          _markDirty();
        });
        ToastService().showSuccessGlobal('تصویر با موفقیت آپلود شد');
      } else {
        _handleError(result);
      }
    } catch (_) {
      if (mounted) setState(() => _isUploading = false);
      ToastService().showErrorGlobal('آپلود تصویر ناموفق بود');
    }
  }

  /// برداشتن ارجاع تصویر از ردیف (فایل آپلودشده روی سرور می‌ماند — همان
  /// سیاست تصویر inline در ویرایشگر بلاگ). ذخیرهٔ ردیف، ستون را پاک می‌کند.
  void _clearCardImage(_CardRow row) {
    setState(() {
      row.imageCtrl.clear();
      _markDirty();
    });
  }

  // ── ۸) مجموعه سؤال و پاسخ (قانون #۹) ──

  Widget _faqForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _textField(
          controller: _titleCtrl,
          label: 'عنوان بخش',
          hint: 'عنوان این مجموعه...',
          icon: Icons.title_rounded,
          errorKey: 'title',
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _label('سؤال و پاسخ‌ها'),
            TextButton.icon(
              onPressed: () => setState(() {
                _faqRows.insert(0, _FaqRow());
                _markDirty();
              }),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('افزودن سؤال',
                  style: TextStyle(fontFamily: 'Vazirmatn')),
            ),
          ],
        ),
        if (_errors.containsKey('faq'))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _errors['faq']!,
              style: const TextStyle(
                  color: Colors.red, fontSize: 12, fontFamily: 'Vazirmatn'),
            ),
          ),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: _faqRows.length,
          onReorder: (oldIndex, newIndex) {
            setState(() {
              if (newIndex > oldIndex) newIndex -= 1;
              final item = _faqRows.removeAt(oldIndex);
              _faqRows.insert(newIndex, item);
              _markDirty();
            });
          },
          itemBuilder: (context, i) => KeyedSubtree(
            key: ValueKey('faq-row-$i-${identityHashCode(_faqRows[i])}'),
            child: _faqRowTile(i, _faqRows[i]),
          ),
        ),
        if (_faqRows.isEmpty)
          Text(
            'هنوز سؤالی اضافه نشده است. روی «افزودن سؤال» بزنید.',
            style: TextStyle(
              fontSize: 12.5,
              color: context.onSurfaceVariant,
              fontFamily: 'Vazirmatn',
            ),
          ),
      ],
    );
  }

  Widget _faqRowTile(int index, _FaqRow row) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.inputBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(top: 8, left: 2, right: 4),
              child: Icon(Icons.drag_indicator_rounded, color: context.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                TextFormField(
                  controller: row.questionCtrl,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13.5,
                      color: context.onSurface),
                  decoration: _decoration(hint: 'سؤال'),
                  onChanged: (_) => _markDirty(),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: row.answerCtrl,
                  maxLines: 3,
                  minLines: 2,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13.5,
                      color: context.onSurface),
                  decoration: _decoration(hint: 'پاسخ'),
                  onChanged: (_) => _markDirty(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'حذف',
            onPressed: () => setState(() {
              row.dispose();
              _faqRows.removeAt(index);
              _markDirty();
            }),
            icon: const Icon(Icons.delete_outline_rounded,
                size: 18, color: Colors.red),
          ),
        ],
      ),
    );
  }

  // ── ۹) لینک (قانون #۱۱/#۱۲) ──

  Widget _linkForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _textField(
          controller: _titleCtrl,
          label: 'عنوان',
          hint: 'عنوان این لینک...',
          icon: Icons.title_rounded,
          errorKey: 'title',
        ),
        const SizedBox(height: 16),
        _textField(
          controller: _linkCtrl,
          label: 'لینک',
          hint: '/pages/about  یا  https://example.com',
          icon: Icons.link_rounded,
          errorKey: 'link',
          ltr: true,
        ),
        const SizedBox(height: 8),
        Text(
          'برای مسیر داخلی از / شروع کنید. برای لینک خارجی از https:// استفاده کنید.',
          style: TextStyle(
            fontSize: 11.5,
            color: context.onSurfaceVariant.withValues(alpha: 0.8),
            fontFamily: 'Vazirmatn',
          ),
        ),
      ],
    );
  }

  // ── سوییچ انتشار (قانون #۶۱) ──

  Widget _buildPublishSwitch() {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: context.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(_isActive ? Icons.check_circle_rounded : Icons.edit_note_rounded,
                size: 20, color: _isActive ? Colors.green : context.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _isActive ? 'منتشر شده' : 'پیش‌نویس',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: context.onSurface,
                  fontFamily: 'Vazirmatn',
                ),
              ),
            ),
            Switch(
              value: _isActive,
              onChanged: (v) => setState(() {
                _isActive = v;
                _markDirty();
              }),
            ),
          ],
        ),
      ),
    );
  }

  // ── تنظیمات پیشرفته (قانون #۶۹/#۷۰) ──

  Widget _buildAdvanced() {
    // محدوده نمایش فقط هنگام «ایجاد» قابل انتخاب است (update آن را نادیده
    // می‌گیرد)؛ در ویرایش، scope فعلی فقط نمایش داده می‌شود.
    // کلیدهای web_* همیشه سراسری‌اند — UI محدوده برایشان نشان داده نمی‌شود.
    if (_section.key.startsWith('web_')) return const SizedBox.shrink();
    final hasCenter = widget.centerId > 0;
    final hasRegion = widget.regionId > 0;
    if (_postId != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          _scopeReadOnly(),
        ],
      );
    }
    if (!hasCenter && !hasRegion) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        InkWell(
          onTap: () => setState(() => _showAdvanced = !_showAdvanced),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Icon(_showAdvanced ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                    size: 18, color: context.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(
                  'تنظیمات پیشرفته',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: context.onSurfaceVariant,
                    fontFamily: 'Vazirmatn',
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_showAdvanced)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: _scopeDropdown(hasCenter, hasRegion),
          ),
      ],
    );
  }

  Widget _scopeReadOnly() {
    final current = _post;
    // نسخهٔ همین محدوده وجود ندارد ولی ردیفی از محدودهٔ بالاتر نمایش داده
    // می‌شود → ذخیره، کپی اختصاصی می‌سازد (record مبدأ تغییر نمی‌کند).
    final willCopy = _section.overridePost == null && current != null;
    final text = willCopy
        ? 'این محتوا پیش‌فرض «${current.scopeLabel}» است و فقط قابل مشاهده '
              'است؛ با ذخیره، نسخهٔ اختصاصی محدودهٔ شما ساخته می‌شود و '
              'متن اصلی دست‌نخورده می‌ماند.'
        : current != null
            ? 'محدودهٔ این محتوا: ${current.scopeLabel} — با ویرایش جابه‌جا '
              'نمی‌شود.'
            : 'این محتوا برای محدودهٔ فعلی شما ذخیره می‌شود.';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          color: context.onSurfaceVariant.withValues(alpha: 0.8),
          fontFamily: 'Vazirmatn',
        ),
      ),
    );
  }

  Widget _scopeDropdown(bool hasCenter, bool hasRegion) {
    final options = <(String, String)>[
      ('global', 'نمایش برای همه مراکز'),
      if (hasCenter) ('center', 'فقط مرکز فعلی'),
      if (hasRegion) ('region', 'فقط موسسه فعلی'),
    ];
    return Row(
      children: [
        Text(
          'محدوده نمایش: ',
          style: TextStyle(fontSize: 12.5, color: context.onSurfaceVariant, fontFamily: 'Vazirmatn'),
        ),
        Expanded(
          child: DropdownButton<String>(
            value: _scope,
            isExpanded: true,
            items: options
                .map((o) => DropdownMenuItem(
                      value: o.$1,
                      child: Text(o.$2, style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13)),
                    ))
                .toList(),
            onChanged: (v) {
              if (v == null) return;
              setState(() {
                _scope = v;
                _markDirty();
              });
            },
          ),
        ),
      ],
    );
  }

}

/// یک ردیف کارت برای بخش‌های «مجموعه کارت».
///
/// ستون‌های متنی از رجیستری می‌آیند («عنوان|توضیح»، «نام|سمت»، …) و ستون
/// تصویر — اگر رجیستری آن را kind=image اعلام کند — با **آپلود فایل** پر
/// می‌شود: `imageCtrl` همان مسیر رسانه‌ی برگشتی از سرور را نگه می‌دارد و در
/// همان خانهٔ ردیف pipe ذخیره می‌شود (مدیر دیگر لینک تصویر تایپ نمی‌کند).
class _CardRow {
  final List<TextEditingController> textCtrls;
  final TextEditingController imageCtrl = TextEditingController();

  _CardRow({
    required int textCount,
    List<String> texts = const [],
    String? image,
  }) : textCtrls = [
        for (var i = 0; i < textCount; i++) TextEditingController(),
      ] {
    for (var i = 0; i < textCtrls.length && i < texts.length; i++) {
      textCtrls[i].text = texts[i];
    }
    imageCtrl.text = image ?? '';
  }

  /// مقدار ستون تصویر (مسیر رسانه) — خالی یعنی تصویری انتخاب نشده.
  String get imageValue => imageCtrl.text.trim();

  void dispose() {
    for (final c in textCtrls) {
      c.dispose();
    }
    imageCtrl.dispose();
  }
}

/// یک ردیف سؤال و پاسخ (سؤال|پاسخ) برای بخش‌های از نوع «مجموعه سؤال و پاسخ».
class _FaqRow {
  final TextEditingController questionCtrl = TextEditingController();
  final TextEditingController answerCtrl = TextEditingController();

  _FaqRow({String question = '', String answer = ''}) {
    questionCtrl.text = question;
    answerCtrl.text = answer;
  }

  void dispose() {
    questionCtrl.dispose();
    answerCtrl.dispose();
  }
}

typedef _MapTapCallback = void Function(Offset localPosition);

/// زوم/پن نقشه + تشخیص تک‌ضرب (بدون جابه‌جایی) برای انتخاب پین.
class _TapMapZoomPanBehavior extends MapZoomPanBehavior {
  _TapMapZoomPanBehavior({
    required this.onMapTap,
    super.zoomLevel,
    super.focalLatLng,
    super.minZoomLevel,
    super.maxZoomLevel,
    super.enableDoubleTapZooming,
  });

  final _MapTapCallback onMapTap;
  Offset? _pointerDown;
  bool _dragged = false;

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerDownEvent) {
      _pointerDown = event.localPosition;
      _dragged = false;
    } else if (event is PointerMoveEvent && _pointerDown != null) {
      if ((event.localPosition - _pointerDown!).distance > 10) {
        _dragged = true;
      }
    } else if (event is PointerUpEvent) {
      if (!_dragged) {
        onMapTap(event.localPosition);
      }
      _pointerDown = null;
      _dragged = false;
    }
    super.handleEvent(event);
  }
}

