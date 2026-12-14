// lib/app/pages/blog/blog_create_mobile_view.dart
//
// «ایجاد / ویرایش خبر» — فرم موبایل، کاملاً RTL و فارسی.
// ✅ متصل به API: ایجاد (POST) / ویرایش (PATCH) با multipart + cover
//    دسته‌بندی از API، تاریخ شمسی → ISO، خطاهای فیلدی زیر inputها.
// ساختار: MobilePageScaffold با هدر و فوتر استاندارد اپ — maxBodyWidth: 900.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static_content.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/shared/blog/models/blog_html_document.dart';
import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/cached_net_image.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_page_scaffold/mobile_page_scaffold.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/matchmaking_form_widgets.dart'
    show JalaliDateTimePickerDialog;
import 'package:smart_admin_app/app/admin/features/blog/pages/blog_quill_editor.dart';

// ============================================================
// 🎨 News Studio — Mobile (theme-driven)
// ============================================================

const String _font = 'Vazirmatn';
const double _kDesignWidth = 900;
const int _maxImageSize = 5 * 1024 * 1024;

List<BoxShadow> _softShadow(BuildContext context) => const [];

TextStyle _ts(
  double size,
  FontWeight weight,
  Color color, {
  double? height,
}) =>
    TextStyle(
      fontFamily: _font,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height ?? 1.4,
    );

String _faNum(int n) => n
    .toString()
    .split('')
    .map((c) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(c)])
    .join();

// ============================================================
// 📄 صفحه
// ============================================================

class BlogCreateMobileView extends StatefulWidget {
  const BlogCreateMobileView({super.key, this.postId});

  /// شناسه پست در حالت ویرایش (null = ایجاد)
  final int? postId;

  @override
  State<BlogCreateMobileView> createState() => _BlogCreateMobileViewState();
}

class _BlogCreateMobileViewState extends State<BlogCreateMobileView> {
  final _Controller _controller = _Controller();
  final BlogService _service = BlogService();
  final ImagePicker _picker = ImagePicker();
  final QuillController _editorController = QuillController(
    document: Document.fromDelta(blogHtmlToDelta('')),
    selection: const TextSelection.collapsed(offset: 0),
  );

  bool get _isEdit => widget.postId != null;

  List<BlogCategory> _categories = const [];
  bool _loadingCategories = true;
  bool _loadingPost = false;
  bool _publishing = false;
  Map<String, String> _fieldErrors = {};

