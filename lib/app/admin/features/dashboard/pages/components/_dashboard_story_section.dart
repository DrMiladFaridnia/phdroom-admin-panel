// lib/app/pages/dashboard/ecommerce_admin_dashboard/components/_dashboard_story_section.dart

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_entry.dart';
import 'package:smart_admin_app/shared/story/widgets/story_bar/story_bar.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/banner_slider.dart';

class DashboardStorySection extends StatefulWidget {
  const DashboardStorySection({super.key});

  @override
  State<DashboardStorySection> createState() => _DashboardStorySectionState();
}

class _DashboardStorySectionState extends State<DashboardStorySection>
    with SingleTickerProviderStateMixin {
  bool _isCollapsed = false;
  late final AnimationController _animationController;
  late final Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _rotationAnimation = Tween<double>(begin: 0, end: 0.5).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _toggleCollapse() {
    setState(() {
      _isCollapsed = !_isCollapsed;
      if (_isCollapsed) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    return AnimatedSize(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Material(
            color: _isDark
                ? _theme.colorScheme.surfaceContainerHighest
                : _theme.colorScheme.surfaceContainerLow,
            elevation: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header with Collapse Button
                _buildHeader(context),
                // Content
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 350),
                  crossFadeState: _isCollapsed
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: const SizedBox.shrink(),
                  secondChild: const SizedBox(height: 0),
                  sizeCurve: Curves.easeInOut,
                ),
                if (!_isCollapsed)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Story Bar - از stories/feed/ (خالی ⇒ هیچ)
                        const StoryBar(),
                        const SizedBox(height: 20),
                        // Banner Slider
                        const BannerSlider(),
                      ],
                    ),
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
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                Icons.trending_up_rounded,
                size: 20,
                color: _theme.colorScheme.primary,
              ),
              const SizedBox(width: 10),
              Text(
                'Latest Updates',
                style: _theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: _isDark
                      ? _theme.colorScheme.onSurface
                      : _theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'New',
                  style: _theme.textTheme.labelSmall?.copyWith(
                    color: _theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const StoryCreateAction(height: 28),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _toggleCollapse,
            child: AnimatedBuilder(
              animation: _rotationAnimation,
              builder: (context, child) {
                return Transform.rotate(
                  angle: _rotationAnimation.value * 3.1416,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _isDark
                          ? _theme.colorScheme.surfaceContainerHighest
                          : _theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.keyboard_arrow_up_rounded,
                          size: 18,
                          color: _theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _isCollapsed ? 'Expand' : 'Collapse',
                          style: _theme.textTheme.labelMedium?.copyWith(
                            color: _theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
