// lib/app/pages/blog/blog_create_desktop_view.dart
//
// «ایجاد / ویرایش خبر» — طراحی دسکتاپ RTL فارسی
// ✅ متصل به API بک‌اند:
//    - postId == null → ایجاد (POST /api/blog/posts/ با multipart)
//    - postId != null → ویرایش (PATCH)
//    - گالری و پیوست در هر دو حالت: در ویرایش بی‌درنگ آپلود می‌شوند و در
//      ایجاد در فرم نگه داشته شده بعد از ساخت خبر آپلود می‌شوند
//    - دسته‌بندی‌ها از API، تاریخ شمسی → ISO، تگ‌ها → tags_text
//    - خطاهای فیلدی سرور زیر inputها نمایش داده می‌شوند

import 'dart:typed_data';

import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static_content.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/blog/models/blog_html_document.dart';
import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/matchmaking_form_widgets.dart'
    show JalaliDateTimePickerDialog;
import 'package:smart_admin_app/app/admin/features/blog/pages/blog_quill_editor.dart';

// محدودیت‌های فایل — هم‌راستا با بک‌اند
const int _maxImageSize = 5 * 1024 * 1024; // 5MB
const Set<String> _allowedImageExtensions = {
  '.jpg', '.jpeg', '.png', '.gif', '.webp', '.svg',
};

String _fileExt(String name) {
  final i = name.lastIndexOf('.');
  return i < 0 ? '' : name.substring(i).toLowerCase();
}

String _formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(bytes < 10 * 1024 ? 1 : 0)} KB';
  }
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

String _displayNameOf(String? name, {String fallback = 'فایل'}) {
  final t = (name ?? '').trim();
  return t.isEmpty ? fallback : t;
}

/// پیوست محلی قبل از آپلود — نام و حجم برای نمایش در UI
class _PendingAttachment {
  const _PendingAttachment({
    required this.file,
    required this.displayName,
    this.sizeBytes,
  });

  final XFile file;
  final String displayName;
  final int? sizeBytes;
}

// ============================================================
// 🎛 State فرم
// ============================================================

class _NewsCreateFormState extends ChangeNotifier {
  final formKey = GlobalKey<FormState>();

  final titleCtrl = TextEditingController();
  final summaryCtrl = TextEditingController();
  final tagsCtrl = TextEditingController();
  final dateCtrl = TextEditingController();
  final expireCtrl = TextEditingController();
  // فیلدهای محتوای ثابت (نمایش شرطی بر اساس دسته — همان فرم بلاگ)
  final contentKeyCtrl = TextEditingController();
  final sortOrderCtrl = TextEditingController(text: '0');
  final ctaLabelCtrl = TextEditingController();
  final ctaTargetCtrl = TextEditingController();

  // تاریخ انتشار اختیاری است؛ خالی = انتشار فوری (بک‌اند «اکنون» می‌گذارد)
  DateTime? publishAt;
  DateTime? expireAt;
  int? parentCategoryId;
  int? subCategoryId;
  bool publishEnabled = true;

  XFile? coverFile;
  Uint8List? coverBytes;
  String? existingCoverUrl;

  static String formatJalali(DateTime dt) {
    final j = Jalali.fromDateTime(dt);
    final datePart =
        '${j.year}/${j.month.toString().padLeft(2, '0')}/${j.day.toString().padLeft(2, '0')}';
    final timePart =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    return '$datePart — $timePart'.toPersianDigit();
  }

  String get dateText =>
      publishAt == null ? '' : formatJalali(publishAt!);

  String get expireText => expireAt == null ? '' : formatJalali(expireAt!);

  int? get selectedCategoryId =>
      subCategoryId ?? parentCategoryId;

  String? Function(String?) requiredValidator(String message) =>
      (String? v) => (v == null || v.trim().isEmpty) ? message : null;

  @override
  void dispose() {
    titleCtrl.dispose();
    summaryCtrl.dispose();
    tagsCtrl.dispose();
    dateCtrl.dispose();
    expireCtrl.dispose();
    contentKeyCtrl.dispose();
    sortOrderCtrl.dispose();
    ctaLabelCtrl.dispose();
    ctaTargetCtrl.dispose();
    super.dispose();
  }
}

// ============================================================
// 🖥 صفحه اصلی
// ============================================================

class BlogCreateDesktopView extends StatefulWidget {
  const BlogCreateDesktopView({super.key, this.postId});

  /// اگر مقدار داشته باشد صفحه در حالت «ویرایش» باز می‌شود.
  final int? postId;

  @override
  State<BlogCreateDesktopView> createState() => _BlogCreateDesktopViewState();
}

class _BlogCreateDesktopViewState extends State<BlogCreateDesktopView> {
  final _NewsCreateFormState _st = _NewsCreateFormState();
  final BlogService _service = BlogService();
  final ImagePicker _picker = ImagePicker();
  final QuillController _editorController = QuillController(
    document: Document.fromDelta(blogHtmlToDelta('')),
    selection: const TextSelection.collapsed(offset: 0),
  );
  final TextEditingController _categorySearchCtrl = TextEditingController();

  bool get _isEdit => widget.postId != null;

  List<BlogCategory> _categories = const [];
  bool _loadingCategories = true;
  bool _loadingPost = false;
  bool _submitting = false;

  // گالری / پیوست‌ها — رکوردهای سرور (فقط حالت ویرایش)
  List<BlogPostImage> _images = const [];
  List<BlogPostAttachment> _attachments = const [];
  bool _uploadingMedia = false;

  // فایل‌های انتخاب‌شده در حالت ایجاد — بعد از گرفتن شناسهٔ خبر آپلود می‌شوند
  final List<XFile> _pendingImages = [];
  final List<_PendingAttachment> _pendingAttachments = [];

  // خطاهای فیلدی سرور
  Map<String, String> _fieldErrors = {};

  // HTML اولیه برای Editor در حالت ویرایش (چون WebView async لود می‌شود)
  String? _initialBodyHtml;

  String? _errorFor(String field) => _fieldErrors[field];

  void _clearError(String field) {
    if (_fieldErrors.containsKey(field)) {
      setState(() {
        _fieldErrors = Map<String, String>.from(_fieldErrors)..remove(field);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bootstrap();
    });
  }

  Future<void> _bootstrap() async {
    await _loadCategories();
    if (_isEdit && mounted) await _loadPost();
  }

  Future<void> _loadCategories() async {
    final result = await _service.getAllCategories();
    if (!mounted) return;
    setState(() => _loadingCategories = false);
    if (result['success'] == true) {
      setState(() {
        _categories = (result['data'] as List? ?? const []).cast<BlogCategory>();
      });
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در دریافت دسته‌بندی‌ها',
      );
    }
  }

