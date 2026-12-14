// lib/app/core/helpers/fuctions/_get_image.dart

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/story/pages/utils/story_cover.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

// ==================== Base URL برای تصاویر ====================
const String _baseImageUrl = AppConfig.apiBaseUrl; // ← آدرس سرورت

String _getFullImageUrl(String? imagePath) {
  if (imagePath == null || imagePath.isEmpty) return '';
  if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
    return imagePath;
  }
  // اگر با /media/ یا /static/ شروع شد، baseUrl رو اضافه کن
  if (imagePath.startsWith('/media/') || imagePath.startsWith('/static/')) {
    return '$_baseImageUrl$imagePath';
  }
  return imagePath;
}

Widget? getImageType(
  String? imagePath, {
  double? height = 40,
  double? width = 40,
  BoxFit fit = BoxFit.contain,
  Alignment alignment = Alignment.center,
  ColorFilter? colorFilter,
}) {
  if (imagePath == null || imagePath.isEmpty) return null;

  final fullPath = _getFullImageUrl(imagePath);

  final _extension = fullPath.split('.').lastOrNull?.toLowerCase();
  if (_extension == null) return null;

  final isNetworkImage = fullPath.startsWith(RegExp(r'https?://'));

  if (_extension == 'svg') {
    final svgNetwork = isNetworkImage || SmartImage.isMoved(fullPath);
    final svgUrl = SmartImage.isMoved(fullPath) ? SmartImage.toUrl(fullPath) : fullPath;
    if (svgNetwork) {
      return SvgPicture.network(
        svgUrl,
        height: height,
        width: width,
        fit: fit,
        alignment: alignment,
        colorFilter: colorFilter,
      );
    }
    return SvgPicture.asset(
      fullPath,
      height: height,
      width: width,
      fit: fit,
      alignment: alignment,
      colorFilter: colorFilter,
    );
  }

  if (isNetworkImage) {
    return Image.network(
      fullPath,
      height: height,
      width: width,
      fit: fit,
      alignment: alignment,
      loadingBuilder: (ctx, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          height: height,
          width: width,
          color: Colors.grey.shade200,
          child: const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        return Container(
          height: height,
          width: width,
          color: Colors.grey.shade200,
          child: Icon(
            Icons.broken_image,
            size: height ?? 40,
            color: Colors.grey.shade400,
          ),
        );
      },
    );
  } else {
    return SmartImage.asset(
      fullPath,
      height: height,
      width: width,
      fit: fit,
      alignment: alignment,
    );
  }
}

// ==================== AnimageWidget ====================
class AnimageWidget extends StatelessWidget {
  const AnimageWidget({
    super.key,
    this.imagePath,
    this.height,
    this.width,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.colorFilter,
  });

  final String? imagePath;
  final double? height;
  final double? width;
  final BoxFit fit;
  final Alignment alignment;
  final ColorFilter? colorFilter;

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);

    // مسیر خالی → کاور پیش‌فرض استوری متنی (نه آیکن ساختمان خاکستری).
    final effectivePath = (imagePath == null || imagePath!.trim().isEmpty)
        ? StoryCover.resolve(null)
        : imagePath!;

    final fullPath = _getFullImageUrl(effectivePath);
    final _extension = fullPath.split('.').last.toLowerCase();
    final _isNetworkImage = fullPath.startsWith(RegExp(r'https?://'));

    if (_extension == 'svg') {
      final svgNetwork = _isNetworkImage || SmartImage.isMoved(fullPath);
      final svgUrl =
          SmartImage.isMoved(fullPath) ? SmartImage.toUrl(fullPath) : fullPath;
      if (svgNetwork) {
        return SvgPicture.network(
          svgUrl,
          height: height,
          width: width,
          fit: fit,
          alignment: alignment,
        );
      }
      return SvgPicture.asset(
        fullPath,
        height: height,
        width: width,
        fit: fit,
        alignment: alignment,
      );
    }

    if (_isNetworkImage) {
      return Image.network(
        fullPath,
        height: height,
        width: width,
        fit: fit,
        alignment: alignment,
        loadingBuilder: (ctx, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            height: height,
            width: width,
            color: Colors.grey.shade200,
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          final fallback = StoryCover.resolve(null);
          if (fullPath == fallback || fullPath.endsWith('text_story_cover.jpg')) {
            return ColoredBox(
              color: _theme.colorScheme.primary.withOpacity(0.12),
              child: SizedBox(height: height, width: width),
            );
          }
          return Image.network(
            fallback,
            height: height,
            width: width,
            fit: fit,
            alignment: alignment,
            errorBuilder: (_, __, ___) => ColoredBox(
              color: _theme.colorScheme.primary.withOpacity(0.12),
              child: SizedBox(height: height, width: width),
            ),
          );
        },
      );
    }

    return SmartImage.asset(
      fullPath,
      height: height,
      width: width,
      fit: fit,
      alignment: alignment,
    );
  }
}
