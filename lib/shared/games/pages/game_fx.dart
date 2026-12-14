// جلوه‌های مشترک بازی: لرزش، جشن، صدا/هپتیک، قاب صفحه.
// صدا اختیاری است؛ اگر افزونه در دسترس نباشد فقط لرزش می‌ماند.

import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_page_scaffold/mobile_page_scaffold.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_states/mobile_states.dart';
import 'package:smart_admin_app/shared/law/hatef_app_law.dart';
import 'package:smart_admin_app/shared/games/pages/game_result_overlay.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_audio.dart';

class GameFx {
  GameFx._();
  static final GameFx instance = GameFx._();

  static const _prefKey = 'hatef_game_sound';

  bool soundOn = true;
  bool ready = false;
  AudioPlayer? _player;

  Future<void> ensure() async {
    if (ready) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      soundOn = prefs.getBool(_prefKey) ?? true;
    } catch (_) {}
    ready = true;
  }

  Future<void> setSound(bool value) async {
    soundOn = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, value);
    } catch (_) {}
  }

  Future<void> tick() async {
    HapticFeedback.selectionClick();
    if (!soundOn) return;
    try {
      _player ??= AudioPlayer();
      await _player!.stop();
      await _player!.play(await SmartAudio.source('sounds/message_sent.wav'));
    } catch (_) {}
  }

  Future<void> win() async {
    HapticFeedback.heavyImpact();
    await tick();
  }
}

IconData gameTypeIcon(String type) => switch (type) {
      GameTypes.slot => Icons.view_week_rounded,
      GameTypes.mystery => Icons.inventory_2_rounded,
      GameTypes.nine => Icons.grid_view_rounded,
      GameTypes.dice => Icons.casino_rounded,
      GameTypes.wheel => Icons.album_rounded,
      _ => Icons.sports_esports_rounded,
    };

Color gameTypeColor(BuildContext context, String type) => switch (type) {
      GameTypes.slot => context.warning,
      GameTypes.mystery => context.pink,
      GameTypes.nine => context.info,
      GameTypes.dice => context.success,
      GameTypes.wheel => context.primary,
      _ => context.brandSecondary,
    };

String gameTypeFa(String type, String serverLabel) {
  if (serverLabel.isNotEmpty) return serverLabel;
  return switch (type) {
    GameTypes.slot => 'ماشین شانس',
    GameTypes.mystery => 'صندوق شانسی',
    GameTypes.nine => 'نه کارت',
    GameTypes.dice => 'مسیر و تاس',
    GameTypes.wheel => 'گردونه شانس',
    _ => type,
  };
}

String? customerGameRoute(String type, int id) => switch (type) {
      GameTypes.slot => '/customer-dashboard/slot-mobile?gid=$id',
      GameTypes.mystery => '/customer-dashboard/mystery-box-mobile?gid=$id',
      GameTypes.nine => '/customer-dashboard/nine-cards-mobile?gid=$id',
      GameTypes.dice => '/customer-dashboard/dice-board-mobile?gid=$id',
      GameTypes.wheel => '/customer-dashboard/lucky-wheel-today-mobile',
      _ => null,
    };

int? ruleInt(Map<String, dynamic> rules, String key) {
  final v = rules[key];
  if (v is num) return v.toInt();
  if (v == null) return null;
  return int.tryParse(v.toString());
}

String cellTypeFa(String type) => switch (type) {
      'PRIZE' => 'جایزه',
      'PRIZE_SPECIAL' => 'ویژه',
      'EXTRA_CHANCE' => 'شانس اضافه',
      'EXTRA_MOVE' => 'حرکت اضافه',
      'RANDOM_PRIZE' => 'تصادفی',
      'INSTANT' => 'فوری',
      'MULTIPLIER' => 'ضریب',
      'START' => 'شروع',
      _ => '',
    };

