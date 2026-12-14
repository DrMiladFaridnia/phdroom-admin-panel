// استوری داشبورد مدیر — همان feed واقعی، استایل کارت‌های Hatef.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/helpers/fuctions/_get_image.dart';
import 'package:smart_admin_app/shared/story/pages/utils/story_cover.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/story/pages/story_viewer_mobile_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_entry.dart';

class ManagerStoryBar extends StatefulWidget {
  const ManagerStoryBar({super.key});

  @override
  State<ManagerStoryBar> createState() => _ManagerStoryBarState();
}

class _ManagerStoryBarState extends State<ManagerStoryBar> {
  bool _loading = true;
  String? _error;
  List<StoryFeedEntry> _entries = const [];

  static const _ink = Color(0xFF0F1B2D);
  static const _muted = Color(0xFF667085);
  static const _line = Color(0xFFE8EDF4);
  static const _blue = Color(0xFF2F80ED);
  static const _card = Color(0xFFFFFFFF);

  static const _tones = [
    Color(0xFF2F80ED),
    Color(0xFF14B8A6),
    Color(0xFF8B5CF6),
    Color(0xFFF59E0B),
    Color(0xFF38BDF8),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({bool soft = false}) async {
    if (!mounted) return;
    setState(() {
      // رفرش بعد از ساخت/دیدن: لیست قبلی را نگه می‌داریم تا چشمک نزند
      if (!soft || _entries.isEmpty) _loading = true;
      _error = null;
    });
    try {
      final center = context.read<CenterProvider>();
      final page = await StoryApiService().feed(
        StoryScope(centerId: center.centerId, regionId: center.regionId),
      );
      if (!mounted) return;
      setState(() {
        _entries = page.entries;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری استوری ناموفق بود';
        _loading = false;
      });
    }
  }

  TextStyle _t(double size, FontWeight w, Color c) => TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: size,
        fontWeight: w,
        color: c,
        height: 1.35,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F1B2D).withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _blue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.auto_stories_rounded,
                    size: 18, color: _blue),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('استوری‌های مرکز',
                        style: _t(15.5, FontWeight.w800, _ink)),
                    Text(
                      _entries.isEmpty
                          ? 'قاب‌های زنده تیم و مرکز'
                          : '${_entries.length} قاب فعال',
                      style: _t(12, FontWeight.w500, _muted),
                    ),
                  ],
                ),
              ),
              StoryCreateAction(
                label: 'استوری تازه',
                icon: Icons.add_rounded,
                height: 36,
                onClosed: () => _load(soft: true),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(height: 200, child: _body()),
        ],
      ),
    );
  }

  Future<void> _open(int index) async {
    if (index < 0 || index >= _entries.length) return;
    await openStoryViewer(
      context,
      storyId: _entries[index].storyId,
      entries: _entries,
      entryIndex: index,
    );
    if (mounted) await _load(soft: true);
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2.2));
    }
    if (_error != null) {
      return Center(
        child: TextButton(onPressed: _load, child: Text(_error!)),
      );
    }
    if (_entries.isEmpty) {
      return Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFEEF5FF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _line),
        ),
        child: Text('هنوز قابی منتشر نشده',
            style: _t(13, FontWeight.w600, _muted)),
      );
    }

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: _entries.length,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (context, i) {
        final entry = _entries[i];
        final tone = _tones[i % _tones.length];
        return GestureDetector(
          onTap: () => _open(i),
          child: _StoryTile(entry: entry, accent: tone),
        );
      },
    );
  }
}

/// قاب اسنپ‌فودی: کاور مستطیل + آواتار دایره‌ای روی لبهٔ پایین کاور.
class _StoryTile extends StatelessWidget {
  const _StoryTile({required this.entry, required this.accent});

  final StoryFeedEntry entry;
  final Color accent;

  static const double _w = 108;
  static const double _imgH = 132;
  static const double _logo = 50;

  @override
  Widget build(BuildContext context) {
    final unseen = !entry.isSeen;
    final title = entry.title.trim().isEmpty ? entry.authorName : entry.title;
    final logo = (entry.authorAvatar ?? '').trim();
    final initial = (entry.authorName.isNotEmpty ? entry.authorName : entry.title)
        .trim();
    final letter = initial.isEmpty
        ? 'س'
        : String.fromCharCode(initial.runes.first);

    final cover = AnimageWidget(
      imagePath: StoryCover.resolve(entry.coverUrl),
      fit: BoxFit.cover,
      width: _w,
      height: _imgH,
    );

    return SizedBox(
      width: _w,
      child: Column(
        children: [
          SizedBox(
            height: _imgH + _logo / 2,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: _imgH,
                    padding: EdgeInsets.all(unseen ? 2.5 : 1.5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      // ندیده: حلقهٔ رنگی گرادیانی؛ دیده: حلقهٔ خاکستری کم‌رمق
                      gradient: unseen
                          ? LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [
                                accent,
                                accent.withValues(alpha: 0.55),
                                const Color(0xFFF59E0B),
                              ],
                            )
                          : null,
                      color: unseen ? null : Colors.transparent,
                      boxShadow: [
                        if (unseen)
                          BoxShadow(
                            color: accent.withValues(alpha: 0.16),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(17.5),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          cover,
                          if (unseen)
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'جدید',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  child: Container(
                    width: _logo,
                    height: _logo,
                    padding: EdgeInsets.all(unseen ? 2.2 : 0),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      // دیده‌شده: فقط حلقهٔ رنگی برداشته می‌شود — خاکستری نه.
                      gradient: unseen
                          ? LinearGradient(
                              colors: [accent, accent.withValues(alpha: 0.7)],
                            )
                          : null,
                      color: unseen ? null : Colors.transparent,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: logo.isNotEmpty
                          ? AnimageWidget(
                              imagePath: logo,
                              fit: BoxFit.cover,
                              width: _logo,
                              height: _logo,
                            )
                          : Container(
                              color: accent.withValues(alpha: 0.15),
                              alignment: Alignment.center,
                              child: Text(
                                letter,
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: accent,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11.5,
              fontWeight: unseen ? FontWeight.w800 : FontWeight.w600,
              color: unseen
                  ? const Color(0xFF0F1B2D)
                  : const Color(0xFF98A2B3),
            ),
          ),
        ],
      ),
    );
  }
}
