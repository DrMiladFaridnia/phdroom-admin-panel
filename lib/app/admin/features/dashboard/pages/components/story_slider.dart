// lib/app/pages/dashboard/ecommerce_admin_dashboard/components/story_slider.dart

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

class StorySlider extends StatefulWidget {
  const StorySlider({super.key});

  @override
  State<StorySlider> createState() => _StorySliderState();
}

class _StorySliderState extends State<StorySlider> {
  int _selectedIndex = -1;
  final ScrollController _scrollController = ScrollController();

  final List<StoryData> _stories = [
    StoryData(
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_09.jpeg',
      title: 'Jenny Wilson',
      isActive: true,
    ),
    StoryData(
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_10.jpeg',
      title: 'Dianne Russell',
      isActive: false,
    ),
    StoryData(
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_11.jpeg',
      title: 'Wade Warren',
      isActive: false,
    ),
    StoryData(
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_12.jpeg',
      title: 'Darrell Steward',
      isActive: false,
    ),
    StoryData(
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_13.jpeg',
      title: 'Bessie Cooper',
      isActive: false,
    ),
    StoryData(
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_09.jpeg',
      title: 'Leslie Alexander',
      isActive: false,
    ),
    StoryData(
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_10.jpeg',
      title: 'Ralph Edwards',
      isActive: false,
    ),
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    return SizedBox(
      height: 110,
      child: ListView.separated(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        itemCount: _stories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final story = _stories[index];
          final isSelected = _selectedIndex == index;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedIndex = isSelected ? -1 : index;
              });
            },
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 200),
                scale: isSelected ? 1.1 : 1.0,
                child: _StoryItem(story: story, isSelected: isSelected),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StoryItem extends StatelessWidget {
  const _StoryItem({required this.story, required this.isSelected});

  final StoryData story;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 72,
          height: 72,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: story.isActive || isSelected
                ? LinearGradient(
                    colors: [
                      _theme.colorScheme.primary,
                      _theme.colorScheme.secondary,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : const LinearGradient(colors: [Colors.grey, Colors.grey]),
          ),
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: ClipOval(
              child: SmartImage.asset(
                story.imagePath,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          story.title,
          style: _theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w500,
            color: _isDark
                ? _theme.colorScheme.onSurface
                : _theme.colorScheme.onSurface,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class StoryData {
  final String imagePath;
  final String title;
  final bool isActive;

  const StoryData({
    required this.imagePath,
    required this.title,
    this.isActive = false,
  });
}
