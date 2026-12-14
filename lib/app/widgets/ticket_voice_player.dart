// پخش صوت تیکت — موج نوسانی با flutter_audio_waveforms (نه نوار صاف).
import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_audio_waveforms/flutter_audio_waveforms.dart';

class TicketVoicePlayer extends StatefulWidget {
  const TicketVoicePlayer({
    super.key,
    required this.url,
    this.maxDuration,
    required this.activeColor,
    required this.idleColor,
    required this.buttonBg,
    required this.buttonFg,
    required this.metaColor,
    this.speedBg,
    this.speedFg,
  });

  final String url;
  final Duration? maxDuration;
  final Color activeColor;
  final Color idleColor;
  final Color buttonBg;
  final Color buttonFg;
  final Color metaColor;
  final Color? speedBg;
  final Color? speedFg;

  @override
  State<TicketVoicePlayer> createState() => _TicketVoicePlayerState();
}

class _TicketVoicePlayerState extends State<TicketVoicePlayer> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<PlayerState>? _stateSub;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  PlayerState _state = PlayerState.stopped;
  double _speed = 1.0;
  bool _ready = false;
  bool _failed = false;
  late final List<double> _samples;

  static const _speeds = [1.0, 1.5, 2.0];

  @override
  void initState() {
    super.initState();
    _samples = _buildSamples(widget.url);
    _duration = widget.maxDuration ?? Duration.zero;
    _posSub = _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _durSub = _player.onDurationChanged.listen((d) {
      if (mounted && d > Duration.zero) setState(() => _duration = d);
    });
    _stateSub = _player.onPlayerStateChanged.listen((s) {
      if (mounted) setState(() => _state = s);
    });
    _prepare();
  }

  /// نمونه‌های موجی از روی URL — شکل نوسانی پایدار برای هر پیام.
  static List<double> _buildSamples(String url) {
    final rnd = math.Random(url.hashCode);
    return List<double>.generate(56, (i) {
      final a = math.sin(i / 2.8) * 0.42;
      final b = math.sin(i / 6.4 + 0.7) * 0.28;
      final c = math.cos(i / 11.0) * 0.18;
      final noise = (rnd.nextDouble() - 0.5) * 0.22;
      return (a + b + c + noise).abs().clamp(0.12, 1.0);
    });
  }

  Future<void> _prepare() async {
    try {
      await _player.setSourceUrl(widget.url);
      await _player.setReleaseMode(ReleaseMode.stop);
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _durSub?.cancel();
    _stateSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_failed) {
      setState(() {
        _failed = false;
        _ready = false;
      });
      await _prepare();
      return;
    }
    if (_state == PlayerState.playing) {
      await _player.pause();
      return;
    }
    if (!_ready) await _prepare();
    if (_position >= _duration && _duration > Duration.zero) {
      await _player.seek(Duration.zero);
    }
    await _player.resume();
  }

  Future<void> _cycleSpeed() async {
    final i = _speeds.indexOf(_speed);
    _speed = _speeds[(i + 1) % _speeds.length];
    await _player.setPlaybackRate(_speed);
    if (mounted) setState(() {});
  }

  String _fmt(Duration d) {
    final s = d.inSeconds.clamp(0, 99999);
    final m = s ~/ 60;
    final r = (s % 60).toString().padLeft(2, '0');
    return _fa('$m:$r');
  }

  String _fa(String s) {
    const en = '0123456789';
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    return s.replaceAllMapped(
      RegExp('[$en]'),
      (m) => fa[en.indexOf(m.group(0)!)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _duration > Duration.zero
        ? _duration
        : (widget.maxDuration ?? const Duration(seconds: 1));
    final playing = _state == PlayerState.playing;
    final icon = _failed
        ? Icons.refresh_rounded
        : (playing ? Icons.pause_rounded : Icons.play_arrow_rounded);

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Row(
        children: [
          Material(
            color: widget.buttonBg,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _toggle,
              child: SizedBox(
                width: 36,
                height: 36,
                child: Icon(icon, size: 22, color: widget.buttonFg),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    return SquigglyWaveform(
                      samples: _samples,
                      height: 28,
                      width: w,
                      maxDuration: total,
                      elapsedDuration: _position,
                      activeColor: widget.activeColor,
                      inactiveColor: widget.idleColor,
                      strokeWidth: 2.2,
                      showActiveWaveform: true,
                    );
                  },
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      _fmt(
                        playing || _position > Duration.zero
                            ? _position
                            : total,
                      ),
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        color: widget.metaColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        height: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Material(
                      color: widget.speedBg ??
                          widget.buttonBg.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: _cycleSpeed,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          child: Text(
                            _fa('${_speed}x'.replaceAll('.0', '')),
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: widget.speedFg ?? widget.buttonBg,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
