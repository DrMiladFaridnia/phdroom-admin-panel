// lib/app/pages/story_simple_editor/simple_story_active_stories_dialog.dart
//
// دیالوگ لیست استوری‌های فعال — از این‌جا کاربر یک استوری فعال انتخاب می‌کند تا
// به‌جای ساخت استوری تازه، اسلاید جدید به همان استوری اضافه شود.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/story/models/story_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/story/services/story_api_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/story/pages/story_simple_editor/simple_story_kit.dart';

class SimpleStoryActiveStoriesDialog extends StatefulWidget {
  const SimpleStoryActiveStoriesDialog({super.key});

  @override
  State<SimpleStoryActiveStoriesDialog> createState() =>
      _SimpleStoryActiveStoriesDialogState();
}

class _SimpleStoryActiveStoriesDialogState
    extends State<SimpleStoryActiveStoriesDialog> {
  final ValueNotifier<bool> _loading = ValueNotifier(true);
  final ValueNotifier<bool> _error = ValueNotifier(false);
  List<StoryAdminRow> _stories = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _loading.dispose();
    _error.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _loading.value = true;
    _error.value = false;
    try {
      final scope = simpleStoryScope(context);
      final result = await StoryApiService().listStories(
        scope,
        filter: const StoryListFilter(isActive: true, pageSize: 50),
      );
      if (mounted) {
        setState(() => _stories = result.results);
        _loading.value = false;
      }
    } on CommerceApiException {
      if (mounted) {
        _error.value = true;
        _loading.value = false;
      }
    } catch (_) {
      if (mounted) {
        _error.value = true;
        _loading.value = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_loading, _error]),
      builder: (context, _) {
        if (_loading.value) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          );
        }
        if (_error.value) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('استوری‌ها خوانده نشدند.'),
                  const SizedBox(height: 12),
                  KitSecondaryButton(label: 'تلاش دوباره', onPressed: _load),
                ],
              ),
            ),
          );
        }
        if (_stories.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('استوری فعالی پیدا نشد.'),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(AdminTokens.gap),
          itemCount: _stories.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final story = _stories[index];
            return _StoryRow(
              story: story,
              onTap: () => Navigator.of(context).pop(story.id),
            );
          },
        );
      },
    );
  }
}

class _StoryRow extends StatelessWidget {
  const _StoryRow({required this.story, required this.onTap});

  final StoryAdminRow story;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AdminTokens.card,
      borderRadius: BorderRadius.circular(AdminTokens.radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AdminTokens.radius),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AdminTokens.radius),
            border: Border.all(color: AdminTokens.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      story.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(
                        AdminText.field,
                        FontWeight.w700,
                        AdminTokens.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${story.itemCount ?? 0} اسلاید',
                      style: AdminText.ts(
                        AdminText.caption,
                        FontWeight.w500,
                        AdminTokens.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.add_circle_outline_rounded,
                color: AdminTokens.blue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<int?> showSimpleStoryActiveStoriesDialog(BuildContext context) {
  return showAdminDialog<int>(
    context,
    title: 'استوری‌های فعال من',
    subtitle: 'یک استوری انتخاب کن تا اسلاید جدید به آن اضافه شود.',
    icon: Icons.auto_awesome_outlined,
    width: 560,
    height: 500,
    body: const SimpleStoryActiveStoriesDialog(),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  );
}
