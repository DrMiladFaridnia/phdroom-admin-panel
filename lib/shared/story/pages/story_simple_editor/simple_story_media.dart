// lib/app/pages/story_simple_editor/simple_story_media.dart
//
// افزودنِ رسانه در ادیتور ساده: یک ضربه، یک فایل، بی‌هیچ پرسشِ «کجا بنشیند؟»
// یا «عکس یا ویدیو؟». رسانه همیشه روی همان اسلاید واحد است — همان `image_url`/
// `video_url` خودِ `StoryItem` که موتور رندرِ مشترک زیرِ همهٔ لایه‌ها می‌گذارد.
// ادیتور ساده همیشه یک بوم دارد؛ رسانهٔ تازه رسانهٔ قبلی را عوض می‌کند و
// هرگز اسلاید دوم نمی‌سازد.
//
// آپلود همان `editor.startUpload` ادیتور پیشرفته است (`assets/` سرور، سقف
// حجم از `meta/limits`); نه endpoint تازه‌ای هست نه فایلِ محلی در سند.
// در حین ویرایش فقط آپلود فایل انجام می‌شود — ذخیرهٔ سند تا انتشار موکول است.
//
// عملکرد: روی موبایل/دسکتاپ بومی، فایل از مسیر دیسک استریم می‌شود و کل بایت‌ها
// در حافظهٔ UI لود نمی‌شوند — فقط روی وب (بدون path معتبر) bytes لازم است.

import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_editor/story_editor_controller.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_kit.dart';

/// دوربین روی میز کار (ویندوز/لینوکس/مک) پشتیبانی ندارد.
bool get simpleStoryCameraSupported =>
    !kIsWeb && !(Platform.isWindows || Platform.isLinux || Platform.isMacOS);

/// پسوندهای ویدیوی مجاز — همان قرارداد سرور (`ALLOWED_VIDEO_EXTENSIONS`).
const kSimpleStoryVideoExtensions = <String>['mp4', 'mov', 'webm', 'm4v'];

/// جلوگیری از دوبار زدن همزمان انتخاب رسانه.
bool _mediaPickLocked = false;

/// دیالوگ انتخاب «تصویر یا ویدیو» — همیشه دو گزینه.
Future<String?> showSimpleStoryMediaChoice(BuildContext context) {
  return showDialog<String>(
    context: context,
    useRootNavigator: true,
    builder: (ctx) {
      final onSurface = Theme.of(ctx).colorScheme.onSurface;
      return AlertDialog(
        title: Text(
          'افزودن رسانه',
          style: AdminText.ts(16, FontWeight.w800, onSurface),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.image_outlined, color: onSurface),
              title: Text(
                'تصویر',
                style: AdminText.ts(15, FontWeight.w700, onSurface),
              ),
              onTap: () => Navigator.of(ctx, rootNavigator: true).pop('IMAGE'),
            ),
            ListTile(
              leading: Icon(Icons.movie_outlined, color: onSurface),
              title: Text(
                'ویدیو',
                style: AdminText.ts(15, FontWeight.w700, onSurface),
              ),
              subtitle: Text(
                'MP4 / MOV / WEBM / M4V',
                style: AdminText.ts(
                  12,
                  FontWeight.w500,
                  onSurface.withValues(alpha: 0.7),
                ),
              ),
              onTap: () => Navigator.of(ctx, rootNavigator: true).pop('VIDEO'),
            ),
          ],
        ),
      );
    },
  );
}

String _basename(String path) {
  final parts = path.split(RegExp(r'[\\/]'));
  return parts.isEmpty ? path : parts.last;
}

String _extensionOf(String name) {
  final base = _basename(name).trim();
  final dot = base.lastIndexOf('.');
  if (dot <= 0 || dot >= base.length - 1) return '';
  return base.substring(dot + 1).toLowerCase();
}

String _ensureVideoFilename(String rawName, String? path) {
  var name = rawName.trim();
  if (name.isEmpty && path != null && path.isNotEmpty) {
    name = _basename(path);
  }
  if (name.isEmpty) return 'story.mp4';
  final ext = _extensionOf(name);
  if (kSimpleStoryVideoExtensions.contains(ext)) return name;
  // پسوند از مسیر؛ اگر نبود پیش‌فرض mp4.
  if (path != null) {
    final pathExt = _extensionOf(path);
    if (kSimpleStoryVideoExtensions.contains(pathExt)) {
      final stem = name.contains('.')
          ? name.substring(0, name.lastIndexOf('.'))
          : name;
      return '$stem.$pathExt';
    }
  }
  final stem = name.contains('.')
      ? name.substring(0, name.lastIndexOf('.'))
      : name;
  return '$stem.mp4';
}

