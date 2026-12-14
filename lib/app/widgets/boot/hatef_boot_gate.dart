// lib/app/widgets/boot/hatef_boot_gate.dart
//
// اسپلش ویدیویی فقط برای اپ نصبی. وب همان ویدیو را در index.html نشان می‌دهد.
// ویدیو از سرور استریم می‌شود تا حجم APK بالا نرود.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:video_player/video_player.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';

class HatefBootGate extends StatefulWidget {
  const HatefBootGate({super.key, required this.child});

  final Widget child;

  static String get splashUrl =>
      '${AppConfig.serverAssetBase.replaceAll(RegExp(r'/+$'), '')}/splash.mp4';

  @override
  State<HatefBootGate> createState() => _HatefBootGateState();
}

class _HatefBootGateState extends State<HatefBootGate> {
  VideoPlayerController? _video;
  bool _ready = kIsWeb || !isNativeApp;
  bool _offline = false;
  bool _busy = false;
  String _version = '';
  Timer? _safety;

  @override
  void initState() {
    super.initState();
    if (_ready) return;
    unawaited(_loadVersion());
    unawaited(_start());
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _version = info.version);
    } catch (_) {}
  }

  Future<void> _start() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _offline = false;
    });
    _safety?.cancel();
    await _video?.dispose();
    _video = null;

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(HatefBootGate.splashUrl),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    try {
      await controller.initialize().timeout(const Duration(seconds: 12));
      if (!mounted) {
        await controller.dispose();
        return;
      }
      _video = controller;
      await controller.setLooping(false);
      await controller.setVolume(0);
      await controller.play();
      setState(() => _busy = false);
      _safety = Timer(const Duration(seconds: 12), _finish);
      controller.addListener(_onTick);
    } catch (_) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _offline = true;
      });
    }
  }

  void _onTick() {
    final v = _video;
    if (v == null || !v.value.isInitialized) return;
    final pos = v.value.position;
    final dur = v.value.duration;
    if (dur.inMilliseconds > 0 && pos >= dur - const Duration(milliseconds: 200)) {
      _finish();
    }
  }

  void _finish() {
    if (_ready || !mounted) return;
    _safety?.cancel();
    _video?.removeListener(_onTick);
    unawaited(_video?.pause());
    setState(() => _ready = true);
    // آزادسازی بعد از فریم تا پرش نکند
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_video?.dispose());
      _video = null;
    });
  }

  @override
  void dispose() {
    _safety?.cancel();
    _video?.removeListener(_onTick);
    unawaited(_video?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return widget.child;

    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    final isFa = locale.languageCode.toLowerCase().startsWith('fa');
    final brand = isFa ? 'بهارنکو پلاس' : 'Baharnako Plus';
    final retry = isFa ? 'تلاش مجدد' : 'Retry';
    final offlineMsg = isFa
        ? 'اتصال اینترنت برقرار نیست'
        : 'No internet connection';

    return Directionality(
      textDirection: isFa ? TextDirection.rtl : TextDirection.ltr,
      child: Material(
        color: const Color(0xFF0B1C2C),
        child: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_video != null && _video!.value.isInitialized)
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _video!.value.size.width,
                    height: _video!.value.size.height,
                    child: VideoPlayer(_video!),
                  ),
                )
              else
                const ColoredBox(color: Color(0xFF0B1C2C)),
              if (_busy)
                const Center(
                  child: CircularProgressIndicator(color: Colors.white70),
                ),
              if (_offline)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 72),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          offlineMsg,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Vazirmatn',
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _start,
                          child: Text(retry),
                        ),
                      ],
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Text(
                    _version.isEmpty ? brand : _version,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontFamily: 'Vazirmatn',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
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
}