  Future<void> _loadPost() async {
    setState(() => _loadingPost = true);
    final result = await _service.getPost(widget.postId!);
    if (!mounted) return;
    if (result['success'] == true) {
      final post = result['data'] as BlogPost;
      setState(() {
        _st.titleCtrl.text = BlogHtmlDocument.plainText(post.title);
        _st.summaryCtrl.text = BlogHtmlDocument.plainText(post.summary);
        _initialBodyHtml = post.body;
        // Editor مبتنی بر Quill: سند کنترلر با HTML دریافتی از API
        // مقداردهی می‌شود (initialHtml فقط در حالت controller داخلی استفاده است)
        _editorController.document = Document.fromDelta(
          blogHtmlToDelta(post.body),
        );
        _st.tagsCtrl.text = post.tagsText ?? '';
        _st.publishEnabled = post.isActive;
        _st.publishAt = post.publishAt?.toLocal();
        _st.dateCtrl.text = _st.dateText;
        _st.expireAt = post.expireAt?.toLocal();
        _st.expireCtrl.text = _st.expireText;
        _st.existingCoverUrl = post.coverImage;
        _images = post.images;
        _attachments = post.attachments;
        _st.contentKeyCtrl.text = post.key ?? '';
        _st.sortOrderCtrl.text = '${post.sortOrder}';
        _st.ctaLabelCtrl.text = post.ctaLabel ?? '';
        _st.ctaTargetCtrl.text = post.ctaTarget ?? '';

        // انتخاب دسته: اگر والد دارد، والد + زیردسته انتخاب می‌شوند
        if (post.category != null) {
          final cat = _categoriesWhere((c) => c.id == post.category);
          if (cat != null) {
            if (cat.parent != null) {
              _st.parentCategoryId = cat.parent;
              _st.subCategoryId = cat.id;
            } else {
              _st.parentCategoryId = cat.id;
              _st.subCategoryId = null;
            }
          }
        }
        _loadingPost = false;
      });
    } else {
      if (mounted) setState(() => _loadingPost = false);
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در دریافت اطلاعات خبر',
      );
    }
  }

  BlogCategory? _categoriesWhere(bool Function(BlogCategory) test) {
    for (final c in _categories) {
      if (test(c)) return c;
    }
    return null;
  }

  List<BlogCategory> get _parentCategories => _categories
      .where((c) => c.parent == null && !_isStaticCategory(c))
      .toList();

  /// لیست تخت دسته‌بندی‌ها با حفظ سلسله‌مراتب:
  /// هر والد به‌همراه زیردسته‌هایش (parent برای والد null است).
  /// درخت «محتوای ثابت» در فرم خبر/دوره دیده نمی‌شود.
  List<({BlogCategory cat, BlogCategory? parent})> get _flatCategories {
    final result = <({BlogCategory cat, BlogCategory? parent})>[];
    for (final parent in _parentCategories) {
      result.add((cat: parent, parent: null));
      for (final sub in _categories.where(
        (c) => c.parent == parent.id && !_isStaticCategory(c),
      )) {
        result.add((cat: sub, parent: parent));
      }
    }
    return result;
  }

  /// متن نمایشی دسته انتخاب‌شده (با مسیر والد › فرزنده)
  String _categoryDisplayLabel(int? id) {
    if (id == null) return '';
    final cat = _categoriesWhere((c) => c.id == id);
    if (cat == null) return '';
    if (cat.parent != null && (cat.parentTitle?.isNotEmpty ?? false)) {
      return '${cat.parentTitle} › ${cat.title}';
    }
    return cat.title;
  }

  // ── محتوای ثابت: همان فرم، فقط فیلدهای بیشتر وقتی دسته زیر
  //    «محتوای ثابت» انتخاب شود (قانون Form Variation) ──

  bool _isStaticCategory(BlogCategory? cat) {
    if (cat == null) return false;
    if (cat.title == StaticContentCategories.root) return true;
    if (cat.parentTitle == StaticContentCategories.root) return true;
    if (cat.parent != null) {
      final parent = _categoriesWhere((c) => c.id == cat.parent);
      if (parent != null &&
          parent.parentTitle == StaticContentCategories.root) {
        return true;
      }
    }
    return false;
  }

  BlogCategory? get _selectedCategory =>
      _categoriesWhere((c) => c.id == _st.selectedCategoryId);

  bool get _isStaticSelected => _isStaticCategory(_selectedCategory);

  bool get _isBannerSelected =>
      _isStaticSelected &&
      _selectedCategory?.title == StaticContentCategories.banner;

  bool get _needsCtaFields =>
      _isBannerSelected ||
      (_isStaticSelected &&
          _selectedCategory?.title == StaticContentCategories.homeSections);

  // ── انتخاب تصویر شاخص ───────────────────────────────────────

  Future<void> _pickCover() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final ext = _fileExt(file.name);
      if (_allowedImageExtensions.isNotEmpty &&
          ext.isNotEmpty &&
          !_allowedImageExtensions.contains(ext)) {
        ToastService().showErrorGlobal(
          'فرمت تصویر مجاز نیست. فرمت‌های مجاز: jpg، png، gif، webp، svg',
        );
        return;
      }
      final bytes = await file.length();
      if (bytes > _maxImageSize) {
        ToastService().showErrorGlobal(
          'حجم تصویر شاخص بیش از حد مجاز است (حداکثر ۵ مگابایت).',
        );
        return;
      }
      final Uint8List previewBytes = await file.readAsBytes();
      setState(() {
        _st.coverFile = file;
        _st.coverBytes = previewBytes;
        _st.existingCoverUrl = null;
        _fieldErrors.remove('cover_image');
      });
    } catch (_) {
      ToastService().showErrorGlobal('انتخاب تصویر در این پلتفرم پشتیبانی نمی‌شود');
    }
  }

  // ── تاریخ انتشار (اختیاری — خالی = انتشار فوری) ─────────────

  Future<void> _pickDate() async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: _st.publishAt ?? DateTime.now(),
        includeTime: true,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _st.publishAt = picked;
      _st.dateCtrl.text = _st.dateText;
    });
    _clearError('publish_at');
  }

  void _clearPublishDate() {
    setState(() {
      _st.publishAt = null;
      _st.dateCtrl.clear();
    });
    _clearError('publish_at');
  }

  // ── تاریخ انقضا ─────────────────────────────────────────────

  Future<void> _pickExpireDate() async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: _st.expireAt ??
            (_st.publishAt ?? DateTime.now()).add(const Duration(days: 30)),
        includeTime: true,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _st.expireAt = picked;
      _st.expireCtrl.text = _st.expireText;
    });
    _clearError('expire_at');
  }

  void _clearExpireDate() {
    setState(() {
      _st.expireAt = null;
      _st.expireCtrl.clear();
    });
    _clearError('expire_at');
  }

  // ── ارسال فرم ───────────────────────────────────────────────

  /// ISO با آفست محلی تا بک‌اند ساعت را UTC اشتباه نگیرد.
  String _isoOf(DateTime dt) {
    final local = dt.isUtc ? dt.toLocal() : dt;
    final offset = local.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final oh = offset.inHours.abs().toString().padLeft(2, '0');
    final om = (offset.inMinutes.abs() % 60).toString().padLeft(2, '0');
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}T'
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}:00'
        '$sign$oh:$om';
  }

  /// null = ارسال نشود؛ بک‌اند تاریخ انتشار خالی را «اکنون» می‌گیرد.
  String? _isoPublishAt() =>
      _st.publishAt == null ? null : _isoOf(_st.publishAt!);

  /// '' = پاک‌سازی انقضا (فقط در ویرایش)؛ null = ارسال نشود.
  String? _isoExpireAt() {
    final dt = _st.expireAt;
    if (dt != null) return _isoOf(dt);
    return _isEdit ? '' : null;
  }

  /// خواندن HTML پاک‌شده از Editor (HTML Contract — normalizeForStorage)
  Future<String> _readBodyHtml() async {
    final raw = blogDeltaToHtml(_editorController.document.toDelta());
    return BlogHtmlDocument.normalizeForStorage(raw);
  }

  Future<bool> _validateLocally({required String bodyHtml}) async {
    final errors = <String, String>{};
    if (_st.titleCtrl.text.trim().isEmpty) {
      errors['title'] = 'عنوان الزامی است.';
    }
    if (!BlogHtmlDocument.hasContent(bodyHtml)) {
      errors['body'] = 'متن کامل الزامی است.';
    }
    if (_st.selectedCategoryId == null) {
      errors['category'] = 'انتخاب دسته‌بندی الزامی است.';
    }

    if (_isStaticSelected) {
      // محتوای ثابت: چکیده/برچسب اختیاری؛ «کلید محتوا» در این فرم وارد
      // نمی‌شود (از رجیستری/دیالوگ محتوای ثابت می‌آید).
      if (_isBannerSelected &&
          !_isEdit &&
          _st.coverFile == null &&
          (_st.existingCoverUrl == null || _st.existingCoverUrl!.isEmpty)) {
        errors['cover_image'] = 'برای بنر، تصویر الزامی است.';
      }
    } else {
      if (_st.summaryCtrl.text.trim().isEmpty) {
        errors['summary'] = 'چکیده خبر الزامی است.';
      }
      if (_st.tagsCtrl.text.trim().isEmpty) {
        errors['tags_text'] = 'حداقل یک برچسب وارد کنید.';
      }
      if (!_isEdit && _st.coverFile == null) {
        errors['cover_image'] = 'تصویر شاخص الزامی است.';
      }
    }

    // تاریخ انتشار اختیاری است؛ اگر پر شده بود فقط در حالت ایجاد بررسی می‌شود.
    final publishAt = _st.publishAt;
    if (!_isEdit && publishAt != null && publishAt.isBefore(DateTime.now())) {
      errors['publish_at'] = 'تاریخ انتشار نمی‌تواند در گذشته باشد.';
    }
    final expireAt = _st.expireAt;
    if (expireAt != null) {
      // خالی بودن تاریخ انتشار یعنی «اکنون» — انقضا باید بعد از آن باشد
      final publishRef = publishAt ?? DateTime.now();
      if (!_isEdit && expireAt.isBefore(DateTime.now())) {
        errors['expire_at'] = 'تاریخ انقضا نمی‌تواند در گذشته باشد.';
      } else if (!expireAt.isAfter(publishRef)) {
        errors['expire_at'] = 'تاریخ انقضا باید بعد از تاریخ انتشار باشد.';
      }
    }
    if (errors.isNotEmpty) {
      setState(() => _fieldErrors = errors);
      ToastService().showErrorGlobal(
        errors.values.first,
      );
      return false;
    }
    return true;
  }

  void _applyServerErrors(Map<dynamic, dynamic> errors) {
    final map = <String, String>{};
    errors.forEach((key, value) {
      if (value is List && value.isNotEmpty) {
        map[key.toString()] = value.first.toString();
      } else if (value is String) {
        map[key.toString()] = value;
      }
    });
    setState(() => _fieldErrors = map);
    if (map.isNotEmpty) {
      ToastService().showErrorGlobal(map.values.first);
    }
  }

  Future<void> _submit({required bool asDraft}) async {
    if (_submitting) return;
    final ok = _st.formKey.currentState?.validate() ?? false;
    if (!ok) return;

    // HTML Contract: خواندن و نرمال‌سازی HTML از Editor
    final bodyHtml = await _readBodyHtml();
    if (!await _validateLocally(bodyHtml: bodyHtml)) {
      return;
    }

    setState(() => _submitting = true);

    final static = _isStaticSelected;
    // کلید خالی ارسال نمی‌شود: در ویرایش کلید رجیستری پست حفظ می‌گردد و
    // در ایجاد، بک‌اند در صورت نیاز خود آن را می‌سازد.
    final rawKey = _st.contentKeyCtrl.text.trim().toLowerCase();
    final staticKey = static && rawKey.isNotEmpty ? rawKey : null;
    final sortOrder = static
        ? int.tryParse(_st.sortOrderCtrl.text.toEnglishDigit().trim()) ?? 0
        : null;
    final ctaLabel = (_isStaticSelected && _needsCtaFields)
        ? _st.ctaLabelCtrl.text.trim()
        : null;
    final ctaTarget = (_isStaticSelected && _needsCtaFields)
        ? _st.ctaTargetCtrl.text.trim()
        : null;

    final Map<String, dynamic> result;
    if (_isEdit) {
      // publish_at ارسال نمی‌شود: تاریخ انتشار خبر منتشرشده قابل تغییر نیست
      // و بک‌اند مقدار گذشته را می‌ستود (خطای «تاریخ انتشار در گذشته»).
      result = await _service.updatePost(
        id: widget.postId!,
        title: _st.titleCtrl.text.trim(),
        summary: _st.summaryCtrl.text.trim(),
        body: bodyHtml,
        tagsText: _st.tagsCtrl.text,
        isActive: asDraft ? false : _st.publishEnabled,
        expireAtIso: _isoExpireAt(),
        category: _st.selectedCategoryId,
        cover: _st.coverFile,
        key: staticKey,
        sortOrder: sortOrder,
        ctaLabel: ctaLabel,
        ctaTarget: ctaTarget,
      );
    } else {
      result = await _service.createPost(
        title: _st.titleCtrl.text.trim(),
        summary: _st.summaryCtrl.text.trim(),
        body: bodyHtml,
        tagsText: _st.tagsCtrl.text,
        isActive: asDraft ? false : _st.publishEnabled,
        publishAtIso: _isoPublishAt(),
        expireAtIso: _isoExpireAt(),
        category: _st.selectedCategoryId,
        cover: _st.coverFile,
        key: staticKey,
        sortOrder: sortOrder,
        ctaLabel: ctaLabel,
        ctaTarget: ctaTarget,
      );
    }

    if (!mounted) return;

    if (result['success'] == true) {
      if (!_isEdit) {
        await _uploadPendingFiles((result['data'] as BlogPost).id);
      }
      if (!mounted) return;
      setState(() => _submitting = false);
      ToastService().showSuccessGlobal(
        _isEdit ? 'خبر با موفقیت ویرایش شد' : 'خبر با موفقیت منتشر شد',
      );
      if (!mounted) return;
      if (_isStaticSelected) {
        context.pop(true);
      } else {
        notifyBlogManagementListChanged();
        context.go('/blog/management');
      }
    } else {
      setState(() => _submitting = false);
      final errors = result['errors'];
      if (errors is Map && errors.isNotEmpty) {
        _applyServerErrors(errors);
      } else {
        ToastService().showErrorGlobal(
          result['error']?.toString() ?? 'خطا در ذخیره خبر',
        );
      }
    }
  }

  /// آپلود فایل‌های صف‌شده در حالت ایجاد. خبر همین حالا در بک‌اند ساخته شده،
  /// پس خطای آپلود به معنی بازگشت فرم نیست — به کاربر گفته می‌شود تا از
  /// بخش ویرایش همان فایل‌ها را اضافه کند.
  Future<void> _uploadPendingFiles(int postId) async {
    final images = List<XFile>.from(_pendingImages);
    final attachments =
        _pendingAttachments.map((e) => e.file).toList(growable: false);
    if (images.isEmpty && attachments.isEmpty) return;
    setState(() {
      _pendingImages.clear();
      _pendingAttachments.clear();
      _uploadingMedia = true;
    });
    var failed = images.length + attachments.length;
    if (images.isEmpty ||
        (await _service.uploadImages(postId, images))['success'] == true) {
      failed -= images.length;
    }
    if (attachments.isEmpty ||
        (await _service.uploadAttachments(postId, attachments))['success'] ==
            true) {
      failed -= attachments.length;
    }
    if (!mounted) return;
    setState(() => _uploadingMedia = false);
    if (failed > 0) {
      ToastService().showErrorGlobal(
        'خبر ساخته شد ولی $failed فایل آپلود نشد — از بخش ویرایش خبر دوباره '
        'آنها را اضافه کنید.',
      );
    }
  }

  // ── گالری و پیوست‌ها (ایجاد: صف محلی — ویرایش: آپلود فوری) ───

  Future<void> _pickAndUploadImages() async {
    if (_uploadingMedia) return;
    try {
      final files = await _picker.pickMultiImage();
      if (files.isEmpty) return;
      if (!_isEdit) {
        setState(() => _pendingImages.addAll(files));
        return;
      }
      setState(() => _uploadingMedia = true);
      final result = await _service.uploadImages(widget.postId!, files);
      if (!mounted) return;
      setState(() => _uploadingMedia = false);
      if (result['success'] == true) {
        ToastService().showSuccessGlobal('تصاویر با موفقیت آپلود شدند');
        // merge محلی پاسخ سرور — به‌جای ریلود کل فرم
        setState(() => _images = [
              ..._images,
              ...?result['data'] as List<BlogPostImage>?,
            ]);
      } else {
        ToastService().showErrorGlobal(
          result['error']?.toString() ?? 'خطا در آپلود تصاویر',
        );
      }
    } catch (_) {
      if (mounted) setState(() => _uploadingMedia = false);
      ToastService().showErrorGlobal('انتخاب فایل در این پلتفرم پشتیبانی نمی‌شود');
    }
  }

  Future<void> _deleteImage(BlogPostImage image) async {
    final result = await _service.removeImages(widget.postId!, [image.id]);
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('تصویر حذف شد');
      setState(() => _images
          = _images.where((e) => e.id != image.id).toList());
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در حذف تصویر',
      );
    }
  }

  Future<void> _pickAndUploadAttachments() async {
    if (_uploadingMedia) return;
    try {
      // FilePicker به‌جای ImagePicker: کاربر می‌تواند PDF، Word و هر
      // نوع فایل دیگری را به‌عنوان پیوست آپلود کند (نه فقط تصویر).
      // withData برای وب ضروری است؛ بدون آن bytes/path خالی می‌ماند.
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: true,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final pending = <_PendingAttachment>[];
      for (final p in result.files) {
        final converted = _platformFileToPending(p);
        if (converted != null) pending.add(converted);
      }
      if (pending.isEmpty) {
        ToastService().showErrorGlobal(
          'محتوای فایل خوانده نشد؛ لطفاً دوباره انتخاب کنید.',
        );
        return;
      }
      if (!_isEdit) {
        setState(() => _pendingAttachments.addAll(pending));
        return;
      }
      setState(() => _uploadingMedia = true);
      final uploadResult = await _service.uploadAttachments(
        widget.postId!,
        pending.map((e) => e.file).toList(growable: false),
      );
      if (!mounted) return;
      setState(() => _uploadingMedia = false);
      if (uploadResult['success'] == true) {
        ToastService().showSuccessGlobal('پیوست‌ها با موفقیت آپلود شدند');
        setState(() => _attachments = [
              ..._attachments,
              ...?uploadResult['data'] as List<BlogPostAttachment>?,
            ]);
      } else {
        ToastService().showErrorGlobal(
          uploadResult['error']?.toString() ?? 'خطا در آپلود پیوست‌ها',
        );
      }
    } catch (_) {
      if (mounted) setState(() => _uploadingMedia = false);
      ToastService().showErrorGlobal('انتخاب فایل در این پلتفرم پشتیبانی نمی‌شود');
    }
  }

  /// تبدیل PlatformFile به پیوست محلی با نام/حجم قابل‌نمایش.
  _PendingAttachment? _platformFileToPending(PlatformFile file) {
    final name = _displayNameOf(
      file.name.trim().isNotEmpty
          ? file.name
          : file.path?.split(RegExp(r'[\\/]')).last,
      fallback: 'پیوست',
    );
    final path = file.path;
    final bytes = file.bytes;
    final size = file.size > 0 ? file.size : bytes?.length;
    if (bytes != null && bytes.isNotEmpty) {
      return _PendingAttachment(
        file: XFile.fromData(bytes, name: name, length: bytes.length),
        displayName: name,
        sizeBytes: size,
      );
    }
    if (path != null && path.isNotEmpty) {
      return _PendingAttachment(
        file: XFile(path, name: name),
        displayName: name,
        sizeBytes: size,
      );
    }
    return null;
  }

  Future<void> _deleteAttachment(BlogPostAttachment att) async {
    final result =
        await _service.removeAttachments(widget.postId!, [att.id]);
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('پیوست حذف شد');
      setState(() => _attachments
          = _attachments.where((e) => e.id != att.id).toList());
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در حذف پیوست',
      );
    }
  }

  @override
  void dispose() {
    _editorController.dispose();
    _categorySearchCtrl.dispose();
    _st.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.scaffoldBackground,
        body: _loadingPost
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: _st.formKey,
                autovalidateMode: AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildPageHeader(isDark),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // ریل تنظیمات — ثابت کنار صفحه (اسکرول مستقل)
                            SizedBox(
                              width: 340,
                              child: _buildSettingsRail(),
                            ),
                            const SizedBox(width: 20),
                            // استودیوی محتوا + رسانه
                            Expanded(
                              child: SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildNewsForm(),
                                    const SizedBox(height: 16),
                                    _buildMediaSection(),
                                    const SizedBox(height: 8),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  // ── هدر استودیو ───────────────────────────────────────────────

  Widget _buildPageHeader(bool isDark) {
    final live = _st.publishEnabled;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? context.surfaceContainerHigh : null,
        gradient: isDark
            ? null
            : LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  context.cardBackground,
                  context.primary50,
                  context.primary100,
                ],
              ),
        border: isDark
            ? null
            : Border(
                bottom: BorderSide(color: context.outline.withValues(alpha: 0.7)),
              ),
      ),
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: context.primary50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: context.primary200.withValues(alpha: 0.55),
              ),
            ),
            child: Icon(
              _isEdit ? Icons.edit_note_rounded : Icons.auto_stories_rounded,
              size: 28,
              color: context.primary500,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        _isEdit ? 'ویرایش خبر' : 'ایجاد خبر جدید',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: context.onSurface,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    _StatusChip(
                      label: live ? 'آماده انتشار' : 'پیش‌نویس',
                      tone: live ? context.success : context.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _isEdit
                      ? 'استودیوی ویرایش — محتوا، رسانه و زمان‌بندی در یک نگاه'
                      : 'استودیوی خبر — از عنوان تا تصویر شاخص، حرفه‌ای بنویسید و منتشر کنید',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.45,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          _buildBackButton(),
        ],
      ),
    );
  }

  Widget _buildBackButton() {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: Material(
        color: context.primary50,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () {
            final router = GoRouter.of(context);
            if (router.canPop()) {
              router.pop();
            } else {
              router.go('/blog/management');
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 42,
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              border: Border.all(
                color: context.primary200.withValues(alpha: 0.65),
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: context.primary500,
                ),
                const SizedBox(width: 6),
                Text(
                  'بازگشت',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: context.primary700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── ابزارهای مشترک ────────────────────────────────────────────

  InputDecoration _decoration({
    required IconData prefixIcon,
    Widget? suffixIcon,
    String? hint,
    String? errorText,
    bool dense = false,
  }) {
    OutlineInputBorder border({Color? color, double width = 1.2}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            width: width,
            color: color ?? context.outline,
          ),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 13.5,
        color: context.onSurfaceVariant.withValues(alpha: 0.9),
      ),
      errorText: errorText,
      errorStyle: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 11.5,
        color: context.error,
      ),
      prefixIcon: Icon(prefixIcon, size: 18, color: context.primary500),
      prefixIconConstraints: const BoxConstraints(minWidth: 46),
      suffixIcon: suffixIcon,
      suffixIconConstraints: const BoxConstraints(minWidth: 40),
      filled: true,
      fillColor: isDarkSurface ? context.inputBackground : context.studioSoft,
      contentPadding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: dense ? 12 : 15,
      ),
      enabledBorder: border(color: errorText != null ? context.error : context.outline),
      focusedBorder: border(color: context.primary500, width: 1.6),
      errorBorder: border(color: context.error),
      focusedErrorBorder: border(color: context.error, width: 1.6),
      border: border(),
    );
  }

  bool get isDarkSurface => Theme.of(context).brightness == Brightness.dark;

  Widget _label(String text, {bool requiredMark = false}) {
    return Text.rich(
      TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 14.5,
          fontWeight: FontWeight.w800,
          height: 1.4,
          color: isDarkSurface ? context.onSurface : context.studioInkMid,
        ),
        children: [
          if (requiredMark)
            TextSpan(
              text: ' *',
              style: TextStyle(
                color: context.error,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
      textDirection: TextDirection.rtl,
    );
  }

  Widget _sectionShell({
    required String step,
    required String title,
    required String subtitle,
    required Widget child,
    IconData? icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkSurface ? context.cardBackground : context.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.outline.withValues(alpha: 0.9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            decoration: BoxDecoration(
              color: context.primary500.withValues(alpha: 0.06),
              border: Border(
                bottom: BorderSide(color: context.outline.withValues(alpha: 0.85)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.primary500,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    step,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (icon != null) ...[
                            Icon(icon, size: 18, color: context.primary500),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: isDarkSurface
                                    ? context.onSurface
                                    : context.studioInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: context.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
            child: child,
          ),
        ],
      ),
    );
  }

  // ── ریل تنظیمات انتشار (ثابت کنار صفحه) ───────────────────────

  Widget _buildSettingsRail() {
    return Container(
      decoration: BoxDecoration(
        color: isDarkSurface ? context.cardBackground : context.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  context.cardBackground,
                  context.primary50,
                  context.primary100,
                ],
              ),
              border: Border(
                bottom: BorderSide(color: context.outline.withValues(alpha: 0.7)),
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              children: [
                Icon(Icons.tune_rounded, size: 20, color: context.primary500),
                const SizedBox(width: 8),
                Text(
                  'تنظیمات انتشار',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: context.onSurface,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildPublishToggleCard(),
                  const SizedBox(height: 16),
                  _label('دسته‌بندی خبر', requiredMark: true),
                  const SizedBox(height: 8),
                  _buildCategoryDropdown(),
                  if (_errorFor('category') != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _errorFor('category')!,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        color: context.error,
                      ),
                    ),
                  ],
                  if (_isStaticSelected) _buildStaticFields(),
                  if (!_isEdit) ...[
                    const SizedBox(height: 16),
                    _label('تاریخ انتشار'),
                    const SizedBox(height: 8),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: TextFormField(
                        controller: _st.dateCtrl,
                        readOnly: true,
                        canRequestFocus: false,
                        enableInteractiveSelection: false,
                        mouseCursor: SystemMouseCursors.click,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13.5,
                          color: context.onSurface,
                        ),
                        decoration: _decoration(
                          prefixIcon: Icons.calendar_today_outlined,
                          hint: 'اختیاری — خالی یعنی انتشار فوری',
                          dense: true,
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_st.publishAt != null)
                                InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: _clearPublishDate,
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: context.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              Icon(Icons.keyboard_arrow_down_rounded,
                                  color: context.onSurfaceVariant),
                            ],
                          ),
                          errorText: _errorFor('publish_at'),
                        ),
                        onTap: _pickDate,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _label('تاریخ انقضا')),
                      if (_st.expireAt != null)
                        TextButton.icon(
                          onPressed: _clearExpireDate,
                          icon: Icon(Icons.event_busy_outlined,
                              size: 15, color: context.onSurfaceVariant),
                          label: Text(
                            'بدون انقضا',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12,
                              color: context.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: TextFormField(
                      controller: _st.expireCtrl,
                      readOnly: true,
                      canRequestFocus: false,
                      enableInteractiveSelection: false,
                      mouseCursor: SystemMouseCursors.click,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13.5,
                        color: context.onSurface,
                      ),
                      decoration: _decoration(
                        prefixIcon: Icons.event_available_outlined,
                        hint: 'اختیاری — پس از این تاریخ نمایش نمی‌شود',
                        dense: true,
                        suffixIcon: Icon(Icons.keyboard_arrow_down_rounded,
                            color: context.onSurfaceVariant),
                        errorText: _errorFor('expire_at'),
                      ),
                      onTap: _pickExpireDate,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _label('برچسب‌ها', requiredMark: !_isStaticSelected),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _st.tagsCtrl,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      color: context.onSurface,
                    ),
                    decoration: _decoration(
                      prefixIcon: Icons.sell_outlined,
                      hint: 'برچسب‌ها را با ویرگول جدا کنید',
                      errorText: _errorFor('tags_text'),
                    ),
                    onChanged: (_) => _clearError('tags_text'),
                  ),
                  const SizedBox(height: 16),
                  _label(
                    'تصویر شاخص',
                    requiredMark:
                        !_isEdit && (!_isStaticSelected || _isBannerSelected),
                  ),
                  const SizedBox(height: 8),
                  _buildUploadBox(),
                  if (_errorFor('cover_image') != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _errorFor('cover_image')!,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        color: context.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPublishToggleCard() {
    final on = _st.publishEnabled;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: on
            ? context.primary500.withValues(alpha: 0.12)
            : context.surfaceContainerLow,
        border: Border.all(
          color: on ? context.primary500.withValues(alpha: 0.35) : context.outline,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'خبر منتشر شود',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: isDarkSurface ? context.onSurface : context.studioInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  on
                      ? 'پس از ذخیره، خبر در سایت دیده می‌شود'
                      : 'به‌صورت پیش‌نویس ذخیره می‌شود',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    color: context.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          _StudioToggle(
            value: on,
            onChanged: (value) => setState(() => _st.publishEnabled = value),
          ),
        ],
      ),
    );
  }

  // ── فیلدهای محتوای ثابت — فقط وقتی دسته زیر «محتوای ثابت» باشد ──
  // «کلید محتوا» در این فرم وارد نمی‌شود: کلید رجیستری از دیالوگ
  // «محتوای ثابت» می‌آید و در حالت ویرایش از خود پست حفظ می‌شود.
  Widget _buildStaticFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        _label('ترتیب نمایش'),
        const SizedBox(height: 8),
        TextFormField(
          controller: _st.sortOrderCtrl,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.left,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
            color: context.onSurface,
          ),
          decoration: _decoration(
            prefixIcon: Icons.format_list_numbered_outlined,
            hint: '۰',
          ),
        ),
        if (_needsCtaFields) ...[
          const SizedBox(height: 16),
          _label('متن دکمه (CTA)'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _st.ctaLabelCtrl,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              color: context.onSurface,
            ),
            decoration: _decoration(
              prefixIcon: Icons.smart_button_outlined,
              hint: 'مثلاً مشاهده پلن‌ها',
            ),
          ),
          const SizedBox(height: 16),
          _label('مقصد دکمه (CTA)'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _st.ctaTargetCtrl,
            textAlign: TextAlign.left,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              color: context.onSurface,
            ),
            decoration: _decoration(
              prefixIcon: Icons.link_outlined,
              hint: '/customer-dashboard/support یا https://...',
              errorText: _errorFor('cta_target'),
            ),
            onChanged: (_) => _clearError('cta_target'),
          ),
        ],
      ],
    );
  }

  // ── یک اینپوت جستجوپذیر برای انتخاب دسته‌بندی (والد + زیردسته) ──
  Widget _buildCategoryDropdown() {
    final entries = _flatCategories;
    final byId = <int, ({BlogCategory cat, BlogCategory? parent})>{
      for (final e in entries) e.cat.id: e,
    };
    final selectedId = _st.selectedCategoryId;
    final validValue = byId.containsKey(selectedId) ? selectedId : null;
    final label = _categoryDisplayLabel(validValue);

    void select(int id) {
      final e = byId[id];
      if (e == null) return;
      setState(() {
        if (e.parent != null) {
          _st.parentCategoryId = e.parent!.id;
          _st.subCategoryId = e.cat.id;
        } else {
          _st.parentCategoryId = e.cat.id;
          _st.subCategoryId = null;
        }
        _clearError('category');
      });
    }

    final boxDecoration = BoxDecoration(
      color: context.inputBackground,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(
        color:
            _errorFor('category') != null ? context.error : context.outline,
      ),
    );

    return _loadingCategories
        ? Container(
            height: 48,
            decoration: boxDecoration,
            child: const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        : DropdownButton2<int?>(
            isExpanded: true,
            value: validValue,
            underline: const SizedBox.shrink(),
            customButton: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: boxDecoration,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.folder_outlined,
                      size: 18,
                      color: context.primary500,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label.isEmpty ? 'انتخاب دسته‌بندی...' : label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13.5,
                          fontWeight:
                              label.isEmpty ? FontWeight.w400 : FontWeight.w600,
                          color: label.isEmpty
                              ? context.onSurfaceVariant
                              : context.onSurface,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: context.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
              ),
              items: [
                for (final e in entries)
                  DropdownMenuItem<int?>(
                    value: e.cat.id,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 12,
                        end: 8,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            e.parent == null
                                ? Icons.folder_rounded
                                : Icons.subdirectory_arrow_left_rounded,
                            size: 16,
                            color: e.parent == null
                                ? context.primary500
                                : context.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                text: e.cat.title,
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: e.parent == null ? 13.5 : 13,
                                  fontWeight: e.parent == null
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  color: context.onSurface,
                                ),
                                children: [
                                  if (e.parent != null)
                                    TextSpan(
                                      text: '  ·  ${e.parent!.title}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w400,
                                        color: context.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (validValue == e.cat.id) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.check_circle_rounded,
                              size: 16,
                              color: context.primary500,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
              onChanged: (id) {
                if (id != null) select(id);
              },
              onMenuStateChange: (isOpen) {
                if (!isOpen) _categorySearchCtrl.clear();
              },
              iconStyleData: const IconStyleData(icon: SizedBox.shrink()),
              buttonStyleData: const ButtonStyleData(
                height: 48,
                padding: EdgeInsets.zero,
              ),
              dropdownStyleData: DropdownStyleData(
                maxHeight: 320,
                elevation: 6,
                offset: const Offset(0, 6),
                padding: EdgeInsets.zero,
                decoration: BoxDecoration(
                  color: context.popupBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: context.outlineVariant),
                ),
              ),
              menuItemStyleData: const MenuItemStyleData(
                height: 44,
                padding: EdgeInsets.zero,
              ),
              dropdownSearchData: DropdownSearchData(
                searchController: _categorySearchCtrl,
                searchInnerWidgetHeight: 52,
                searchInnerWidget: Container(
                  height: 52,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                  child: TextField(
                    controller: _categorySearchCtrl,
                    autofocus: true,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      color: context.onSurface,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'جستجوی دسته‌بندی...',
                      hintStyle: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        color: context.onSurfaceVariant,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: context.onSurfaceVariant,
                      ),
                      filled: true,
                      fillColor: context.surfaceContainerLow,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: context.outlineVariant),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: context.outlineVariant),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: context.primary500,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                searchMatchFn: (item, search) {
                  if (search.trim().isEmpty) return true;
                  final e = byId[item.value];
                  if (e == null) return true;
                  final q = search.trim();
                  if (e.cat.title.contains(q)) return true;
                  if (e.parent != null && e.parent!.title.contains(q)) {
                    return true;
                  }
                  return false;
                 },
              ),
            );
  }

  Widget _buildUploadBox() {
    final hasCover = _st.coverFile != null || _st.existingCoverUrl != null;
    final coverUrl = MediaUrl.resolve(_st.existingCoverUrl);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: _pickCover,
        child: Container(
          width: double.infinity,
          height: hasCover ? 200 : 168,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.studioUploadTint,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasCover
                  ? context.primary500.withValues(alpha: 0.45)
                  : context.primary500.withValues(alpha: 0.28),
              width: 1.4,
            ),
          ),
          clipBehavior: Clip.hardEdge,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_st.coverFile != null && _st.coverBytes != null)
                Image.memory(
                  _st.coverBytes!,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (context, error, stackTrace) =>
                      _uploadPlaceholder(selected: true),
                )
              else if (_st.coverFile == null && coverUrl != null)
                CachedNetImage(
                  coverUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      _uploadPlaceholder(),
                )
              else
                _uploadPlaceholder(selected: _st.coverFile != null),
              if (hasCover)
                Container(color: Colors.black.withValues(alpha: 0.28)),
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  height: 30,
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 12,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    hasCover ? 'تغییر تصویر' : 'انتخاب تصویر',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _uploadPlaceholder({bool selected = false}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: context.primary500.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            selected
                ? Icons.check_circle_outline_rounded
                : Icons.add_photo_alternate_outlined,
            size: 26,
            color: context.primary500,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          selected ? 'تصویر انتخاب شد' : 'کشیدن یا کلیک برای آپلود',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: context.primary500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'حداکثر حجم ۵ مگابایت',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            color: context.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  // ── فرم اصلی (چپ) ────────────────────────────────────────────

  Widget _buildNewsForm() {
    return _sectionShell(
      step: '۰۱',
      title: 'محتوای خبر',
      subtitle: 'عنوان، چکیده و متن اصلی را با دقت بنویسید',
      icon: Icons.article_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('عنوان خبر', requiredMark: true),
          const SizedBox(height: 8),
          TextFormField(
            controller: _st.titleCtrl,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 20,
              fontWeight: FontWeight.w800,
              height: 1.45,
              color: isDarkSurface ? context.onSurface : context.studioInk,
            ),
            decoration: _decoration(
              prefixIcon: Icons.title_rounded,
              hint: 'عنوان خبر را وارد کنید...',
              errorText: _errorFor('title'),
            ),
            validator: _st.requiredValidator('لطفاً عنوان خبر را وارد کنید'),
            onChanged: (_) => _clearError('title'),
          ),
          const SizedBox(height: 22),
          _label('چکیده خبر', requiredMark: !_isStaticSelected),
          const SizedBox(height: 8),
          TextFormField(
            controller: _st.summaryCtrl,
            maxLength: 300,
            maxLines: 4,
            minLines: 3,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14.5,
              height: 1.7,
              color: context.onSurface,
            ),
            decoration: _decoration(
              prefixIcon: Icons.short_text_rounded,
              hint: 'چکیده‌ی کوتاه خبر را وارد کنید (حداکثر ۳۰۰ کاراکتر)',
              errorText: _errorFor('summary'),
            ).copyWith(
              counterStyle: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                color: context.onSurfaceVariant,
              ),
            ),
            buildCounter: (
              context, {
              required currentLength,
              required isFocused,
              maxLength,
            }) {
              return Text(
                '${currentLength.toString().toPersianDigit()} / ۳۰۰',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  color: context.onSurfaceVariant,
                ),
              );
            },
            validator: _isStaticSelected
                ? null
                : _st.requiredValidator('لطفاً چکیده‌ی خبر را وارد کنید'),
            onChanged: (_) => _clearError('summary'),
          ),
          const SizedBox(height: 22),
          _label('متن خبر', requiredMark: true),
          const SizedBox(height: 8),
          _buildEditor(),
          const SizedBox(height: 16),
          _buildInfoAlert(),
          const SizedBox(height: 22),
          _buildActionButtons(),
        ],
      ),
    );
  }

  /// Editor مشترک ماژول Blog — خروجی: HTML استاندارد (HTML Contract)
  Widget _buildEditor() {
    return BlogQuillEditor(
      key: ValueKey<String?>('blog-quill-editor-${widget.postId}'),
      controller: _editorController,
      initialHtml: _initialBodyHtml,
      height: 460,
      toolbarType: ToolbarType.full,
      errorText: _errorFor('body'),
      onChanged: (_) => _clearError('body'),
    );
  }

  Widget _buildInfoAlert() {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: context.primary500.withValues(alpha: 0.08),
        border: Border.all(color: context.primary500.withValues(alpha: 0.22)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: context.primary500.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.lightbulb_outline_rounded,
              size: 18,
              color: context.primary500,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'نکته: ',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: isDarkSurface ? context.onSurface : context.studioInk,
                    ),
                  ),
                  TextSpan(
                    text: _isEdit
                        ? 'تصاویر و پیوست‌های خبر را در بخش پایین صفحه مدیریت کنید.'
                        : 'پس از انتشار خبر، می‌توانید از بخش ویرایش، گالری تصاویر و پیوست‌ها را اضافه کنید.',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13.5,
                      color: context.onSurfaceVariant,
                      height: 1.75,
                    ),
                  ),
                ],
              ),
              textDirection: TextDirection.rtl,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Material(
              borderRadius: BorderRadius.circular(14),
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _submitting ? null : () => _submit(asDraft: false),
                child: Ink(
                  height: 52,
                  decoration: BoxDecoration(
                    color: context.primary500,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: _submitting
                        ? const [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                          ]
                        : [
                            SvgPicture.asset(
                              'assets/images/static_images/icons/social_icons/telegram.svg',
                              width: 20,
                              height: 20,
                              colorFilter: const ColorFilter.mode(
                                Colors.white,
                                BlendMode.srcIn,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _isEdit ? 'ذخیره تغییرات' : 'انتشار خبر',
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Material(
              borderRadius: BorderRadius.circular(14),
              color: isDarkSurface
                  ? context.cardBackground
                  : context.studioSoft,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _submitting ? null : () => _submit(asDraft: true),
                child: Container(
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border.all(color: context.outline),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.save_outlined, size: 18, color: context.studioInkMid),
                      const SizedBox(width: 8),
                      Text(
                        'ذخیره پیش‌نویس',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isDarkSurface ? context.onSurface : context.studioInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── بخش گالری و پیوست‌ها ──────────────────────────────────────

  Widget _buildMediaSection() {
    final pendingImageCount = _pendingImages.length;
    final pendingAttCount = _pendingAttachments.length;
    return _sectionShell(
      step: '۰۲',
      title: 'گالری تصاویر و پیوست‌ها',
      subtitle: !_isEdit
          ? 'فایل‌ها را همین‌جا انتخاب کنید؛ بلافاصله پس از انتشار خبر آپلود می‌شوند.'
          : 'رسانه‌های خبر را مدیریت کنید',
      icon: Icons.photo_library_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_uploadingMedia)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(minHeight: 3),
            ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final image in _images)
                _MediaImageTile(
                  url: MediaUrl.resolve(image.imageUrl ?? image.image),
                  caption: image.caption,
                  onDelete: () => _deleteImage(image),
                ),
              for (var i = 0; i < _pendingImages.length; i++)
                _MediaImageTile(
                  local: _pendingImages[i],
                  caption: _displayNameOf(_pendingImages[i].name),
                  pending: true,
                  onDelete: () => setState(() => _pendingImages.removeAt(i)),
                ),
              _MediaAddTile(
                icon: Icons.add_photo_alternate_outlined,
                label: 'آپلود تصویر',
                onTap: _pickAndUploadImages,
              ),
            ],
          ),
          if (pendingImageCount > 0) ...[
            const SizedBox(height: 10),
            Text(
              '$pendingImageCount تصویر آمادهٔ آپلود است.',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: context.primary500,
              ),
            ),
          ],
          const SizedBox(height: 22),
          Text(
            'پیوست‌ها',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 15,
              fontWeight: FontWeight.w800,
              height: 1.4,
              color: isDarkSurface ? context.onSurface : context.studioInk,
            ),
          ),
          const SizedBox(height: 10),
          _MediaAddTile(
            icon: Icons.attach_file_rounded,
            label: 'آپلود پیوست (حداکثر ۲۰ مگابایت)',
            onTap: _pickAndUploadAttachments,
          ),
          const SizedBox(height: 12),
          for (final att in _attachments)
            _MediaAttachmentRow(
              title: _attachmentTitle(att),
              subtitle: _attachmentSubtitle(att),
              onDelete: () => _deleteAttachment(att),
            ),
          for (var i = 0; i < _pendingAttachments.length; i++)
            _MediaAttachmentRow(
              title: _pendingAttachments[i].displayName,
              subtitle: _pendingAttachments[i].sizeBytes == null
                  ? null
                  : _formatBytes(_pendingAttachments[i].sizeBytes!),
              pending: true,
              onDelete: () {
                final index = i;
                setState(() => _pendingAttachments.removeAt(index));
              },
            ),
          if (_attachments.isEmpty && _pendingAttachments.isEmpty)
            Text(
              'پیوستی انتخاب نشده است.',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                color: context.onSurfaceVariant,
              ),
            ),
          if (pendingAttCount > 0) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: context.primary500.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$pendingAttCount پیوست آمادهٔ آپلود است — نام فایل بالا مشخص است.',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: context.primary500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _attachmentTitle(BlogPostAttachment att) {
    final titled = (att.title ?? '').trim();
    if (titled.isNotEmpty) return titled;
    final fromUrl = _fileNameFromPath(att.fileUrl ?? att.file);
    return fromUrl ?? 'پیوست';
  }

  String? _attachmentSubtitle(BlogPostAttachment att) {
    final fromUrl = _fileNameFromPath(att.fileUrl ?? att.file);
    final titled = (att.title ?? '').trim();
    if (fromUrl != null && fromUrl != titled) return fromUrl;
    return null;
  }

  String? _fileNameFromPath(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    final cleaned = path.split('?').first;
    final name = cleaned.split(RegExp(r'[\\/]')).last.trim();
    return name.isEmpty ? null : name;
  }
}

// ============================================================
// 🧩 ویجت‌های تزئینی استودیو
// ============================================================

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.tone});

  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tone.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Colors.white.withValues(alpha: 0.95),
        ),
      ),
    );
  }
}

