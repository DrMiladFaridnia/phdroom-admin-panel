// lib/app/core/static/static_poster.dart
//
// 🖼️ پوستر/تصویر بالای صفحه — از محتوای مدیریتشده (CMS) لود می‌شود.
//
// الگو: تصویر بخش از کلید محتوای ثابت خوانده می‌شود (cover_image همان
// زیرساخت رسانه‌ی بلاگ). در نبود تصویر مدیریتشده → asset محلی؛
// در خرابی asset → آیکن/تصویر پیش‌فرض (قوانین #۴۷/#۴۸).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/static_content_provider.dart';
import 'package:smart_admin_app/shared/_host/app/core/static/static_content.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

class StaticPoster extends StatefulWidget {
  const StaticPoster({
    super.key,
    required this.contentKey,
    required this.fallbackAsset,
    this.fallbackIcon = Icons.image_outlined,
    this.height = 170,
    this.borderRadius = 16,
  });

  /// کلید محتوای ثابت (مثلاً StaticContentKeys.aboutUsPoster)
  final String contentKey;

  /// asset محلی برای fallback
  final String fallbackAsset;

  /// آیکن زمانی که هیچ تصویری موجود نیست
  final IconData fallbackIcon;

  final double height;
  final double borderRadius;

  @override
  State<StaticPoster> createState() => _StaticPosterState();
}

class _StaticPosterState extends State<StaticPoster> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        final provider = Provider.of<StaticContentProvider>(
          context,
          listen: false,
        );
        provider.loadKeys([widget.contentKey]).then((_) {
          if (mounted) setState(() => _loading = false);
        });
      } catch (_) {
        if (mounted) setState(() => _loading = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    String? cmsUrl;
    String? cmsAsset;
    try {
      final provider = Provider.of<StaticContentProvider>(context);
      final BlogPost? post = provider.content(widget.contentKey);
      // همان جفت استاندارد: فایل آپلودشده (/media/…) با resolve،
      // و مسیر asset پروژه همان‌جا می‌ماند (وگرنه Image.network
      // روی «assets/…» می‌شکست و پوستر پیش‌فرض جای تصویر مدیر می‌آمد).
      cmsUrl = staticCoverUrl(post);
      cmsAsset = staticImageAsset(post?.coverImage);
    } catch (_) {}

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: _buildImage(cmsUrl, cmsAsset),
      ),
    );
  }

  Widget _buildImage(String? cmsUrl, String? cmsAsset) {
    // ۱) تصویر مدیریتشده (CMS)
    if (cmsAsset != null) {
      return SmartImage.asset(
        cmsAsset,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackAsset(),
      );
    }
    if (cmsUrl != null && cmsUrl.isNotEmpty) {
      return Image.network(
        cmsUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return _placeholderBox();
        },
        errorBuilder: (_, _, _) => _fallbackAsset(),
      );
    }
    if (_loading) return _placeholderBox();
    // ۲) fallback به asset محلی
    return _fallbackAsset();
  }

  Widget _fallbackAsset() {
    return SmartImage.asset(
      widget.fallbackAsset,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _placeholderBox(),
    );
  }

  Widget _placeholderBox() {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Icon(
        widget.fallbackIcon,
        size: 40,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
