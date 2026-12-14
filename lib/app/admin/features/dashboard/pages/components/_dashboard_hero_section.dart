// lib/app/pages/dashboard/ecommerce_admin_dashboard/components/_dashboard_hero_section.dart

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_entry.dart';
import 'package:smart_admin_app/shared/story/widgets/story_bar/story_bar.dart';

export 'package:smart_admin_app/app/admin/features/dashboard/pages/components/hero_banner_carousel.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

class DashboardHeroSection extends StatefulWidget {
  const DashboardHeroSection({super.key});

  @override
  State<DashboardHeroSection> createState() => _DashboardHeroSectionState();
}

class _DashboardHeroSectionState extends State<DashboardHeroSection>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
        alignment: Alignment.topCenter,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            decoration: BoxDecoration(
              color: _isDark
                  ? _theme.colorScheme.surfaceContainerHigh
                  : _theme.colorScheme.surfaceContainerLow,
              boxShadow: [
                BoxShadow(
                  color: _theme.colorScheme.shadow.withValues(alpha: 0.04),
                  blurRadius: 20,
                  offset: const Offset(0, 2),
                  spreadRadius: -2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header with Collapse
                _buildHeader(context),

                // Content
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 400),
                  crossFadeState: _isExpanded
                      ? CrossFadeState.showFirst
                      : CrossFadeState.showSecond,
                  firstChild: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Story Bar - Full Width (از stories/feed/؛ خالی ⇒ هیچ)
                        const StoryBar(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          ringSize: 56,
                          itemWidth: 78,
                          gap: 12,
                        ),
                        const SizedBox(height: 16),
                        // Banner - پوستر داشبورد (جایگزین بنر متنی)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: const _DashboardPoster(),
                        ),
                      ],
                    ),
                  ),
                  secondChild: const SizedBox.shrink(),
                  sizeCurve: Curves.easeInOutCubic,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                Icons.circle_rounded,
                size: 8,
                color: _theme.colorScheme.primary,
              ),
              const SizedBox(width: 10),
              Text(
                'داستان امروز',
                style: _theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: _isDark
                      ? _theme.colorScheme.onSurface
                      : _theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const StoryCreateAction(
            label: 'استوری',
            icon: Icons.add_rounded,
            height: 28,
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: _isDark
                    ? _theme.colorScheme.surfaceContainer
                    : _theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedRotation(
                    turns: _isExpanded ? 0 : 0.5,
                    duration: const Duration(milliseconds: 300),
                    child: Icon(
                      Icons.keyboard_arrow_up_rounded,
                      size: 18,
                      color: _theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _isExpanded ? 'بستن' : 'باز کردن',
                    style: _theme.textTheme.labelSmall?.copyWith(
                      color: _theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// پوستر داشبورد (جایگزین بنر متنی — هم‌سایز HeroBanner اصلی)
// ============================================================

class _DashboardPoster extends StatelessWidget {
  const _DashboardPoster();

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final t = ((w - 360) / (862 - 360)).clamp(0.0, 1.0);
        final _bannerHeight = 180 + 60 * t;
        return ClipRRect(
          borderRadius: BorderRadius.circular(18 + 8 * t),
          child: SizedBox(
            height: _bannerHeight,
            width: double.infinity,
            child: SmartImage.asset(
              'assets/images/poster/main/داشبورد.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: _theme.colorScheme.primary.withValues(alpha: 0.08),
                alignment: Alignment.center,
                child: Icon(
                  Icons.dashboard_outlined,
                  size: 40,
                  color: _theme.colorScheme.primary,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