String remainingFa(GameRemainingModel r) {
  final parts = <String>[];
  if (r.remainingToday != null) {
    parts.add('امروز ${NumberHelper.toPersian(r.remainingToday)}');
  }
  if (r.remainingTotal != null) {
    parts.add('کل ${NumberHelper.toPersian(r.remainingTotal)}');
  }
  if (parts.isEmpty) {
    if (r.chancesAvailable > 0) {
      return 'شانس ${NumberHelper.toPersian(r.chancesAvailable)}';
    }
    return 'بدون سقف سهمیه';
  }
  return parts.join(' · ');
}

class GameGlyph extends StatelessWidget {
  const GameGlyph({
    super.key,
    required this.icon,
    required this.title,
    required this.color,
    this.box = 56,
  });

  final String icon;
  final String title;
  final Color color;
  final double box;

  @override
  Widget build(BuildContext context) {
    final mark = icon.trim();
    final showMark = mark.isNotEmpty && mark.runes.length <= 3;
    return Container(
      width: box,
      height: box,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(HatefLaw.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: showMark
          ? Text(mark, style: HatefTy.titleMedium(context))
          : Icon(Icons.stars_rounded, color: color, size: box * 0.46),
    );
  }
}

class GamePlayButton extends StatelessWidget {
  const GamePlayButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: context.primary,
          foregroundColor: context.onPrimary,
          disabledBackgroundColor: context.surfaceContainerHigh,
          disabledForegroundColor: context.onSurfaceVariant,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HatefLaw.radiusMd),
          ),
        ),
        child: busy
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.onPrimary,
                ),
              )
            : Text(
                label,
                style: HatefTy.labelLarge(context).copyWith(
                  color: onPressed == null ? context.onSurfaceVariant : context.onPrimary,
                ),
              ),
      ),
    );
  }
}

class GameResultLine extends StatelessWidget {
  const GameResultLine({super.key, required this.result});

  final GamePlayResultModel? result;

  @override
  Widget build(BuildContext context) {
    final r = result;
    if (r == null) return const SizedBox.shrink();
    final win = r.isWin;
    final text = win
        ? (r.rewardDisplay.isEmpty ? 'این دور برنده شد' : r.rewardDisplay)
        : 'این دور بدون جایزه بود';
    final color = win ? context.success : context.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(text, textAlign: TextAlign.center, style: HatefTy.titleSmall(context).copyWith(color: color)),
    );
  }
}

class GameShake extends StatefulWidget {
  const GameShake({super.key, required this.token, required this.child});

  final int token;
  final Widget child;

  @override
  State<GameShake> createState() => _GameShakeState();
}

class _GameShakeState extends State<GameShake> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
  );

  @override
  void didUpdateWidget(covariant GameShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.token != oldWidget.token && widget.token > 0) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value;
        final dx = math.sin(t * math.pi * 8) * 8 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}