// ============================================================
// 🧩 اجزای بخش رسانه‌ها
// ============================================================

class _MediaImageTile extends StatelessWidget {
  const _MediaImageTile({
    this.url,
    this.local,
    required this.caption,
    required this.onDelete,
    this.pending = false,
  });

  final String? url;

  /// فایل انتخاب‌شده که هنوز آپلود نشده — پیش‌نمایش از بایت‌های محلی
  final XFile? local;
  final String? caption;
  final VoidCallback onDelete;
  final bool pending;

  Widget _placeholder(BuildContext context) =>
      Icon(Icons.image_outlined, color: context.onSurfaceVariant);

  @override
  Widget build(BuildContext context) {
    final file = local;
    final resolved = url;
    return Container(
      width: 140,
      height: 104,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.outline),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (file != null)
            FutureBuilder<Uint8List>(
              future: file.readAsBytes(),
              builder: (context, snap) => snap.hasData
                  ? Image.memory(
                      snap.data!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _placeholder(context),
                    )
                  : _placeholder(context),
            )
          else if (resolved != null)
            CachedNetImage(
              resolved,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  _placeholder(context),
            )
          else
            _placeholder(context),
          if (pending)
            PositionedDirectional(
              top: 6,
              start: 6,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: context.primary500.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'منتظر آپلود',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          if (caption != null && caption!.trim().isNotEmpty)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                color: Colors.black.withValues(alpha: 0.55),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  caption!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10.5,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          Positioned(
            top: 6,
            left: 6,
            child: GestureDetector(
              onTap: onDelete,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: context.error.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 15,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MediaAddTile extends StatelessWidget {
  const _MediaAddTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 140,
          height: 104,
          decoration: BoxDecoration(
            color: context.studioUploadTint,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.primary500.withValues(alpha: 0.3)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 26, color: context.primary500),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.primary500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MediaAttachmentRow extends StatelessWidget {
  const _MediaAttachmentRow({
    required this.title,
    required this.onDelete,
    this.subtitle,
    this.pending = false,
  });

  final String title;
  final String? subtitle;
  final bool pending;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ext = _fileExt(title).replaceFirst('.', '').toUpperCase();
    return Container(
      margin: const EdgeInsetsDirectional.only(bottom: 8),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: context.inputBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: pending
              ? context.primary500.withValues(alpha: 0.45)
              : context.outline,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.primary500.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              ext.isEmpty ? 'FILE' : ext,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: ext.length > 4 ? 9 : 11,
                fontWeight: FontWeight.w800,
                color: context.primary500,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: context.onSurface,
                  ),
                ),
                if ((subtitle ?? '').trim().isNotEmpty || pending) ...[
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (pending) 'منتظر آپلود',
                      if ((subtitle ?? '').trim().isNotEmpty) subtitle!.trim(),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: pending
                          ? context.primary500
                          : context.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: onDelete,
              child: Icon(Icons.delete_outline_rounded,
                  size: 20, color: context.error),
            ),
          ),
        ],
      ),
    );
  }
}

/// سوئیچ ساده بدون دایرهٔ Material (سازگار با GPU ویندوز)
class _StudioToggle extends StatelessWidget {
  const _StudioToggle({
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 48,
          height: 28,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value ? context.primary500 : context.outline,
            borderRadius: BorderRadius.circular(8),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 180),
            alignment: value
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