  // HTML اولیه برای Editor در حالت ویرایش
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
    final catResult = await _service.getAllCategories();
    if (!mounted) return;
    if (catResult['success'] == true) {
      setState(() {
        _categories =
            (catResult['data'] as List? ?? const []).cast<BlogCategory>();
        _loadingCategories = false;
      });
    } else {
      setState(() => _loadingCategories = false);
      ToastService().showErrorGlobal(
        catResult['error']?.toString() ??
            'بارگذاری دسته‌بندی‌ها ناموفق بود؛ دوباره تلاش کنید.',
      );
    }
    if (_isEdit && mounted) await _loadPost();
  }

  Future<void> _loadPost() async {
    setState(() => _loadingPost = true);
    final result = await _service.getPost(widget.postId!);
    if (!mounted) return;
    if (result['success'] == true) {
      final post = result['data'] as BlogPost;
      setState(() {
        _controller.titleCtrl.text = BlogHtmlDocument.plainText(post.title);
        _controller.summaryCtrl.text = BlogHtmlDocument.plainText(post.summary);
        _initialBodyHtml = post.body;
        // Editor مبتنی بر Quill: سند کنترلر با HTML دریافتی از API
        // مقداردهی می‌شود (initialHtml فقط در حالت controller داخلی استفاده است)
        _editorController.document = Document.fromDelta(
          blogHtmlToDelta(post.body),
        );
        _controller.tagsText = (post.tagsText ?? '');
        _controller.isActive = post.isActive;
        _controller.schedule = post.publishAt?.toLocal();
        _controller.expireAt = post.expireAt?.toLocal();
        _controller.existingCoverUrl = post.coverImage;
        _controller.contentKeyCtrl.text = post.key ?? '';
        _controller.sortOrderCtrl.text = '${post.sortOrder}';
        _controller.ctaLabelCtrl.text = post.ctaLabel ?? '';
        _controller.ctaTargetCtrl.text = post.ctaTarget ?? '';
        if (post.category != null) {
          final cat = _categories
              .where((c) => c.id == post.category)
              .firstOrNull;
          if (cat != null) {
            if (cat.parent != null) {
              _controller.parentCategoryId = cat.parent;
              _controller.subCategoryId = cat.id;
            } else {
              _controller.parentCategoryId = cat.id;
              _controller.subCategoryId = null;
            }
          }
        }
        _loadingPost = false;
      });
    } else {
      setState(() => _loadingPost = false);
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در دریافت اطلاعات خبر',
      );
    }
  }

  /// ریشهٔ دسته‌ها برای فرم خبر — درخت «محتوای ثابت» اینجا نیست.
  List<BlogCategory> get _parents => _categories
      .where((c) => c.parent == null && !_isStaticCategory(c))
      .toList();

  int? get _selectedCategoryId =>
      _controller.subCategoryId ?? _controller.parentCategoryId;

  // ── محتوای ثابت: همان فرم، فیلدهای بیشتر فقط برای درخت «محتوای ثابت» ──

  BlogCategory? get _selectedCategory {
    final id = _selectedCategoryId;
    if (id == null) return null;
    return _categories.where((c) => c.id == id).firstOrNull;
  }

  bool _isStaticCategory(BlogCategory? cat) {
    if (cat == null) return false;
    if (cat.title == StaticContentCategories.root) return true;
    if (cat.parentTitle == StaticContentCategories.root) return true;
    if (cat.parent != null) {
      final parent = _categories.where((c) => c.id == cat.parent).firstOrNull;
      if (parent != null &&
          parent.parentTitle == StaticContentCategories.root) {
        return true;
      }
    }
    return false;
  }

  bool get _isStaticSelected => _isStaticCategory(_selectedCategory);

  bool get _isBannerSelected =>
      _isStaticSelected &&
      _selectedCategory?.title == StaticContentCategories.banner;

  bool get _needsCtaFields =>
      _isBannerSelected ||
      (_isStaticSelected &&
          _selectedCategory?.title == StaticContentCategories.homeSections);

  // ── انتخاب تصویر شاخص ──

  Future<void> _pickCover() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      final bytes = await file.length();
      if (bytes > _maxImageSize) {
        ToastService().showErrorGlobal(
          'حجم تصویر شاخص بیش از حد مجاز است (حداکثر ۵ مگابایت).',
        );
        return;
      }
      final Uint8List previewBytes = await file.readAsBytes();
      setState(() {
        _controller.coverFile = file;
        _controller.coverBytes = previewBytes;
        _controller.existingCoverUrl = null;
      });
      _clearError('cover_image');
    } catch (_) {
      ToastService().showErrorGlobal('انتخاب تصویر در این پلتفرم پشتیبانی نمی‌شود');
    }
  }

  // ── تاریخ/زمان انتشار (اختیاری — خالی = انتشار فوری) ──

  Future<void> _pickDateTime() async {
    HapticFeedback.lightImpact();
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: _controller.schedule ?? DateTime.now(),
        includeTime: true,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _controller.schedule = picked);
    _clearError('publish_at');
  }

  void _clearPublishDate() {
    setState(() => _controller.schedule = null);
    _clearError('publish_at');
  }

  /// تاریخ انقضا (اختیاری) — پس از آن خبر در فهرست‌های عمومی نمایش داده
  /// نمی‌شود. مقدار پیش‌فرض دیالوگ: ۳۰ روز بعد از تاریخ انتشار.
  Future<void> _pickExpireDate() async {
    HapticFeedback.lightImpact();
    final initial = _controller.expireAt ??
        (_controller.schedule ?? DateTime.now())
            .add(const Duration(days: 30));
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: initial,
        includeTime: true,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _controller.expireAt = picked);
    _clearError('expire_at');
  }

  void _clearExpireDate() {
    setState(() => _controller.expireAt = null);
    _clearError('expire_at');
  }

  // ── انتخاب دسته (Bottom Sheet) ──

  Future<void> _showCategorySheet() async {
    if (_loadingCategories) {
      ToastService().showInfoGlobal('در حال بارگذاری دسته‌بندی‌ها…');
      return;
    }
    // فقط دسته‌های خبری؛ درخت «محتوای ثابت» در فرم خبر دیده نمی‌شود.
    final roots = _parents.isNotEmpty
        ? _parents
        : _categories.where((c) => !_isStaticCategory(c)).toList();
    if (roots.isEmpty) {
      ToastService().showErrorGlobal('دسته‌بندی‌ای برای انتخاب وجود ندارد');
      return;
    }
    final searchCtrl = TextEditingController();
    String query = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final q = query.trim();
          final groups = <({BlogCategory parent, List<BlogCategory> children})>[];
          final rootIds = {for (final r in roots) r.id};
          for (final parent in roots) {
            final children = _categories
                .where(
                  (c) => c.parent == parent.id && !rootIds.contains(c.id),
                )
                .toList();
            if (q.isEmpty) {
              groups.add((parent: parent, children: children));
            } else if (parent.title.contains(q)) {
              groups.add((parent: parent, children: children));
            } else {
              final matched =
                  children.where((c) => c.title.contains(q)).toList();
              if (matched.isNotEmpty) {
                groups.add((parent: parent, children: matched));
              }
            }
          }
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Text(
                    'انتخاب دسته‌بندی',
                    style: _ts(16, FontWeight.w700, context.onSurface),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: searchCtrl,
                      onChanged: (v) => setSheetState(() => query = v),
                      style: _ts(14, FontWeight.w400, context.onSurface),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'جستجوی دسته‌بندی...',
                        hintStyle: _ts(13, FontWeight.w400, context.onSurfaceVariant),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: context.onSurfaceVariant,
                        ),
                        filled: true,
                        fillColor: context.surfaceContainerLow,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: context.outline),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: context.outline),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: context.primary500,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      children: [
                        for (final g in groups) ...[
                          ListTile(
                            dense: true,
                            title: Text(
                              g.parent.title,
                              style: _ts(15, FontWeight.w700, context.onSurface),
                            ),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              setState(() {
                                _controller.parentCategoryId = g.parent.id;
                                _controller.subCategoryId = null;
                              });
                              _clearError('category');
                            },
                          ),
                          for (final sub in g.children)
                            ListTile(
                              dense: true,
                              leading: Icon(
                                Icons.subdirectory_arrow_left_rounded,
                                size: 18,
                                color: context.onSurfaceVariant,
                              ),
                              title: Text(
                                sub.title,
                                style: _ts(14, FontWeight.w500, context.onSurface),
                              ),
                              onTap: () {
                                Navigator.of(sheetContext).pop();
                                setState(() {
                                  _controller.parentCategoryId = g.parent.id;
                                  _controller.subCategoryId = sub.id;
                                });
                                _clearError('category');
                              },
                            ),
                        ],
                        if (groups.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: Text(
                                'موردی یافت نشد',
                                style: _ts(13, FontWeight.w400, context.onSurfaceVariant),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          );
        },
      ),
    );
    searchCtrl.dispose();
  }

  String get _categoryLabel {
    BlogCategory? find(int? id) {
      if (id == null) return null;
      for (final c in _categories) {
        if (c.id == id) return c;
      }
      return null;
    }

    final parent = find(_controller.parentCategoryId);
    if (parent == null) return 'انتخاب نشده';
    final sub = find(_controller.subCategoryId);
    return sub == null ? parent.title : '${parent.title}  ›  ${sub.title}';
  }

  // ── ارسال ──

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
  String? _isoPublishAt() {
    final dt = _controller.schedule;
    return dt == null ? null : _isoOf(dt);
  }

  /// '' در ویرایش = پاک‌سازی انقضا (سرور رشته خالی را null می‌گیرد)؛
  /// null در ایجاد = اصلاً ارسال نشود.
  String? _isoExpireAt() {
    final dt = _controller.expireAt;
    if (dt != null) return _isoOf(dt);
    return _isEdit ? '' : null;
  }

  /// خواندن HTML پاک‌شده از Editor (HTML Contract)
  Future<String> _readBodyHtml() async {
    final raw = blogDeltaToHtml(_editorController.document.toDelta());
    return BlogHtmlDocument.normalizeForStorage(raw);
  }

  bool _validateLocally({required String bodyHtml}) {
    final errors = <String, String>{};
    if (_controller.titleCtrl.text.trim().isEmpty) {
      errors['title'] = 'عنوان الزامی است.';
    }
    if (!BlogHtmlDocument.hasContent(bodyHtml)) {
      errors['body'] = 'متن کامل الزامی است.';
    }
    if (_selectedCategoryId == null) {
      errors['category'] = 'انتخاب دسته‌بندی الزامی است.';
    }

    if (_isStaticSelected) {
      // محتوای ثابت: چکیده/برچسب اختیاری؛ «کلید محتوا» در این فرم وارد
      // نمی‌شود (از رجیستری/دیالوگ محتوای ثابت می‌آید).
      if (_isBannerSelected &&
          !_isEdit &&
          _controller.coverFile == null &&
          (_controller.existingCoverUrl == null ||
              _controller.existingCoverUrl!.isEmpty)) {
        errors['cover_image'] = 'برای بنر، تصویر الزامی است.';
      }
    } else {
      if (_controller.summaryCtrl.text.trim().isEmpty) {
        errors['summary'] = 'چکیده خبر الزامی است.';
      }
      if (_controller.tagsText.trim().isEmpty) {
        errors['tags_text'] = 'حداقل یک برچسب وارد کنید.';
      }
      if (!_isEdit && _controller.coverFile == null) {
        errors['cover_image'] = 'تصویر شاخص الزامی است.';
      }
    }

    // تاریخ انتشار اختیاری است؛ اگر پر شده بود فقط در حالت ایجاد بررسی می‌شود.
    final publishAt = _controller.schedule;
    if (!_isEdit && publishAt != null && publishAt.isBefore(DateTime.now())) {
      errors['publish_at'] = 'تاریخ انتشار نمی‌تواند در گذشته باشد.';
    }
    final expireAt = _controller.expireAt;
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
      ToastService().showErrorGlobal(errors.values.first);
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

  Future<void> _publish({required bool asDraft}) async {
    if (_publishing) return;

    // HTML Contract: خواندن و نرمال‌سازی HTML از Editor
    final bodyHtml = await _readBodyHtml();
    if (!_validateLocally(bodyHtml: bodyHtml)) return;

    setState(() => _publishing = true);

    final static = _isStaticSelected;
    // کلید خالی ارسال نمی‌شود: در ویرایش کلید رجیستری پست حفظ می‌گردد.
    final rawKey = _controller.contentKeyCtrl.text.trim().toLowerCase();
    final staticKey = static && rawKey.isNotEmpty ? rawKey : null;
    final sortOrder = static
        ? int.tryParse(
                _controller.sortOrderCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
            0
        : null;
    final ctaLabel =
        static && _needsCtaFields ? _controller.ctaLabelCtrl.text.trim() : null;
    final ctaTarget = static && _needsCtaFields
        ? _controller.ctaTargetCtrl.text.trim()
        : null;

    final Map<String, dynamic> result;
    if (_isEdit) {
      result = await _service.updatePost(
        id: widget.postId!,
        title: _controller.titleCtrl.text.trim(),
        summary: _controller.summaryCtrl.text.trim(),
        body: bodyHtml,
        tagsText: _controller.tagsText,
        isActive: asDraft ? false : _controller.isActive,
        // publish_at ارسال نمی‌شود: تاریخ انتشار خبر منتشرشده قابل تغییر نیست
        expireAtIso: _isoExpireAt(),
        category: _selectedCategoryId,
        cover: _controller.coverFile,
        key: staticKey,
        sortOrder: sortOrder,
        ctaLabel: ctaLabel,
        ctaTarget: ctaTarget,
      );
    } else {
      result = await _service.createPost(
        title: _controller.titleCtrl.text.trim(),
        summary: _controller.summaryCtrl.text.trim(),
        body: bodyHtml,
        tagsText: _controller.tagsText,
        isActive: asDraft ? false : _controller.isActive,
        publishAtIso: _isoPublishAt(),
        expireAtIso: _isoExpireAt(),
        category: _selectedCategoryId,
        cover: _controller.coverFile,
        key: staticKey,
        sortOrder: sortOrder,
        ctaLabel: ctaLabel,
        ctaTarget: ctaTarget,
      );
    }

    if (!mounted) return;
    setState(() => _publishing = false);

    if (result['success'] == true) {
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

  @override
  void dispose() {
    _editorController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingPost) {
      return MobilePageScaffold(
        topSafeArea: true,
        backgroundColor: context.scaffoldBackground,
        maxBodyWidth: _kDesignWidth,
        bodyPadding: const EdgeInsets.only(top: 16, bottom: 40),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return MobilePageScaffold(
      topSafeArea: true,
      backgroundColor: context.scaffoldBackground,
      maxBodyWidth: _kDesignWidth,
      bodyPadding: const EdgeInsets.only(
        top: 12,
        left: 14,
        right: 14,
        bottom: 140,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MobileStudioHeader(
            isEdit: _isEdit,
            isLive: _controller.isActive,
          ),
          const SizedBox(height: 14),
          _StudioCard(
            step: '۰۱',
            title: 'دسته‌بندی و انتشار',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CategorySelector(
                  label: _categoryLabel,
                  hasError: _errorFor('category') != null,
                  onTap: _showCategorySheet,
                ),
                if (_errorFor('category') != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _errorFor('category')!,
                    style: _ts(11.5, FontWeight.w500, context.error),
                  ),
                ],
                if (_isStaticSelected) ...[
                  const SizedBox(height: 18),
                  _StaticFields(
                    sortCtrl: _controller.sortOrderCtrl,
                    ctaLabelCtrl: _controller.ctaLabelCtrl,
                    ctaTargetCtrl: _controller.ctaTargetCtrl,
                    showCta: _needsCtaFields,
                    ctaTargetError: _errorFor('cta_target'),
                  ),
                ],
                const SizedBox(height: 14),
                _PublishSettings(
                  isEdit: _isEdit,
                  schedule: _controller.schedule,
                  isActive: _controller.isActive,
                  expireAt: _controller.expireAt,
                  publishAtError: _errorFor('publish_at'),
                  expireAtError: _errorFor('expire_at'),
                  onToggleActive: () => setState(
                    () => _controller.isActive = !_controller.isActive,
                  ),
                  onPickDate: _pickDateTime,
                  onClearDate: _clearPublishDate,
                  onPickExpire: _pickExpireDate,
                  onClearExpire: _clearExpireDate,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _StudioCard(
            step: '۰۲',
            title: 'محتوای خبر',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _NewsTitleField(
                  controller: _controller.titleCtrl,
                  errorText: _errorFor('title'),
                  onChanged: () => _clearError('title'),
                ),
                const SizedBox(height: 20),
                _NewsSummaryField(
                  controller: _controller.summaryCtrl,
                  errorText: _errorFor('summary'),
                  onChanged: () => _clearError('summary'),
                ),
                _EditorSection(
                  postId: widget.postId,
                  editorController: _editorController,
                  initialHtml: _initialBodyHtml,
                  errorText: _errorFor('body'),
                  onChanged: () => _clearError('body'),
                ),
                const SizedBox(height: 18),
                _TagsField(
                  controller: _controller.tagsCtrl,
                  errorText: _errorFor('tags_text'),
                  onChanged: (v) {
                    _controller.tagsText = v;
                    _clearError('tags_text');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _StudioCard(
            step: '۰۳',
            title: 'تصویر شاخص',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _FeaturedImageUpload(
                  coverFile: _controller.coverFile,
                  coverBytes: _controller.coverBytes,
                  existingCoverUrl: _controller.existingCoverUrl,
                  hasError: _errorFor('cover_image') != null,
                  onTap: _pickCover,
                ),
                if (_errorFor('cover_image') != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _errorFor('cover_image')!,
                    style: _ts(11.5, FontWeight.w500, context.error),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          _ActionButtons(
            isEdit: _isEdit,
            publishing: _publishing,
            onPublish: () => _publish(asDraft: false),
            onDraft: () => _publish(asDraft: true),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _MobileStudioHeader extends StatelessWidget {
  const _MobileStudioHeader({required this.isEdit, required this.isLive});

  final bool isEdit;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final chipTone = isLive ? context.success : context.warning;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [
            context.cardBackground,
            context.primary50,
            context.primary100,
          ],
        ),
        border: Border.all(color: context.outline.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: context.primary50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: context.primary200.withValues(alpha: 0.55),
              ),
            ),
            child: Icon(
              isEdit ? Icons.edit_note_rounded : Icons.auto_stories_rounded,
              color: context.primary500,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEdit ? 'ویرایش خبر' : 'ایجاد خبر جدید',
                  style: _ts(18, FontWeight.w800, context.onSurface, height: 1.25),
                ),
                const SizedBox(height: 4),
                Text(
                  isEdit
                      ? 'استودیوی ویرایش خبر'
                      : 'استودیوی حرفه‌ای انتشار خبر',
                  style: TextStyle(
                    fontFamily: _font,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: chipTone.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: chipTone.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              isLive ? 'آماده انتشار' : 'پیش‌نویس',
              style: _ts(11, FontWeight.w700, chipTone),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioCard extends StatelessWidget {
  const _StudioCard({
    required this.step,
    required this.title,
    required this.child,
  });

  final String step;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.outline),
        boxShadow: _softShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: context.primary500.withValues(alpha: 0.06),
              border: Border(
                bottom: BorderSide(color: context.divider),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.primary500,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    step,
                    style: _ts(11.5, FontWeight.w800, Colors.white),
                  ),
                ),
                const SizedBox(width: 10),
                Text(title, style: _ts(15, FontWeight.w800, context.onSurface)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
            child: child,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ۱. انتخاب دسته‌بندی
// ============================================================

class _CategorySelector extends StatelessWidget {
  const _CategorySelector({
    required this.label,
    required this.hasError,
    required this.onTap,
  });

  final String label;
  final bool hasError;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.studioSoft,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: hasError ? context.error : context.outline,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.primary500.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.folder_outlined,
                  size: 20,
                  color: context.primary500,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      textDirection: TextDirection.rtl,
                      text: TextSpan(
                        style: TextStyle(
                          fontFamily: _font,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                          color: context.onSurface,
                        ),
                        children: [
                          TextSpan(text: 'دسته‌بندی خبر '),
                          TextSpan(
                            text: '*',
                            style: TextStyle(color: context.error),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _ts(13.5, FontWeight.w500, context.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.keyboard_arrow_down_rounded,
                  size: 22, color: context.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ۱.۵ فیلدهای محتوای ثابت (ترتیب/CTA) — فقط برای درخت «محتوای ثابت»
// «کلید محتوا» اینجا وارد نمی‌شود؛ کلید رجیستری از دیالوگ محتوای ثابت
// می‌آید و در حالت ویرایش از خود پست حفظ می‌گردد.
// ============================================================

class _StaticFields extends StatelessWidget {
  const _StaticFields({
    required this.sortCtrl,
    required this.ctaLabelCtrl,
    required this.ctaTargetCtrl,
    required this.showCta,
    this.ctaTargetError,
  });

  final TextEditingController sortCtrl;
  final TextEditingController ctaLabelCtrl;
  final TextEditingController ctaTargetCtrl;
  final bool showCta;
  final String? ctaTargetError;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StaticLabeledField(
          label: 'ترتیب نمایش',
          controller: sortCtrl,
          hint: '۰',
          ltr: true,
          keyboardType: TextInputType.number,
        ),
        if (showCta) ...[
          const SizedBox(height: 16),
          _StaticLabeledField(
            label: 'متن دکمه (CTA)',
            controller: ctaLabelCtrl,
            hint: 'مثلاً مشاهده پلن‌ها',
          ),
          const SizedBox(height: 16),
          _StaticLabeledField(
            label: 'مقصد دکمه (CTA)',
            controller: ctaTargetCtrl,
            hint: '/customer-dashboard/support یا https://...',
            ltr: true,
            errorText: ctaTargetError,
          ),
        ],
      ],
    );
  }
}

class _StaticLabeledField extends StatelessWidget {
  const _StaticLabeledField({
    required this.label,
    required this.controller,
    required this.hint,
    this.ltr = false,
    this.keyboardType,
    this.errorText,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final bool ltr;
  final TextInputType? keyboardType;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: _font,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            height: 1.4,
            color: context.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          textAlign: ltr ? TextAlign.left : TextAlign.right,
          textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
          cursorColor: context.primary500,
          style: _ts(15, FontWeight.w500, context.onSurface),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: context.studioSoft,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: errorText != null ? context.error : context.outline,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: context.primary500),
            ),
            errorText: errorText,
            errorStyle: _ts(11.5, FontWeight.w500, context.error),
            hintText: hint,
            hintStyle: _ts(14, FontWeight.w400, context.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// ۲. عنوان خبر
// ============================================================

class _NewsTitleField extends StatelessWidget {
  const _NewsTitleField({
    required this.controller,
    required this.errorText,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String? errorText;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          textDirection: TextDirection.rtl,
          text: TextSpan(
            style: TextStyle(
              fontFamily: _font,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.4,
              color: context.onSurface,
            ),
            children: [
              TextSpan(text: 'عنوان خبر '),
              TextSpan(text: '*', style: TextStyle(color: context.error)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          onChanged: (_) => onChanged(),
          textAlign: TextAlign.right,
          textDirection: TextDirection.rtl,
          cursorColor: context.primary500,
          style: _ts(18, FontWeight.w800, context.onSurface, height: 1.45),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: context.studioSoft,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: errorText != null ? context.error : context.outline,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: context.primary500, width: 1.5),
            ),
            errorText: errorText,
            errorStyle: _ts(11.5, FontWeight.w500, context.error),
            hintText: 'عنوان خبر را وارد کنید...',
            hintStyle: _ts(15, FontWeight.w500, context.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// ۳. چکیده خبر + شمارنده کاراکتر
// ============================================================

class _NewsSummaryField extends StatelessWidget {
  const _NewsSummaryField({
    required this.controller,
    required this.errorText,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String? errorText;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          textDirection: TextDirection.rtl,
          text: TextSpan(
            style: TextStyle(
              fontFamily: _font,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.4,
              color: context.onSurface,
            ),
            children: [
              TextSpan(text: 'چکیده خبر '),
              TextSpan(text: '*', style: TextStyle(color: context.error)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 90),
          child: TextField(
            controller: controller,
            maxLength: 300,
            minLines: 3,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            onChanged: (_) => onChanged(),
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            textAlignVertical: TextAlignVertical.top,
            cursorColor: context.primary500,
            style: _ts(14.5, FontWeight.w500, context.onSurface),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: context.studioSoft,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: errorText != null ? context.error : context.outline,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: context.primary500, width: 1.5),
              ),
              errorText: errorText,
              errorStyle: _ts(11.5, FontWeight.w500, context.error),
              counterText: '',
              hintText:
                  'چکیده‌ی کوتاه از خبر را وارد کنید (حداکثر ۳۰۰ کاراکتر)',
              hintStyle: TextStyle(
                fontFamily: _font,
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: context.onSurfaceVariant,
                height: 1.6,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, value, _) => Text(
              '${_faNum(value.text.characters.length)} / ۳۰۰',
              style: _ts(13, FontWeight.w600, context.onSurfaceVariant),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// ۴. متن خبر — Editor مشترک (HTML Contract)
// ============================================================

class _EditorSection extends StatelessWidget {
  const _EditorSection({
    required this.postId,
    required this.editorController,
    required this.initialHtml,
    required this.errorText,
    required this.onChanged,
  });

  final int? postId;
  final QuillController editorController;
  final String? initialHtml;
  final String? errorText;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          textDirection: TextDirection.rtl,
          text: TextSpan(
            style: TextStyle(
              fontFamily: _font,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.4,
              color: context.onSurface,
            ),
            children: [
              TextSpan(text: 'متن خبر '),
              TextSpan(text: '*', style: TextStyle(color: context.error)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        BlogQuillEditor(
          // ValueKey بر اساس postId: اطمینان از لود صحیح HTML اولیه
          // هنگام باز کردن پست‌های مختلف (جلوگیری از بقایای سند قبلی)
          key: ValueKey<String?>('blog-quill-editor-$postId'),
          controller: editorController,
          initialHtml: initialHtml,
          height: 340,
          toolbarType: ToolbarType.full,
          errorText: errorText,
          onChanged: (_) => onChanged(),
        ),
      ],
    );
  }
}

// ============================================================
// ۵. برچسب‌ها
// ============================================================

class _TagsField extends StatelessWidget {
  const _TagsField({
    required this.controller,
    required this.errorText,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          textDirection: TextDirection.rtl,
          text: TextSpan(
            style: TextStyle(
              fontFamily: _font,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.4,
              color: context.onSurface,
            ),
            children: [
              TextSpan(text: 'برچسب‌ها '),
              TextSpan(text: '*', style: TextStyle(color: context.error)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          onChanged: onChanged,
          textAlign: TextAlign.right,
          textDirection: TextDirection.rtl,
          cursorColor: context.primary500,
          style: _ts(14.5, FontWeight.w500, context.onSurface),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: context.studioSoft,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: errorText != null ? context.error : context.outline,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: context.primary500),
            ),
            errorText: errorText,
            errorStyle: _ts(11.5, FontWeight.w500, context.error),
            hintText: 'برچسب‌ها را با ویرگول جدا کنید (مثال: فرهنگی، دانشگاه)',
            hintStyle: _ts(13.5, FontWeight.w400, context.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// ۶. تصویر شاخص
// ============================================================

class _FeaturedImageUpload extends StatelessWidget {
  const _FeaturedImageUpload({
    required this.coverFile,
    required this.coverBytes,
    required this.existingCoverUrl,
    required this.hasError,
    required this.onTap,
  });

  final dynamic coverFile; // XFile?
  final Uint8List? coverBytes;
  final String? existingCoverUrl;
  final bool hasError;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final coverUrl = existingCoverUrl == null
        ? null
        : MediaUrl.resolve(existingCoverUrl);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          textDirection: TextDirection.rtl,
          text: TextSpan(
            style: TextStyle(
              fontFamily: _font,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              height: 1.4,
              color: context.onSurface,
            ),
            children: [
              TextSpan(text: 'تصویر شاخص '),
              TextSpan(text: '*', style: TextStyle(color: context.error)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Material(
          color: context.studioUploadTint,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Container(
              height: 190,
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hasError ? context.error : context.primaryBorder,
                  width: 1.4,
                ),
              ),
              child: coverBytes != null
                  ? Image.memory(
                      coverBytes!,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (context, error, stackTrace) =>
                          _placeholder(context, selected: true),
                    )
                  : coverUrl != null
                      ? CachedNetImage(
                          coverUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _placeholder(context, selected: false),
                        )
                      : _placeholder(context, selected: coverFile != null),
            ),
          ),
        ),
      ],
    );
  }

  Widget _placeholder(BuildContext context, {required bool selected}) {
    return Center(
      child: Column(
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
          const SizedBox(height: 12),
          Text(
            selected
                ? 'تصویر انتخاب شد — برای تغییر کلیک کنید'
                : 'لمس برای انتخاب تصویر',
            style: _ts(14.5, FontWeight.w800, context.primary500),
          ),
          const SizedBox(height: 6),
          Text(
            'حداکثر حجم ۵ مگابایت',
            style: _ts(12.5, FontWeight.w400, context.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ۷. تنظیمات انتشار
// ============================================================

class _PublishSettings extends StatelessWidget {
  const _PublishSettings({
    required this.isEdit,
    required this.schedule,
    required this.isActive,
    required this.expireAt,
    required this.publishAtError,
    required this.expireAtError,
    required this.onToggleActive,
    required this.onPickDate,
    required this.onClearDate,
    required this.onPickExpire,
    required this.onClearExpire,
  });

  /// در حالت ویرایش، کارت «زمان انتشار» نمایش داده نمی‌شود:
  /// تاریخ انتشار خبر منتشرشده قابل تغییر نیست.
  final bool isEdit;
  final DateTime? schedule;
  final bool isActive;
  final DateTime? expireAt;
  final String? publishAtError;
  final String? expireAtError;
  final VoidCallback onToggleActive;
  final VoidCallback onPickDate;
  final VoidCallback onClearDate;
  final VoidCallback onPickExpire;
  final VoidCallback onClearExpire;

  String _jalali(DateTime dt) {
    final j = Jalali.fromDateTime(dt);
    return '${_faNum(j.year)}/${_faNum(j.month).padLeft(2, '۰')}/${_faNum(j.day).padLeft(2, '۰')}'
        ' — ${_faNum(dt.hour).padLeft(2, '۰')}:${_faNum(dt.minute).padLeft(2, '۰')}';
  }

  String get _dateText =>
      schedule == null ? 'انتشار فوری (بدون تاریخ)' : _jalali(schedule!);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isEdit) ...[
              Expanded(child: _scheduleCard(context)),
              const SizedBox(width: 12),
            ],
            Expanded(child: _activeCard(context)),
          ],
        ),
        const SizedBox(height: 12),
        _expireCard(context),
        if (expireAtError != null) ...[
          const SizedBox(height: 6),
          Text(expireAtError!, style: _ts(11.5, FontWeight.w500, context.error)),
        ],
      ],
    );
  }

  Widget _scheduleCard(BuildContext context) {
    return Material(
      color: context.studioSoft,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onPickDate,
        child: Container(
          height: 96,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: publishAtError != null ? context.error : context.outline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_today_outlined,
                      size: 18, color: context.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text(
                    'زمان انتشار',
                    style: _ts(17, FontWeight.w800, context.onSurface),
                  ),
                  const Spacer(),
                  if (schedule != null)
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: onClearDate,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        child: Text(
                          'حذف',
                          style: _ts(12, FontWeight.w600, context.primary500),
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                _dateText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _ts(14, FontWeight.w800,
                    schedule == null ? context.onSurfaceVariant : context.onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// کارت تاریخ انقضا — اختیاری؛ «بدون انقضا» یعنی هرگز منقضی نمی‌شود.
  Widget _expireCard(BuildContext context) {
    final dt = expireAt;
    return Material(
      color: context.studioSoft,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onPickExpire,
        child: Container(
          height: 96,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: expireAtError != null ? context.error : context.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.event_busy_outlined,
                      size: 18, color: context.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Text(
                    'تاریخ انقضا',
                    style: _ts(14, FontWeight.w700, context.onSurface),
                  ),
                  const Spacer(),
                  if (dt != null)
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: onClearExpire,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        child: Text(
                          'حذف',
                          style: _ts(12, FontWeight.w600, context.primary500),
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                dt == null ? 'بدون انقضا' : _jalali(dt),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _ts(
                    14, FontWeight.w800, dt == null ? context.onSurfaceVariant : context.onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _activeCard(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      height: 96,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: isActive
            ? context.primary500.withValues(alpha: 0.12)
            : context.surfaceContainerLow,
        border: Border.all(
          color: isActive ? context.primary500.withValues(alpha: 0.35) : context.outline,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'خبر منتشر شود',
                  style: _ts(14.5, FontWeight.w800, context.onSurface),
                ),
                const SizedBox(height: 5),
                Text(
                  isActive ? 'نمایش در سایت' : 'فقط پیش‌نویس',
                  style: _ts(12, FontWeight.w500, context.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onToggleActive,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              width: 50,
              height: 30,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: isActive ? context.primary500 : context.outline,
                borderRadius: BorderRadius.circular(8),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                alignment: isActive
                    ? AlignmentDirectional.centerEnd
                    : AlignmentDirectional.centerStart,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ۸. دکمه‌های نهایی
// ============================================================

class _ActionButtons extends StatelessWidget {
  const _ActionButtons({
    required this.isEdit,
    required this.publishing,
    required this.onPublish,
    required this.onDraft,
  });

  final bool isEdit;
  final bool publishing;
  final VoidCallback onPublish;
  final VoidCallback onDraft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.outline),
        boxShadow: _softShadow(context),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: publishing ? null : onPublish,
                child: Ink(
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: context.primary500,
                  ),
                  child: Center(
                    child: publishing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.telegram_rounded,
                                  size: 20, color: Colors.white),
                              const SizedBox(width: 7),
                              Text(
                                isEdit ? 'ذخیره تغییرات' : 'انتشار خبر',
                                style: _ts(14, FontWeight.w800, Colors.white),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: Material(
              color: context.studioSoft,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: publishing ? null : onDraft,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.outline),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.save_outlined,
                          size: 18, color: context.studioInkMid),
                      const SizedBox(width: 6),
                      Text(
                        'پیش‌نویس',
                        style: _ts(13, FontWeight.w800, context.studioInkMid),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 🧩 Controller
// ============================================================

class _Controller {
  final TextEditingController titleCtrl = TextEditingController();
  final TextEditingController summaryCtrl = TextEditingController();
  final TextEditingController tagsCtrl = TextEditingController();
  // فیلدهای محتوای ثابت (نمایش شرطی بر اساس دسته — همان فرم بلاگ)
  final TextEditingController contentKeyCtrl = TextEditingController();
  final TextEditingController sortOrderCtrl = TextEditingController(text: '0');
  final TextEditingController ctaLabelCtrl = TextEditingController();
  final TextEditingController ctaTargetCtrl = TextEditingController();

  int? parentCategoryId;
  int? subCategoryId;
  String tagsText = '';
  bool isActive = true;
  dynamic coverFile; // XFile?
  Uint8List? coverBytes;
  String? existingCoverUrl;
  // تاریخ انتشار اختیاری است؛ خالی = انتشار فوری (بک‌اند «اکنون» می‌گذارد)
  DateTime? schedule;
  DateTime? expireAt;

  void dispose() {
    titleCtrl.dispose();
    summaryCtrl.dispose();
    tagsCtrl.dispose();
    contentKeyCtrl.dispose();
    sortOrderCtrl.dispose();
    ctaLabelCtrl.dispose();
    ctaTargetCtrl.dispose();
  }
}