/// انتخاب فایل استوری.
///
/// ویدیو: موبایل از گالری ویدیو؛ دسکتاپ/وب از FilePicker با پسوندهای مجاز سرور.
Future<XFile?> _pickStoryMediaFile({
  required bool isVideo,
  required ImageSource source,
}) async {
  if (isVideo) {
    final mobileGallery = !kIsWeb &&
        (Platform.isAndroid || Platform.isIOS) &&
        source == ImageSource.gallery;
    if (mobileGallery || source == ImageSource.camera) {
      if (source == ImageSource.camera && !simpleStoryCameraSupported) {
        // روی دسکتاپ دوربین نداریم؛ فایل‌سیستم.
      } else if (mobileGallery ||
          (source == ImageSource.camera && simpleStoryCameraSupported)) {
        final picked = await ImagePicker().pickVideo(source: source);
        if (picked == null) return null;
        final name = _ensureVideoFilename(picked.name, picked.path);
        if (picked.name == name) return picked;
        return XFile(picked.path, name: name);
      }
    }
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: kSimpleStoryVideoExtensions,
      withData: kIsWeb,
      allowMultiple: false,
    );
    final p = (result?.files ?? const <PlatformFile>[]).isEmpty
        ? null
        : result!.files.first;
    if (p == null) return null;
    final name = _ensureVideoFilename(
      p.name,
      p.path,
    );
    final ext = _extensionOf(name);
    if (!kSimpleStoryVideoExtensions.contains(ext)) {
      return null;
    }
    if (p.bytes != null && p.bytes!.isNotEmpty) {
      return XFile.fromData(
        p.bytes!,
        name: name,
        length: p.bytes!.length,
        mimeType: 'video/$ext',
      );
    }
    if (p.path != null && p.path!.isNotEmpty) {
      return XFile(p.path!, name: name);
    }
    return null;
  }

  if (kIsWeb && source == ImageSource.gallery) {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
      allowMultiple: false,
    );
    final p = (result?.files ?? const <PlatformFile>[]).isEmpty
        ? null
        : result!.files.first;
    if (p == null) return null;
    final name = (p.name).trim().isNotEmpty ? p.name : 'story.jpg';
    if (p.bytes != null && p.bytes!.isNotEmpty) {
      return XFile.fromData(
        p.bytes!,
        name: name,
        length: p.bytes!.length,
      );
    }
    if (p.path != null && p.path!.isNotEmpty) {
      return XFile(p.path!, name: name);
    }
    return null;
  }

  final picker = ImagePicker();
  if (source == ImageSource.camera) {
    return picker.pickImage(
      source: source,
      maxWidth: 1440,
      maxHeight: 2560,
      imageQuality: 85,
    );
  }
  return picker.pickImage(
    source: source,
    maxWidth: 1440,
    maxHeight: 2560,
    imageQuality: 85,
  );
}

/// اندازهٔ فایل بدون خواندن کامل در حافظه (هرجا ممکن باشد).
Future<int> _mediaByteLength(XFile file) async {
  try {
    final length = await file.length();
    if (length > 0) return length;
  } catch (_) {}
  if (!kIsWeb) {
    final path = file.path;
    if (path.isNotEmpty && !path.startsWith('blob:')) {
      try {
        return await File(path).length();
      } catch (_) {}
    }
  }
  final bytes = await file.readAsBytes();
  return bytes.length;
}

/// مسیر دیسک قابل‌استریم برای آپلود؛ روی وب معمولاً null است.
String? _streamablePath(XFile file) {
  if (kIsWeb) return null;
  final path = file.path.trim();
  if (path.isEmpty || path.startsWith('blob:')) return null;
  return path;
}

/// اسلاید رسانه دارد اگر فایلِ اسلاید یا لایهٔ IMAGE داشته باشد.
bool _slideHasVisual(StorySlideDraft slide) {
  if (slide.hasMedia) return true;
  for (final layer in slide.view.layers) {
    if (layer.type == 'IMAGE') return true;
  }
  return false;
}

