// رپر model_viewer_plus با فالبک تصویر برای وب/موبایل.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/law/hatef_app_law.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

bool supportsGameModelViewer() {
  if (kIsWeb) return true;
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
    case TargetPlatform.iOS:
      return true;
    default:
      return false;
  }
}

class GameModelViewer extends StatelessWidget {
  const GameModelViewer({
    super.key,
    required this.src,
    required this.fallbackAsset,
    this.autoRotate = true,
    this.cameraControls = true,
    this.height = 220,
    this.borderRadius,
  });

  final String src;
  final String fallbackAsset;
  final bool autoRotate;
  final bool cameraControls;
  final double height;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(HatefLaw.radiusLg);
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: context.gameCardBack),
            SmartImage.asset(
              fallbackAsset,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) => ColoredBox(
                color: context.gameStageMid,
                child: Icon(
                  Icons.view_in_ar_rounded,
                  color: context.onGameStage.withValues(alpha: 0.55),
                  size: 48,
                ),
              ),
            ),
            if (supportsGameModelViewer())
              ModelViewer(
                key: ValueKey('$src-$autoRotate'),
                src: src.startsWith('assets/') ? SmartImage.toUrl(src) : src,
                alt: 'Game 3D',
                ar: false,
                autoRotate: autoRotate,
                cameraControls: cameraControls,
                backgroundColor: Colors.transparent,
                disableZoom: false,
              ),
          ],
        ),
      ),
    );
  }
}

/// پوستر ۲بعدی بازی با فالبک رنگی.
class GameArtPoster extends StatelessWidget {
  const GameArtPoster({
    super.key,
    required this.asset,
    this.fit = BoxFit.cover,
    this.height,
    this.width,
    this.borderRadius,
  });

  final String asset;
  final BoxFit fit;
  final double? height;
  final double? width;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(HatefLaw.radiusMd);
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: height,
        width: width ?? double.infinity,
        child: SmartImage.asset(
          asset,
          fit: fit,
          errorBuilder: (context, error, stack) => ColoredBox(
            color: context.gameStageMid,
            child: Icon(
              Icons.sports_esports_rounded,
              color: context.onGameStage.withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }
}
