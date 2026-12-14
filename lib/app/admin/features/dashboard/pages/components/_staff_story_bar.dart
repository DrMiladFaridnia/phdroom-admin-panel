// استوری‌ها به سبک اسنپ‌فود: قاب مستطیل گرد + لوگوی دایره‌ای هم‌پوشان پایین.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/story/pages/utils/story_cover.dart';
import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/story/pages/story_viewer_mobile_view.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_entry.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_atmosphere.dart';

class StaffStoryBar extends StatefulWidget {
  const StaffStoryBar({super.key});

  @override
  State<StaffStoryBar> createState() => _StaffStoryBarState();
}

class _StaffStoryBarState extends State<StaffStoryBar> {
  bool _isCollapsed = false;
  bool _isLoading = true;
  String? _error;
  List<StoryFeedEntry> _entries = const [];
  /// بعد از ورود، کلیک باقیماندهٔ OTP نباید استوری را باز کند (باگ ۲۹).
  DateTime _ignoreTapUntil = DateTime.fromMillisecondsSinceEpoch(0);

  static const double _laneHeight = 196;

  @override
  void initState() {
    super.initState();
    _ignoreTapUntil = DateTime.now().add(const Duration(milliseconds: 1200));
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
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
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final persona = DashPersona.resolve(
      context,
      context.watch<DashboardProvider>().context,
    );
    return DashPanel(
      accent: persona.secondary,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(persona),
          if (!_isCollapsed) ...[
            const SizedBox(height: 14),
            _body(persona),
          ],
        ],
      ),
    );
  }

  Widget _header(DashPersona persona) {
    final pal = DashPalette.of(context);
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [persona.accent, persona.secondary],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: persona.accent.withValues(alpha: 0.32),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: const Icon(
            Icons.auto_stories_rounded,
            size: 19,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'بریده‌های امروز',
                style: AdminText.ts(15.5, FontWeight.w900, pal.ink),
              ),
              const SizedBox(height: 2),
              Text(
                _entries.isEmpty
                    ? 'قاب‌های زنده مرکز'
                    : '${_entries.length} قاب فعال',
                style: AdminText.ts(11.5, FontWeight.w500, pal.muted),
              ),
            ],
          ),
        ),
        const StoryCreateAction(
          label: 'استوری تازه',
          icon: Icons.add_rounded,
          height: 36,
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () => setState(() => _isCollapsed = !_isCollapsed),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 13,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: persona.accentSoft,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: persona.accent.withValues(alpha: 0.22),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isCollapsed
                      ? Icons.expand_more_rounded
                      : Icons.expand_less_rounded,
                  size: 16,
                  color: persona.accent,
                ),
                const SizedBox(width: 4),
                Text(
                  _isCollapsed ? 'باز کردن' : 'جمع کردن',
                  style: AdminText.ts(11.5, FontWeight.w800, persona.accent),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _body(DashPersona persona) {
    final pal = DashPalette.of(context);
    if (_isLoading) {
      return const SizedBox(
        height: _laneHeight,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
      );
    }
    if (_error != null) {
      return SizedBox(
        height: _laneHeight,
        child: Center(
          child: TextButton(
            onPressed: _load,
            child: const Text('تلاش دوباره'),
          ),
        ),
      );
    }
    if (_entries.isEmpty) {
      return Container(
        height: _laneHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: persona.accentSoft,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          'هنوز قابی منتشر نشده',
          style: AdminText.ts(12, FontWeight.w600, pal.muted),
        ),
      );
    }

    return SizedBox(
      height: _laneHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _entries.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final entry = _entries[i];
          return GestureDetector(
            onTap: () {
              if (DateTime.now().isBefore(_ignoreTapUntil)) return;
              openStoryViewer(
                context,
                storyId: entry.storyId,
                entries: _entries,
                entryIndex: i,
              );
            },
            child: _SnappStoryCard(
              entry: entry,
              accent: DashPalette.of(context).tone(i),
            ),
          );
        },
      ),
    );
  }
}

/// قاب اسنپ‌فودی: تصویر مستطیل + دایره لوگو روی لبه پایین + عنوان زیر کارت.
class _SnappStoryCard extends StatelessWidget {
  const _SnappStoryCard({required this.entry, required this.accent});

  final StoryFeedEntry entry;
  final Color accent;

  static const double _w = 108;
  static const double _imgH = 132;
  static const double _logo = 50;

  @override
  Widget build(BuildContext context) {
    final pal = DashPalette.of(context);
    final unseen = !entry.isSeen;
    final logo = (entry.authorAvatar ?? '').trim();
    final initial = (entry.authorName.isNotEmpty
            ? entry.authorName
            : entry.title)
        .trim();
    final letter = initial.isEmpty
        ? 'س'
        : String.fromCharCode(initial.runes.first);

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
                          color: accent.withValues(alpha: unseen ? 0.28 : 0.08),
                          blurRadius: unseen ? 18 : 12,
                          offset: const Offset(0, 7),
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
                      color: pal.card,
                      border: Border.all(
                        color: unseen ? accent : Colors.transparent,
                        width: unseen ? 2.2 : 0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.14),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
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
                              style: AdminText.ts(
                                18,
                                FontWeight.w800,
                                accent,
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
            entry.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AdminText.ts(
              11.5,
              FontWeight.w800,
              pal.ink,
            ),
          ),
        ],
      ),
    );
  }
}
