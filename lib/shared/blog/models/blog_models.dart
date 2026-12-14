// lib/app/models/blog/blog_models.dart
//
// مدل‌های ماژول Blog — هم‌راستا با بک‌اند Django (blog/api/serializers.py)
// پارس دستی JSON مطابق سبک مدل‌های پروژه (بدون codegen).

// ============================================================
// 📂 BlogCategory
// ============================================================

class BlogCategory {
  final int id;
  final String title;
  final int? parent;
  final String? parentTitle;
  final String? icon;
  final bool isActive;
  final DateTime? createdAt;
  final int postCount;

  const BlogCategory({
    required this.id,
    required this.title,
    this.parent,
    this.parentTitle,
    this.icon,
    this.isActive = true,
    this.createdAt,
    this.postCount = 0,
  });

  factory BlogCategory.fromJson(Map<String, dynamic> json) {
    return BlogCategory(
      id: _toInt(json['id']) ?? 0,
      title: (json['title'] ?? '').toString(),
      parent: _toInt(json['parent']),
      parentTitle: json['parent_title']?.toString(),
      icon: json['icon']?.toString(),
      isActive: json['is_active'] is bool
          ? json['is_active'] as bool
          : (json['is_active']?.toString() == 'true'),
      createdAt: _toDate(json['created_at']),
      postCount: _toInt(json['post_count']) ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'parent': parent,
        'parent_title': parentTitle,
        'icon': icon,
        'is_active': isActive,
        'created_at': createdAt?.toIso8601String(),
        'post_count': postCount,
      };
}

// ============================================================
// 🏷 BlogTag
// ============================================================

class BlogTag {
  final int id;
  final String name;
  final bool isActive;
  final DateTime? createdAt;

  const BlogTag({
    required this.id,
    required this.name,
    this.isActive = true,
    this.createdAt,
  });

  factory BlogTag.fromJson(Map<String, dynamic> json) {
    return BlogTag(
      id: _toInt(json['id']) ?? 0,
      name: (json['name'] ?? '').toString(),
      isActive: json['is_active'] is bool
          ? json['is_active'] as bool
          : (json['is_active']?.toString() == 'true'),
      createdAt: _toDate(json['created_at']),
    );
  }
}

// ============================================================
// 🖼 BlogPostImage
// ============================================================

class BlogPostImage {
  final int id;
  final int? post;
  final String? image;
  final String? imageUrl;
  final int order;
  final String? caption;

  const BlogPostImage({
    required this.id,
    this.post,
    this.image,
    this.imageUrl,
    this.order = 0,
    this.caption,
  });

  factory BlogPostImage.fromJson(Map<String, dynamic> json) {
    return BlogPostImage(
      id: _toInt(json['id']) ?? 0,
      post: _toInt(json['post']),
      image: json['image']?.toString(),
      imageUrl: json['image_url']?.toString(),
      order: _toInt(json['order']) ?? 0,
      caption: json['caption']?.toString(),
    );
  }
}

// ============================================================
// 📎 BlogPostAttachment
// ============================================================

class BlogPostAttachment {
  final int id;
  final int? post;
  final String? file;
  final String? fileUrl;
  final String? title;

  const BlogPostAttachment({
    required this.id,
    this.post,
    this.file,
    this.fileUrl,
    this.title,
  });

  factory BlogPostAttachment.fromJson(Map<String, dynamic> json) {
    return BlogPostAttachment(
      id: _toInt(json['id']) ?? 0,
      post: _toInt(json['post']),
      file: json['file']?.toString(),
      fileUrl: json['file_url']?.toString(),
      title: json['title']?.toString(),
    );
  }
}

// ============================================================
// 📰 BlogPost
// ============================================================

class BlogPost {
  final int id;
  final int? category;
  final String? categoryTitle;
  final String title;
  final String? summary;
  final String body;
  final String? coverImage;
  final bool isActive;
  final String? tagsText;
  final List<String> tags;
  final DateTime? publishAt;
  final DateTime? expireAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? key;
  final int sortOrder;
  final String? ctaLabel;
  final String? ctaTarget;
  final int viewsCount;
  final int likesCount;

  /// محدودهٔ نمایش این ردیف — بک‌اند می‌گوید «پیش‌فرض سراسری» است یا
  /// اختصاصی کدام مرکز/منطقه (فقط‌خواندنی؛ نوشتن از فرم انجام می‌شود).
  final int centerId;
  final int regionId;
  final String scopeKind; // global | center | region
  final String scopeLabel;
  final List<BlogPostImage> images;
  final List<BlogPostAttachment> attachments;

