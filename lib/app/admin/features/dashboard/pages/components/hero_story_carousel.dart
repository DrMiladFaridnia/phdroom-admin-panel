// lib/app/pages/dashboard/ecommerce_admin_dashboard/components/hero_story_bar.dart

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

class HeroStoryBar extends StatefulWidget {
  const HeroStoryBar({super.key, required this.onStorySelected});

  final Function(String) onStorySelected;

  @override
  State<HeroStoryBar> createState() => _HeroStoryBarState();
}

class _HeroStoryBarState extends State<HeroStoryBar> {
  String _selectedId = '1';
  final ScrollController _scrollController = ScrollController();

  final List<StoryItemModel> _stories = [
    StoryItemModel(
      id: '1',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_09.jpeg',
      name: 'جنی ویلسون',
      isViewed: false,
      hasLive: true,
    ),
    StoryItemModel(
      id: '2',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_10.jpeg',
      name: 'دیان راسل',
      isViewed: false,
      hasLive: false,
    ),
    StoryItemModel(
      id: '3',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_11.jpeg',
      name: 'وید وارن',
      isViewed: true,
      hasLive: false,
    ),
    StoryItemModel(
      id: '4',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_12.jpeg',
      name: 'دارل استوارد',
      isViewed: false,
      hasLive: false,
    ),
    StoryItemModel(
      id: '5',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_13.jpeg',
      name: 'بسی کوپر',
      isViewed: true,
      hasLive: true,
    ),
    StoryItemModel(
      id: '6',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_09.jpeg',
      name: 'لسلی الکساندر',
      isViewed: false,
      hasLive: false,
    ),
    StoryItemModel(
      id: '7',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_10.jpeg',
      name: 'رالف ادواردز',
      isViewed: false,
      hasLive: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    // انتخاب اولین استوری به صورت پیش‌فرض
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onStorySelected(_selectedId);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;
    final _mqSize = MediaQuery.sizeOf(context);

    final _avatarSize = _mqSize.width < 400
        ? 60.0
        : _mqSize.width < 600
        ? 68.0
        : 76.0;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: _theme.colorScheme.outline.withValues(alpha: 0.06),
          ),
          bottom: BorderSide(
            color: _theme.colorScheme.outline.withValues(alpha: 0.06),
          ),
        ),
      ),
      child: SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: _stories.map((story) {
            final isSelected = _selectedId == story.id;

            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedId = story.id;
                });
                widget.onStorySelected(story.id);
              },
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: isSelected ? 2 : 4,
                  ),
                  transform: Matrix4.identity()..scale(isSelected ? 1.0 : 0.92),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          // Avatar with ring
                          Container(
                            width: _avatarSize,
                            height: _avatarSize,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: story.isViewed
                                  ? LinearGradient(
                                      colors: [
                                        _theme.colorScheme.outline.withValues(
                                          alpha: 0.3,
                                        ),
                                        _theme.colorScheme.outline.withValues(
                                          alpha: 0.3,
                                        ),
                                      ],
                                    )
                                  : LinearGradient(
                                      colors: [
                                        _theme.colorScheme.primary,
                                        _theme.colorScheme.secondary,
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _isDark
                                    ? _theme.colorScheme.surface
                                    : Colors.white,
                              ),
                              child: ClipOval(
                                child: SmartImage.asset(
                                  story.imagePath,
                                  width: _avatarSize - 10,
                                  height: _avatarSize - 10,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),

                          // Live badge
                          if (story.hasLive)
                            Positioned(
                              bottom: 2,
                              right: 2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: _theme.colorScheme.error,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'زنده',
                                  style: _theme.textTheme.labelSmall?.copyWith(
                                    color: _theme.colorScheme.onError,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),

                          // Selection indicator
                          if (isSelected)
                            Positioned(
                              bottom: -4,
                              left: 0,
                              right: 0,
                              child: Container(
                                height: 3,
                                decoration: BoxDecoration(
                                  color: _theme.colorScheme.primary,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        story.name,
                        style: _theme.textTheme.labelSmall?.copyWith(
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w400,
                          fontSize: _avatarSize < 68 ? 9 : 10,
                          color: isSelected
                              ? _theme.colorScheme.primary
                              : _isDark
                              ? _theme.colorScheme.onSurfaceVariant
                              : _theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class StoryItemModel {
  final String id;
  final String imagePath;
  final String name;
  final bool isViewed;
  final bool hasLive;

  const StoryItemModel({
    required this.id,
    required this.imagePath,
    required this.name,
    this.isViewed = false,
    this.hasLive = false,
  });
}