class GameCelebration extends StatefulWidget {
  const GameCelebration({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  final String title;
  final String subtitle;
  final VoidCallback onClose;

  @override
  State<GameCelebration> createState() => _GameCelebrationState();
}

class _GameCelebrationState extends State<GameCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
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
    final colors = [
      context.primary,
      context.warning,
      context.success,
      context.info,
      context.brandSecondary,
      context.pink,
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(HatefLaw.radiusLg),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: context.primary900.withValues(alpha: 0.72)),
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              painter: _ConfettiPainter(_c.value, colors, widget.title.hashCode),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.auto_awesome_rounded, color: context.onPrimary, size: 36),
                const SizedBox(height: 8),
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: HatefTy.titleMedium(context).copyWith(color: context.onPrimary),
                ),
                if (widget.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    widget.subtitle,
                    textAlign: TextAlign.center,
                    style: HatefTy.bodySmall(context).copyWith(color: context.onPrimary),
                  ),
                ],
                const SizedBox(height: 12),
                TextButton(
                  onPressed: widget.onClose,
                  child: Text('باشه', style: HatefTy.labelLarge(context).copyWith(color: context.onPrimary)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.colors, this.seed);

  final double t;
  final List<Color> colors;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    for (var i = 0; i < 26; i++) {
      final x = rnd.nextDouble() * size.width;
      final drift = rnd.nextDouble() * 16 - 8;
      final delay = rnd.nextDouble() * 0.2;
      final local = ((t - delay) / 0.8).clamp(0.0, 1.0);
      final y = -8 + local * (size.height + 16);
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: 0.35 + (1 - local) * 0.65);
      canvas.drawCircle(Offset(x + math.sin(local * 8 + i) * drift, y), 2.5 + (i % 3), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => oldDelegate.t != t;
}

class GameScreenFrame extends StatefulWidget {
  const GameScreenFrame({
    super.key,
    required this.title,
    required this.child,
    this.remaining = const GameRemainingModel(),
    this.celebrate = false,
    this.celebrateTitle = '',
    this.celebrateSubtitle = '',
    this.onDismissCelebrate,
  });

  final String title;
  final Widget child;
  final GameRemainingModel remaining;
  final bool celebrate;
  final String celebrateTitle;
  final String celebrateSubtitle;
  final VoidCallback? onDismissCelebrate;

  @override
  State<GameScreenFrame> createState() => _GameScreenFrameState();
}

class _GameScreenFrameState extends State<GameScreenFrame> {
  @override
  void initState() {
    super.initState();
    GameFx.instance.ensure().then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _toggle() async {
    await GameFx.instance.setSound(!GameFx.instance.soundOn);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final on = GameFx.instance.soundOn;
    final desktop = !appChromeModeOf(context);
    return MobilePageScaffold(
      title: widget.title,
      backgroundColor: context.scaffoldBackground,
      maxBodyWidth: desktop ? double.infinity : HatefLaw.readingMaxWidth,
      fullBleedHorizontal: true,
      topGap: 0,
      bodyPadding: EdgeInsets.fromLTRB(
        desktop ? 24 : 16,
        8,
        desktop ? 24 : 16,
        28,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  remainingFa(widget.remaining),
                  style: HatefTy.labelMedium(context).copyWith(
                    color: context.onSurfaceVariant,
                  ),
                ),
              ),
              IconButton(
                tooltip: on ? 'قطع صدا' : 'وصل صدا',
                onPressed: _toggle,
                icon: Icon(
                  on ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                  color: context.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Stack(
            children: [
              widget.child,
              if (widget.celebrate)
                Positioned.fill(
                  child: GameResultOverlay(
                    isWin: true,
                    title: widget.celebrateTitle.isEmpty
                        ? 'بردی'
                        : widget.celebrateTitle,
                    subtitle: widget.celebrateSubtitle,
                    onClose: widget.onDismissCelebrate ?? () {},
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class GameStageGate extends StatelessWidget {
  const GameStageGate({
    super.key,
    required this.gameId,
    required this.loading,
    required this.error,
    required this.game,
    required this.expectType,
    required this.onRetry,
    required this.child,
  });

  final int? gameId;
  final bool loading;
  final String error;
  final GameModel? game;
  final String expectType;
  final VoidCallback onRetry;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // gid اختیاری است؛ اگر بازی هم‌نوع لود شده باشد همان کافی است (منوی سایدبار).
    final ready = game != null &&
        game!.gameType == expectType &&
        (gameId == null || game!.id == gameId);
    if (!ready && loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: MobileLoadingState(message: 'در حال دریافت بازی…'),
      );
    }
    if (!ready && error.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: MobileErrorState(message: error, onRetry: onRetry),
      );
    }
    if (!ready) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: MobileLoadingState(message: 'در حال دریافت بازی…'),
      );
    }
    if (gameId != null && game!.id == gameId && game!.gameType != expectType) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: MobileEmptyState(
          icon: Icons.warning_amber_rounded,
          title: 'نوع این بازی با صفحه یکی نیست',
          subtitle: gameTypeFa(game!.gameType, game!.gameTypeLabel),
        ),
      );
    }
    return child;
  }
}