  const BlogPost({
    required this.id,
    this.category,
    this.categoryTitle,
    required this.title,
    this.summary,
    required this.body,
    this.coverImage,
    this.isActive = true,
    this.tagsText,
    this.tags = const [],
    this.publishAt,
    this.expireAt,
    this.createdAt,
    this.updatedAt,
    this.key,
    this.sortOrder = 0,
    this.ctaLabel,
    this.ctaTarget,
    this.viewsCount = 0,
    this.likesCount = 0,
    this.centerId = -1,
    this.regionId = -1,
    this.scopeKind = 'global',
    this.scopeLabel = 'سراسری',
    this.images = const [],
    this.attachments = const [],
  });

  factory BlogPost.fromJson(Map<String, dynamic> json) {
    return BlogPost(
      id: _toInt(json['id']) ?? 0,
      category: _toInt(json['category']),
      categoryTitle: json['category_title']?.toString(),
      title: (json['title'] ?? '').toString(),
      summary: json['summary']?.toString(),
      body: (json['body'] ?? '').toString(),
      coverImage: json['cover_image']?.toString(),
      isActive: json['is_active'] is bool
          ? json['is_active'] as bool
          : (json['is_active']?.toString() == 'true'),
      tagsText: json['tags_text']?.toString(),
      tags: (json['tags'] is List)
          ? (json['tags'] as List).map((e) => e.toString()).toList()
          : const [],
      publishAt: _toDate(json['publish_at']),
      expireAt: _toDate(json['expire_at']),
      createdAt: _toDate(json['created_at']),
      updatedAt: _toDate(json['updated_at']),
      key: json['key']?.toString(),
      sortOrder: _toInt(json['sort_order']) ?? 0,
      ctaLabel: json['cta_label']?.toString(),
      ctaTarget: json['cta_target']?.toString(),
      viewsCount: _toInt(json['views_count']) ?? 0,
      likesCount: _toInt(json['likes_count']) ?? 0,
      centerId: _toInt(json['center_id']) ?? -1,
      regionId: _toInt(json['region_id']) ?? -1,
      scopeKind: (json['scope_kind'] ?? 'global').toString(),
      scopeLabel: (json['scope_label'] ?? 'سراسری').toString(),
      images: _toList(json['images'], BlogPostImage.fromJson),
      attachments: _toList(json['attachments'], BlogPostAttachment.fromJson),
    );
  }
}

// ============================================================
// 📄 صفحه‌بندی — ساختار paginated_response بک‌اند
// data: { results, count, total_pages, current_page, has_next, has_previous }
// ============================================================

class BlogPaginated<T> {
  final List<T> results;
  final int count;
  final int totalPages;
  final int currentPage;
  final bool hasNext;
  final bool hasPrevious;

  const BlogPaginated({
    required this.results,
    required this.count,
    required this.totalPages,
    required this.currentPage,
    required this.hasNext,
    required this.hasPrevious,
  });

  factory BlogPaginated.fromData(
    dynamic data,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (data is List) {
      return BlogPaginated(
        results: _toList(data, fromJson),
        count: data.length,
        totalPages: 1,
        currentPage: 1,
        hasNext: false,
        hasPrevious: false,
      );
    }
    final map = _asStringMap(data) ?? <String, dynamic>{};
    return BlogPaginated(
      results: _toList(map['results'], fromJson),
      count: _toInt(map['count']) ?? 0,
      totalPages: _toInt(map['total_pages']) ?? 1,
      currentPage: _toInt(map['current_page']) ?? 1,
      hasNext: map['has_next'] == true,
      hasPrevious: map['has_previous'] == true,
    );
  }
}

// ============================================================
// 🔧 Helpers
// ============================================================

int? _toInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString());
}

DateTime? _toDate(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString());
}

Map<String, dynamic>? _asStringMap(dynamic v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return Map<String, dynamic>.from(v);
  return null;
}

List<T> _toList<T>(dynamic v, T Function(Map<String, dynamic>) fromJson) {
  if (v is List) {
    final out = <T>[];
    for (final item in v) {
      final map = _asStringMap(item);
      if (map != null) out.add(fromJson(map));
    }
    return out;
  }
  return const [];
}
