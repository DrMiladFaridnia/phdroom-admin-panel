// test/course_models_test.dart
//
// تست مدل‌های ماژول دوره‌ها — قرارداد DRF ↔ Flutter
// سبک مطابق cloud_models_test.dart: بدون mock، fixture دستی + edge-caseها

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';

Map<String, dynamic> drfCourseListJson() => {
      'id': 12,
      'title': 'دوره جامع فلاتر',
      'slug': 'دوره-جامع-فلاتر',
      'summary': 'خلاصه دوره',
      'cover_image': '/media/course/covers/26/09/cover--a1.png',
      'category': 3,
      'category_title': 'برنامه‌نویسی',
      'course_type': 2,
      'course_type_title': 'آنلاین',
      'course_type_code': 'online',
      'level': 'beginner',
      'duration': 720,
      'capacity': 30,
      'price': '500000',
      'is_free': false,
      'status': 'published',
      'start_at': '2026-10-01T10:00:00+03:30',
      'end_at': null,
      'publish_at': '2026-09-01T08:00:00+03:30',
      'is_active': true,
      'is_published': true,
      'created_at': '2026-08-20T12:00:00+03:30',
    };

Map<String, dynamic> drfCourseDetailJson() => {
      ...drfCourseListJson(),
      'description': 'توضیحات کامل دوره',
      'intro_video': '/media/course/intros/26/09/intro--b2.mp4',
      'intro_video_thumbnail': '/media/course/intro-thumbs/26/09/t--c3.png',
      'intro_video_duration': 180,
      'category_detail': {'id': 3, 'title': 'برنامه‌نویسی', 'slug': 'programming', 'parent': null},
      'course_type_detail': {'id': 2, 'title': 'آنلاین', 'code': 'online', 'type': 'online'},
      'tags': [
        {'id': 1, 'name': 'فلاتر', 'slug': 'flutter'},
        {'id': 2, 'name': 'موبایل', 'slug': 'mobile'},
      ],
      'instructors': [
        {'id': 5, 'user': 9, 'username': 'teacher1', 'full_name': 'علی رضایی', 'role': 'primary', 'sort_order': 0},
        {'id': 6, 'user': 11, 'username': 'teacher2', 'full_name': null, 'role': 'assistant', 'sort_order': 1},
      ],
      'center_id': 4,
      'region_id': 1,
    };

Map<String, dynamic> drfSyllabusTreeJson() => {
      'id': 1,
      'course': 12,
      'parent': null,
      'title': 'فصل اول: مقدمات',
      'type': 'section',
      'sort_order': 1,
      'is_preview': true,
      'is_active': true,
      'children': [
        {
          'id': 2,
          'course': 12,
          'parent': 1,
          'title': 'جلسه اول: نصب',
          'type': 'lesson',
          'sort_order': 1,
          'duration': 600,
          'is_preview': true,
          'is_active': true,
          'children': [],
          'files': [
            {
              'id': 7,
              'syllabus': 2,
              'course_id': 12,
              'title': 'ویدئو جلسه اول',
              'file': '/media/course/syllabus/26/09/v.mp4',
              'file_url': '/media/course/syllabus/26/09/v.mp4',
              'file_type': 'video',
              'mime_type': 'video/mp4',
              'file_size': 1048576,
              'duration': 600,
              'is_downloadable': false,
              'is_preview': true,
              'sort_order': 1,
            },
          ],
        },
        {
          'id': 3,
          'course': 12,
          'parent': 1,
          'title': 'جلسه دوم: تنظیمات',
          'type': 'lesson',
          'sort_order': 2,
          'is_preview': false,
          'is_active': true,
          'children': [],
          'files': [],
        },
      ],
      'files': [],
    };

