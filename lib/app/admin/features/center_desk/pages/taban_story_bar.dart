// استوری‌های مرکز روی داشبورد تابان — همان feed واقعی با پوسته‌ی جنگلی تابان.

import 'package:center_desk/center_desk.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/helpers/fuctions/_get_image.dart';
import 'package:smart_admin_app/shared/story/pages/utils/story_cover.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_viewer_mobile_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_entry.dart';
import 'package:smart_admin_app/app/admin/features/center_desk/pages/taban_dashboard_ui.dart';

class TabanStoryBar extends StatefulWidget {
  const TabanStoryBar({super.key, this.height = 220});

  final double height;

  @override
  State<TabanStoryBar> createState() => _TabanStoryBarState();
}

class _TabanStoryBarState extends State<TabanStoryBar> {
  bool _loading = true;
  String? _error;
  List<StoryFeedEntry> _entries = const [];

  static const _tones = [
    TabanDash.forest,
    TabanDash.teal,
    TabanDash.amber,
    TabanDash.indigo,
    TabanDash.coral,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({bool soft = false}) async {
    if (!mounted) return;
    setState(() {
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

  @override
  Widget build(BuildContext context) {
    return TabanPanel(
      accent: TabanDash.teal,
      height: widget.height,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DeskStrings.storiesTitle,
                      style: AdminText.ts(14.5, FontWeight.w800, TabanDash.ink),
                    ),
                    Text(
                      _entries.isEmpty
                          ? 'قاب‌های زنده تیم و مرکز'
                          : '${_entries.length} قاب فعال',
                      style:
                          AdminText.ts(12, FontWeight.w500, TabanDash.muted),
                    ),
                  ],
                ),
              ),
              StoryCreateAction(
                label: 'استوری تازه',
                icon: Icons.add_rounded,
                height: 34,
                onClosed: () => _load(soft: true),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          color: TabanDash.forest,
        ),
      );
    }
    if (_error != null) {
      return Center(
        child: TextButton(
          onPressed: _load,
          child: Text(
            _error!,
            style: AdminText.ts(12.5, FontWeight.w700, TabanDash.coral),
          ),
        ),
      );
    }
    if (_entries.isEmpty) {
      return Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: TabanDash.wash(TabanDash.teal, 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: TabanDash.line),
        ),
        child: Text(
          'هنوز قابی منتشر نشده',
          style: AdminText.ts(13, FontWeight.w600, TabanDash.muted),
        ),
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
          child: _TabanStoryTile(entry: entry, accent: tone),
        );
      },
    );
  }
}

class _TabanStoryTile extends StatelessWidget {
  const _TabanStoryTile({required this.entry, required this.accent});

  final StoryFeedEntry entry;
  final Color accent;

  static const double _w = 100;
  static const double _imgH = 124;

  @override
  Widget build(BuildContext context) {
    final unseen = !entry.isSeen;
    final title = entry.title.trim().isEmpty ? entry.authorName : entry.title;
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
          Container(
            height: _imgH,
            padding: EdgeInsets.all(unseen ? 2.4 : 1.2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: unseen
                  ? LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        accent,
                        accent.withValues(alpha: 0.55),
                        TabanDash.amber,
                      ],
                    )
                  : null,
              border: unseen
                  ? null
                  : Border.all(color: TabanDash.line, width: 1.2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15.5),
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
                        child: Text(
                          'جدید',
                          style: AdminText.ts(9.5, FontWeight.w800, Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AdminText.ts(
              11.5,
              unseen ? FontWeight.w800 : FontWeight.w600,
              unseen ? TabanDash.ink : TabanDash.muted,
            ),
          ),
        ],
      ),
    );
  }
}
