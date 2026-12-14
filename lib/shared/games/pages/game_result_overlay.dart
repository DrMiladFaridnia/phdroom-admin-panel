// اورلی نتیجه برد/باخت با آرت اختصاصی.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/law/hatef_app_law.dart';
import 'package:smart_admin_app/shared/games/pages/game_model_viewer.dart';
import 'package:smart_admin_app/shared/games/pages/games_art.dart';

class GameResultOverlay extends StatefulWidget {
  const GameResultOverlay({
    super.key,
    required this.isWin,
    required this.title,
    required this.subtitle,
    required this.onClose,
    this.backgroundAsset,
    this.rewardAsset,
  });

  final bool isWin;
  final String title;
  final String subtitle;
  final VoidCallback onClose;
  final String? backgroundAsset;
  final String? rewardAsset;

  @override
  State<GameResultOverlay> createState() => _GameResultOverlayState();
}

class _GameResultOverlayState extends State<GameResultOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final art = widget.backgroundAsset ??
        (widget.isWin ? GamesArt.winBurst : GamesArt.loseSoft);
    final reward = widget.rewardAsset ??
        (widget.isWin ? GamesArt.reward : null);
    return ClipRRect(
      borderRadius: BorderRadius.circular(HatefLaw.radiusLg),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: context.gameStageDeep.withValues(alpha: 0.82)),
          Opacity(
            opacity: 0.55,
            child: GameArtPoster(asset: art, fit: BoxFit.cover),
          ),
          if (widget.isWin)
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) => CustomPaint(
                painter: _SparkPainter(
                  _c.value,
                  [
                    context.gameGold,
                    context.gameNeon,
                    context.warning,
                    context.brandSecondary,
                  ],
                  widget.title.hashCode,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (reward != null)
                  ScaleTransition(
                    scale: CurvedAnimation(
                      parent: _c,
                      curve: Curves.elasticOut,
                    ),
                    child: GameArtPoster(
                      asset: reward,
                      height: 96,
                      width: 96,
                      borderRadius: BorderRadius.circular(48),
                    ),
                  ),
                const SizedBox(height: 12),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: HatefTy.titleMedium(context).copyWith(
                    color: context.onGameStage,
                  ),
                ),
                if (widget.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    widget.subtitle,
                    textAlign: TextAlign.center,
                    style: HatefTy.bodySmall(context).copyWith(
                      color: context.onGameStage.withValues(alpha: 0.9),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: widget.onClose,
                  style: FilledButton.styleFrom(
                    backgroundColor: context.gameGold,
                    foregroundColor: context.gameStageDeep,
                  ),
                  child: Text(
                    'باشه',
                    style: HatefTy.labelLarge(context).copyWith(
                      color: context.gameStageDeep,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.t, this.colors, this.seed);

  final double t;
  final List<Color> colors;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    final cx = size.width / 2;
    final cy = size.height / 2;
    for (var i = 0; i < 36; i++) {
      final ang = rnd.nextDouble() * math.pi * 2;
      final dist = (40 + rnd.nextDouble() * 120) * Curves.easeOut.transform(t);
      final r = 2.0 + (i % 4);
      final paint = Paint()
        ..color = colors[i % colors.length]
            .withValues(alpha: (1 - t) * 0.85);
      canvas.drawCircle(
        Offset(cx + math.cos(ang) * dist, cy + math.sin(ang) * dist),
        r,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparkPainter oldDelegate) => oldDelegate.t != t;
}