/// اسلاید واحد ادیتور ساده — هرگز اسلاید دوم ساخته نمی‌شود.
StorySlideDraft? _mediaSlide(StoryEditorController editor) {
  final current = editor.selectedSlide;
  if (current != null) return current;
  if (editor.slides.isNotEmpty) {
    editor.selectSlide(0);
    return editor.selectedSlide;
  }
  return editor.addSlide() ? editor.selectedSlide : null;
}

/// رسانهٔ قبلی روی همان اسلاید پاک می‌شود تا فایل تازه جایش بنشیند.
void _clearSlideMedia(StoryEditorController editor, StorySlideDraft slide) {
  final mediaIds = slide.view.layers
      .where((row) => row.type == 'IMAGE' || row.type == 'VIDEO')
      .map((row) => row.id)
      .where((id) => id.isNotEmpty)
      .toList();
  for (final id in mediaIds) {
    editor.removeLayer(id);
  }
  slide.imageUrl = null;
  slide.imageAssetId = null;
  slide.videoUrl = null;
  slide.videoAssetId = null;
  slide.thumbnailUrl = null;
}

/// زمان ثابتِ اسلایدِ ساده — همیشه ۳۰ ثانیه، بی‌گزینهٔ «بیشتر».
const int kSimpleStorySlideMs = 30000;

/// سنجش مدتِ ویدیو *پیش* از آپلود: هم سقفِ هر فایل زود چک می‌شود، هم همان
/// عدد مدتِ اسلاید می‌شود تا بیننده بداند فایل چند ثانیه است.
Future<int?> simpleStoryProbeVideoDuration(XFile file) async {
  VideoPlayerController? controller;
  try {
    final path = file.path;
    if (kIsWeb || path.startsWith('blob:')) {
      controller = VideoPlayerController.networkUrl(Uri.parse(path));
    } else {
      controller = VideoPlayerController.file(File(path));
    }
    await controller.initialize().timeout(const Duration(seconds: 12));
    final durationMs = controller.value.duration.inMilliseconds;
    await controller.dispose();
    controller = null;
    return durationMs > 0 ? durationMs : null;
  } catch (_) {
    if (controller != null) {
      try {
        await controller.dispose();
      } catch (_) {}
    }
    return null;
  }
}

/// سنجش مدتِ ویدیو — همان `simpleStoryProbeVideoDuration`، ولی به‌شکلِ یک
/// متغیر تا تست بتواند جایش عدد بگذارد.
Future<int?> Function(XFile file) simpleStoryVideoDurationProbe =
    simpleStoryProbeVideoDuration;

