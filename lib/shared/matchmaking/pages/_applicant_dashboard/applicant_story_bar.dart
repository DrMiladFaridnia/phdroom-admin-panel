// نوار روایت‌ها — خوراک واقعی StoryApiService.
// adminStyle=true: قاب اسنپ‌فودی مثل داشبورد مدیر، داخل باکس همین صفحه.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/helpers/fuctions/_get_image.dart';
import 'package:smart_admin_app/shared/story/pages/utils/story_cover.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/story/pages/story_viewer_mobile_view.dart';

class ApplicantStoryBar extends StatefulWidget {
  const ApplicantStoryBar({
    super.key,
    this.title = 'چند دقیقه برای خودت',
    this.viewAllLabel = 'همه روایت‌ها',
    this.viewAllRoute = '/stories',
    this.adminStyle = false,
    this.showViewAll = true,
  });

  final String title;
  final String viewAllLabel;
  final String viewAllRoute;
  final bool adminStyle;
  final bool showViewAll;

  @override
  State<ApplicantStoryBar> createState() => _ApplicantStoryBarState();
}

class _ApplicantStoryBarState extends State<ApplicantStoryBar> {
  bool _loading = true;
  List<StoryFeedEntry> _entries = const [];

  static const _tones = [
    Color(0xFF2F80ED),
    Color(0xFF14B8A6),
    Color(0xFF8B5CF6),
    Color(0xFFF59E0B),
    Color(0xFF38BDF8),
    Color(0xFF1FBF86),
  ];

  static const _icons = [
    Icons.chat_bubble_rounded,
    Icons.favorite_rounded,
    Icons.auto_awesome_rounded,
    Icons.shield_rounded,
    Icons.lightbulb_rounded,
    Icons.route_rounded,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _loading = true);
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
      setState(() => _loading = false);
    }
  }

  TextStyle _t(double size, FontWeight w, Color c) => TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: size,
        fontWeight: w,
        color: c,
        height: 1.3,
      );

  void _openAll() {
    final route = widget.viewAllRoute.trim().isEmpty
        ? '/stories'
        : widget.viewAllRoute.trim();
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (widget.adminStyle) ...[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF2F80ED).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  size: 18,
                  color: Color(0xFF2F80ED),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: _t(15.5, FontWeight.w800, const Color(0xFF1B2437)),
                  ),
                  if (widget.adminStyle)
                    Text(
                      _entries.isEmpty
                          ? 'قاب‌های کوتاه برای مسیرت'
                          : '${_entries.length.toString().toPersianDigit()} قاب فعال',
                      style: _t(12, FontWeight.w500, const Color(0xFF667085)),
                    ),
                ],
              ),
            ),
            if (widget.showViewAll)
              InkWell(
                onTap: _openAll,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.viewAllLabel,
                        style: _t(
                          12.5,
                          FontWeight.w700,
                          const Color(0xFF099CA6),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_back_rounded,
                        size: 16,
                        color: Color(0xFF099CA6),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: widget.adminStyle ? 200 : 102,
          child: _body(),
        ),
      ],
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.2),
        ),
      );
    }
    if (_entries.isEmpty) {
      if (widget.adminStyle) {
        return Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFEEF5FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE8EDF4)),
          ),
          child: Text(
            'هنوز قابی منتشر نشده',
            style: _t(13, FontWeight.w600, const Color(0xFF667085)),
          ),
        );
      }
      return ListView.separated(
        primary: false,
        scrollDirection: Axis.horizontal,
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          return _LegacyStoryCard(
            title: const [
              'گفت‌وگوی مؤثر',
              'انتخاب آگاهانه',
              'شناخت خود',
              'مرزهای سالم',
            ][i],
            minutes: 3 + i,
            tone: _tones[i],
            icon: _icons[i],
            onTap: _openAll,
          );
        },
      );
    }
    if (widget.adminStyle) {
      return ListView.separated(
        primary: false,
        scrollDirection: Axis.horizontal,
        itemCount: _entries.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final entry = _entries[i];
          final tone = _tones[i % _tones.length];
          return GestureDetector(
            onTap: () => openStoryViewer(
              context,
              storyId: entry.storyId,
              entries: _entries,
              entryIndex: i,
            ),
            child: _AdminStoryTile(entry: entry, accent: tone),
          );
        },
      );
    }
    return ListView.separated(
      primary: false,
      scrollDirection: Axis.horizontal,
      itemCount: _entries.length,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (context, i) {
        final entry = _entries[i];
        final tone = _tones[i % _tones.length];
        final icon = _icons[i % _icons.length];
        final minutes = entry.itemCount <= 0 ? 1 : entry.itemCount.clamp(1, 30);
        final title =
            entry.title.trim().isEmpty ? entry.authorName : entry.title;
        return _LegacyStoryCard(
          title: title.isEmpty ? 'روایت' : title,
          minutes: minutes,
          tone: tone,
          icon: icon,
          seen: entry.isSeen,
          onTap: () => openStoryViewer(
            context,
            storyId: entry.storyId,
            entries: _entries,
            entryIndex: i,
          ),
        );
      },
    );
  }
}

/// قاب اسنپ‌فودی مثل داشبورد مدیر: کاور مستطیل + آواتار روی لبهٔ پایین.
class _AdminStoryTile extends StatelessWidget {
  const _AdminStoryTile({required this.entry, required this.accent});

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
    final initial =
        (entry.authorName.isNotEmpty ? entry.authorName : entry.title).trim();
    final letter =
        initial.isEmpty ? 'س' : String.fromCharCode(initial.runes.first);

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
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: unseen ? accent : Colors.transparent,
                        width: unseen ? 2.4 : 0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              accent.withValues(alpha: unseen ? 0.16 : 0.06),
                          blurRadius: unseen ? 8 : 4,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AnimageWidget(
                          imagePath: StoryCover.resolve(entry.coverUrl),
                          fit: BoxFit.cover,
                          width: _w,
                          height: _imgH,
                        ),
                        if (unseen)
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              height: 3,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    accent.withValues(alpha: 0.0),
                                    accent,
                                    accent.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  child: Container(
                    width: _logo,
                    height: _logo,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                        color: unseen ? accent : Colors.transparent,
                        width: 2.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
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
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F1B2D),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegacyStoryCard extends StatelessWidget {
  const _LegacyStoryCard({
    required this.title,
    required this.minutes,
    required this.tone,
    required this.icon,
    required this.onTap,
    this.seen = false,
  });

  final String title;
  final int minutes;
  final Color tone;
  final IconData icon;
  final VoidCallback onTap;
  final bool seen;

  @override
  Widget build(BuildContext context) {
    // دیده‌شده: فقط حلقه/تاکید رنگی برداشته می‌شود — خاکستری نمی‌شود.
    final play = tone;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 176,
        height: 102,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D102033),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: tone.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, size: 18, color: tone),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1B2437),
                              height: 1.3,
                            ),
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              const Spacer(),
                              Icon(Icons.play_arrow_rounded,
                                  size: 16, color: play),
                              const SizedBox(width: 2),
                              Text(
                                '${minutes.toString().toPersianDigit()} دقیقه',
                                style: const TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF8A94A6),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(height: 5, color: tone),
          ],
        ),
      ),
    );
  }
}
