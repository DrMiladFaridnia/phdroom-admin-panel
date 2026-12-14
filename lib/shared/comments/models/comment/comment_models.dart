// lib/app/models/comment/comment_models.dart

class CommentItem {
  const CommentItem({
    required this.id,
    required this.comment,
    required this.moduleName,
    required this.targetId,
    required this.status,
    required this.createdAt,
    this.userId,
    this.authorName = 'کاربر',
    this.targetTitle = '',
    this.parentId,
    this.replies = const [],
  });

  final int id;
  final int? userId;
  final String authorName;
  final String comment;
  final String moduleName;
  final int targetId;
  final String targetTitle;
  final int? parentId;
  final String status;
  final DateTime? createdAt;
  final List<CommentItem> replies;

  /// عنوان قابل‌نمایش هدف (دوره/خبر/استوری) — بدون شناسه.
  String get targetLabel {
    final t = targetTitle.trim();
    if (t.isNotEmpty) return t;
    switch (moduleName) {
      case CommentModules.course:
        return 'دوره';
      case CommentModules.news:
        return 'خبر';
      case CommentModules.story:
        return 'استوری';
      default:
        return 'مورد';
    }
  }

  factory CommentItem.fromJson(Map<String, dynamic> json) {
    final repliesRaw = json['replies'];
    final replies = <CommentItem>[];
    if (repliesRaw is List) {
      for (final item in repliesRaw) {
        if (item is Map<String, dynamic>) {
          replies.add(CommentItem.fromJson(item));
        } else if (item is Map) {
          replies.add(CommentItem.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return CommentItem(
      id: _asInt(json['id']) ?? 0,
      userId: _asInt(json['user_id']),
      authorName: (json['author_name'] ?? 'کاربر').toString(),
      comment: (json['comment'] ?? '').toString(),
      moduleName: (json['module_name'] ?? '').toString(),
      targetId: _asInt(json['target_id']) ?? 0,
      targetTitle: (json['target_title'] ?? '').toString(),
      parentId: _asInt(json['parent_id']),
      status: (json['status'] ?? '').toString(),
      createdAt: _asDate(json['created_at']),
      replies: replies,
    );
  }

  static int? _asInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    return int.tryParse(v.toString());
  }

  static DateTime? _asDate(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString());
  }
}

abstract final class CommentModules {
  static const course = 'course';
  static const news = 'news';
  static const story = 'story';
}

/// ماژول‌های قابل‌ذخیره (بوکمارک)
abstract final class BookmarkModules {
  static const course = 'course';
  static const news = 'news';
  static const courseLesson = 'course_lesson';
}

class ContentLikeState {
  const ContentLikeState({
    required this.moduleName,
    required this.targetId,
    required this.likesCount,
    required this.liked,
  });

  final String moduleName;
  final int targetId;
  final int likesCount;
  final bool liked;

  factory ContentLikeState.fromJson(Map<String, dynamic> json) {
    return ContentLikeState(
      moduleName: (json['module_name'] ?? '').toString(),
      targetId: int.tryParse('${json['target_id']}') ?? 0,
      likesCount: int.tryParse('${json['likes_count']}') ?? 0,
      liked: json['liked'] == true,
    );
  }

  ContentLikeState copyWith({int? likesCount, bool? liked}) {
    return ContentLikeState(
      moduleName: moduleName,
      targetId: targetId,
      likesCount: likesCount ?? this.likesCount,
      liked: liked ?? this.liked,
    );
  }
}

class ContentBookmarkState {
  const ContentBookmarkState({
    required this.moduleName,
    required this.targetId,
    required this.saved,
  });

  final String moduleName;
  final int targetId;
  final bool saved;

  factory ContentBookmarkState.fromJson(Map<String, dynamic> json) {
    return ContentBookmarkState(
      moduleName: (json['module_name'] ?? '').toString(),
      targetId: int.tryParse('${json['target_id']}') ?? 0,
      saved: json['saved'] == true,
    );
  }

  ContentBookmarkState copyWith({bool? saved}) {
    return ContentBookmarkState(
      moduleName: moduleName,
      targetId: targetId,
      saved: saved ?? this.saved,
    );
  }
}

/// آیتم لیست ذخیره‌شده‌ها
class ContentBookmarkItem {
  const ContentBookmarkItem({
    required this.id,
    required this.moduleName,
    required this.targetId,
    required this.title,
    this.subtitle = '',
    this.coverImage,
    this.courseId,
    this.courseTitle,
    this.lessonTitle,
    this.postId,
    this.route,
    this.createdAt,
  });

  final int id;
  final String moduleName;
  final int targetId;
  final String title;
  final String subtitle;
  final String? coverImage;
  final int? courseId;
  final String? courseTitle;
  final String? lessonTitle;
  final int? postId;
  final String? route;
  final DateTime? createdAt;

  bool get isCourse => moduleName == BookmarkModules.course;
  bool get isNews => moduleName == BookmarkModules.news;
  bool get isLesson => moduleName == BookmarkModules.courseLesson;

  factory ContentBookmarkItem.fromJson(Map<String, dynamic> json) {
    return ContentBookmarkItem(
      id: int.tryParse('${json['id']}') ?? 0,
      moduleName: (json['module_name'] ?? '').toString(),
      targetId: int.tryParse('${json['target_id']}') ?? 0,
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      coverImage: json['cover_image']?.toString(),
      courseId: int.tryParse('${json['course_id'] ?? ''}'),
      courseTitle: json['course_title']?.toString(),
      lessonTitle: json['lesson_title']?.toString(),
      postId: int.tryParse('${json['post_id'] ?? ''}'),
      route: json['route']?.toString(),
      createdAt: DateTime.tryParse('${json['created_at'] ?? ''}'),
    );
  }
}