/// دیالوگ لودینگ غیرقابل‌بستن — تا کاربر فکر نکند صفحه قفل شده.
Future<T?> _withMediaBusy<T>(
  BuildContext context,
  String message,
  Future<T> Function() work,
) async {
  if (!context.mounted) return null;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (ctx) {
      return PopScope(
        canPop: false,
        child: Center(
          child: Material(
            color: Theme.of(ctx).colorScheme.surface,
            elevation: 8,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: Theme.of(ctx).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(ctx).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'لطفاً صبر کنید…',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(ctx)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
  try {
    return await work();
  } finally {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}

/// «یک فایل بردار و بنشین پایینِ اسلاید» — با تنظیماتِ پیش‌فرضِ ثابت.
///
/// `true` = فایل انتخاب و آپلود شد؛ `false` = انصراف/خطا.
Future<bool> simpleStoryAddMedia(
  BuildContext context,
  StoryEditorController editor, {
  required String mediaType,
  ImageSource source = ImageSource.gallery,
  XFile? file,
  bool replace = false,
}) async {
  if (_mediaPickLocked) return false;
  if (!editor.canMutateCurrent) {
    ToastService().showInfo(
      context,
      editor.lockSavedSlides && editor.selectedSlide?.id != null
          ? 'اسلاید ذخیره‌شده فقط حذف می‌شود.'
          : editor.readOnlyReason,
    );
    return false;
  }
  final isVideo = mediaType.toUpperCase() == 'VIDEO';
  final slide = _mediaSlide(editor);
  if (slide == null) {
    ToastService().showInfo(
      context,
      editor.saveError ?? 'بوم استوری آماده نشد.',
    );
    return false;
  }
  // تک‌اسلاید: رسانهٔ تازه همیشه جایگزین رسانهٔ قبلی روی همان بوم است.
  if (replace || _slideHasVisual(slide)) {
    _clearSlideMedia(editor, slide);
  }
  final slideTarget = slide;
  _mediaPickLocked = true;
  try {
    final picked =
        file ?? await _pickStoryMediaFile(isVideo: isVideo, source: source);
    if (picked == null || !context.mounted) return false;

    if (isVideo) {
      final ext = _extensionOf(picked.name);
      if (!kSimpleStoryVideoExtensions.contains(ext)) {
        ToastService().showInfo(
          context,
          'فرمت «${picked.name}» مجاز نیست. فرمت‌های مجاز: MP4، MOV، WEBM، M4V.',
        );
        return false;
      }
    }

    final ok = await _withMediaBusy<bool>(
      context,
      isVideo ? 'در حال بارگذاری ویدیو…' : 'در حال بارگذاری تصویر…',
      () async {
        final byteLength = await _mediaByteLength(picked);
        if (!context.mounted) return false;
        final limit = isVideo
            ? editor.limits.maxVideoBytes
            : editor.limits.maxImageBytes;
        if (byteLength > limit) {
          ToastService().showInfo(
            context,
            'حجم فایل از سقفِ مجازِ سرور (${_megaBytes(limit)} مگابایت) بیشتر است.',
          );
          return false;
        }

        final budget = editor.mediaBytesLimit;
        if (budget > 0 && editor.mediaBytesUsed + byteLength > budget) {
          ToastService().showInfo(
            context,
            'سقف حجم فایل‌های این استوری ${_megaBytes(budget)} مگابایت است و '
            '${_megaBytes(editor.mediaBytesUsed)} مگابایت از آن پر شده؛ این فایل '
            '${_megaBytes(byteLength)} مگابایت است. یک اسلاید را حذف کن یا '
            'فایل کوچک‌تر بفرست.',
          );
          return false;
        }

        int? durationMs;
        if (isVideo) {
          durationMs = await simpleStoryVideoDurationProbe(picked);
          if (!context.mounted) return false;
          final cap = editor.limits.maxVideoDurationMs;
          if (durationMs != null && cap > 0 && durationMs > cap) {
            ToastService().showInfo(
              context,
              'مدت این ویدیو ${_seconds(durationMs)} ثانیه است؛ سقفِ هر فایل '
              '${_seconds(cap)} ثانیه است.',
            );
            return false;
          }
        }

        simpleStoryEnsureTitle(editor);

        // بومی: استریم از path. وب: فقط وقتی لازم است bytes بخوان.
        final path = _streamablePath(picked);
        Uint8List? bytes;
        if (path == null) {
          bytes = await picked.readAsBytes();
          if (!context.mounted) return false;
        }

        final uploadName = isVideo
            ? _ensureVideoFilename(picked.name, path ?? picked.path)
            : (picked.name.trim().isEmpty ? 'story.jpg' : picked.name);

        // تصویر و ویدیو هر دو روی رسانهٔ اسلاید — نه لایهٔ IMAGE جدا
        // (لایه + still = تصویر دوگانه در Viewer).
        final task = await editor.startUpload(
          slide: slideTarget,
          mediaType: mediaType,
          target: StoryUploadTarget.slideMedia,
          filePath: path,
          bytes: bytes,
          filename: uploadName,
          declaredDurationMs: durationMs,
        );
        if (!context.mounted) return false;
        if (task == null) {
          ToastService().showInfo(
            context,
            editor.saveError ?? 'آپلود آغاز نشد.',
          );
          return false;
        }
        if (task.isFailed) {
          // شکست واقعی؛ overlay ادیتور دکمهٔ تلاش مجدد را نشان می‌دهد.
          return false;
        }
        editor.setSlideType(slideTarget, mediaType.toUpperCase());
        if (slideTarget.background['type'] != 'color') {
          editor.setBackground(const {'type': 'color', 'color': '#101010'});
        }
        if (isVideo && durationMs != null && durationMs > 0) {
          editor.setSlideDuration(slideTarget, durationMs);
          return true;
        }
        editor.setSlideDuration(slideTarget, kSimpleStorySlideMs);
        return true;
      },
    );
    return ok == true;
  } finally {
    _mediaPickLocked = false;
  }
}

String _megaBytes(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(0);

String _seconds(int milliseconds) => (milliseconds / 1000).round().toString();