void main() {
  group('CourseType', () {
    test('پارس کامل', () {
      final t = CourseType.fromJson({
        'id': 2, 'title': 'کارگاه', 'code': 'workshop', 'type': 'workshop',
        'is_active': true, 'sort_order': 3,
      });
      expect(t.id, 2);
      expect(t.type, 'workshop');
      expect(t.isActive, isTrue);
    });

    test('مقادیر null ایمن', () {
      final t = CourseType.fromJson({'id': '5'});
      expect(t.id, 5);
      expect(t.title, '');
      expect(t.type, '');
      expect(t.isActive, isTrue);
    });
  });

  group('CourseCategory', () {
    test('پارس درختی دو سطح', () {
      final cat = CourseCategory.fromJson({
        'id': 1, 'title': 'والد', 'slug': 'parent', 'parent': null,
        'is_active': true,
        'children': [
          {'id': 2, 'title': 'فرزند', 'slug': 'child', 'parent': 1, 'is_active': true, 'children': []},
        ],
      });
      expect(cat.children.length, 1);
      expect(cat.children.first.parent, 1);
      expect(cat.selfAndDescendantIds(), [1, 2]);
    });

    test('children نال → لیست خالی', () {
      final cat = CourseCategory.fromJson({'id': 9, 'title': 'x', 'slug': 'x'});
      expect(cat.children, isEmpty);
    });
  });

  group('Course (list)', () {
    test('پارس کامل JSON استاندارد DRF', () {
      final c = Course.fromJson(drfCourseListJson());
      expect(c.id, 12);
      expect(c.title, 'دوره جامع فلاتر');
      expect(c.categoryId, 3);
      expect(c.categoryTitle, 'برنامه‌نویسی');
      expect(c.courseTypeCode, 'online');
      expect(c.price, '500000');
      expect(c.isFree, isFalse);
      expect(c.status, 'published');
      expect(c.isPublished, isTrue);
      expect(c.capacity, 30);
      expect(c.startAt, isNotNull);
    });

    test('مقادیر null ایمن', () {
      final c = Course.fromJson({'id': '3', 'title': 'مینیمال', 'slug': 'm'});
      expect(c.id, 3);
      expect(c.summary, isNull);
      expect(c.price, '0');
      expect(c.tags, isEmpty);
      expect(c.instructors, isEmpty);
      expect(c.isPublished, isFalse);
      expect(c.isDraft, isTrue);
    });

    test('status label', () {
      expect(Course.fromJson({...drfCourseListJson(), 'status': 'suspended'}).statusLabel, 'معلق');
      expect(Course.fromJson({...drfCourseListJson(), 'status': 'archived'}).statusLabel, 'بایگانی');
      expect(Course.fromJson({...drfCourseListJson(), 'status': 'draft'}).statusLabel, 'پیش‌نویس');
    });

    test('level label و price label', () {
      expect(Course.fromJson(drfCourseListJson()).levelLabel, 'مقدماتی');
      expect(Course.fromJson(drfCourseListJson()).priceLabel, '۵۰۰۰۰۰ تومان');
      expect(Course.fromJson({...drfCourseListJson(), 'is_free': true}).priceLabel, 'رایگان');
    });
  });

  group('Course (detail)', () {
    test('نستد tags/instructors/category_detail', () {
      final c = Course.fromJson(drfCourseDetailJson());
      expect(c.description, 'توضیحات کامل دوره');
      expect(c.tags.length, 2);
      expect(c.tags.first.slug, 'flutter');
      expect(c.instructors.length, 2);
      expect(c.instructors.first.role, 'primary');
      expect(c.categoryDetail?.title, 'برنامه‌نویسی');
      expect(c.courseTypeDetail?.type, 'online');
    });

    test('effectiveTypeCode و typeLabel', () {
      final c = Course.fromJson(drfCourseDetailJson());
      expect(c.effectiveTypeCode, 'online');
      expect(c.typeLabel, 'آنلاین');

      final w = Course.fromJson({
        ...drfCourseDetailJson(),
        'course_type_detail': {'id': 4, 'title': 'کارگاه', 'code': 'workshop', 'type': 'workshop'},
      });
      expect(w.typeLabel, 'کارگاه');

      // fallback: بدون detail → از course_type_code
      final f = Course.fromJson({...drfCourseListJson(), 'course_type_code': 'hybrid'});
      expect(f.typeLabel, 'ترکیبی');
    });

    test('primaryInstructorName — primary اولویت دارد', () {
      final c = Course.fromJson(drfCourseDetailJson());
      expect(c.primaryInstructorName, 'علی رضایی');
    });

    test('sortedInstructors — همهٔ مدرسین با ترتیب API', () {
      final c = Course.fromJson(drfCourseDetailJson());
      expect(c.sortedInstructors.length, 2);
      expect(c.sortedInstructors.first.displayRole, 'مدرس اصلی');
      expect(
        Course.instructorDisplayName(c.sortedInstructors[1]),
        'teacher2',
      );
      expect(c.sortedInstructors[1].displayRole, 'دستیار');
    });
  });

  group('SyllabusNode', () {
    test('درخت کامل با فایل ویدئو', () {
      final root = SyllabusNode.fromJson(drfSyllabusTreeJson());
      expect(root.isSection, isTrue);
      expect(root.children.length, 2);
      final videoFiles = root.allVideoFiles();
      expect(videoFiles.length, 1);
      expect(videoFiles.first.duration, 600);
      expect(root.totalMediaDuration(), 600);
      expect(root.children.first.files.first.isVideo, isTrue);
    });

    test('typeLabel', () {
      final root = SyllabusNode.fromJson(drfSyllabusTreeJson());
      expect(root.typeLabel, 'بخش');
      expect(root.children.first.typeLabel, 'جلسه');
    });

    test('فایل PDF label', () {
      final f = CourseFile.fromJson({
        'id': 1, 'title': 'جزوه', 'file_type': 'pdf', 'file_size': '2048',
      });
      expect(f.fileTypeLabel, 'PDF');
      expect(f.fileSize, 2048);
      expect(f.isVideo, isFalse);
    });
  });

  group('CoursePaginated', () {
    test('پارس پاسخ paginated استاندارد بک‌اند', () {
      final payload = {
        'results': [drfCourseListJson()],
        'count': 25,
        'total_pages': 2,
        'current_page': 1,
        'has_next': true,
        'has_previous': false,
      };
      final pg = CoursePaginated.fromData(payload, Course.fromJson);
      expect(pg.results.length, 1);
      expect(pg.count, 25);
      expect(pg.totalPages, 2);
      expect(pg.hasNext, isTrue);
    });

    test('پاسخ List ساده → تک‌صفحه', () {
      final pg = CoursePaginated.fromData(
        [drfCourseListJson(), drfCourseListJson()],
        Course.fromJson,
      );
      expect(pg.results.length, 2);
      expect(pg.count, 2);
      expect(pg.totalPages, 1);
      expect(pg.hasNext, isFalse);
    });

    test('پاسخ خراب → خالی و ایمن', () {
      final pg = CoursePaginated.fromData(null, Course.fromJson);
      expect(pg.results, isEmpty);
      expect(pg.count, 0);
    });
  });
}
