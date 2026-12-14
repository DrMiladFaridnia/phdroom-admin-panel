// test/certificate_models_test.dart
//
// تست مدل‌های سیستم گواهینامه — قرارداد DRF ↔ Flutter
// (بدون mock؛ fixture دستی + edge-case مطابق cloud_models_test)

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/course/models/certificate_models.dart';

Map<String, dynamic> drfTemplateJson({int id = 7}) => {
      'id': id,
      'title': 'قالب رسمی طلایی',
      'description': 'قالب پیش‌فرض دوره‌های تخصصی',
      'background': '/media/course/templates/backgrounds/gold--ab.png',
      'width': 842,
      'height': 595,
      'orientation': 'landscape',
      'status': 'active',
      'is_default': true,
      'version': 4,
      'elements_count': 3,
      'fields_count': 6,
      'center_id': 12,
      'region_id': 3,
      'updated_at': '2026-09-14T10:00:00+03:30',
    };

Map<String, dynamic> drfFieldJson() => {
      'id': 1,
      'field_key': 'user_name',
      'label': 'نام دریافت‌کننده',
      'source': 'user_name',
      'data_type': 'text',
      'is_required': true,
      'placeholder': 'علی محمدی',
      'default_value': '',
    };

Map<String, dynamic> drfElementJson() => {
      'id': 21,
      'template': 7,
      'element_type': 'dynamic_text',
      'name': 'نام دانشجو',
      'field_key': 'user_name',
      'text': null,
      'image': null,
      'x': '0.2500',
      'y': '0.4000',
      'width': '0.5000',
      'height': '0.0800',
      'rotation': '0.00',
      'z_index': 1,
      'is_required': false,
      'visible': true,
      'locked': false,
      'style': {
        'font_family': 'Vazirmatn',
        'font_size': 48,
        'font_weight': 'bold',
        'color': '#000000',
        'text_align': 'center',
        'vertical_align': 'center',
        'direction': 'rtl',
      },
    };

Map<String, dynamic> drfCertificateListJson() => {
      'id': 5,
      'certificate_number': 'CRT-2026-7-000123-AB12',
      'verification_code': 'VC-xyzABC123',
      'enrollment': 44,
      'enrollment_course': 'دوره جامع فلاتر',
      'student_name': 'علی رضایی',
      'template': 7,
      'status': 'issued',
      'issued_at': '2026-09-09T10:00:00+03:30',
      'revoked_at': null,
      'revocation_reason': null,
      'has_file': true,
    };

void main() {
  group('CertificateTemplateModel', () {
    test('پارس کامل', () {
      final t = CertificateTemplateModel.fromJson(drfTemplateJson());
      expect(t.id, 7);
      expect(t.title, 'قالب رسمی طلایی');
      expect(t.isLandscape, isTrue);
      expect(t.isActive, isTrue);
      expect(t.isDefault, isTrue);
      expect(t.elementsCount, 3);
      expect(t.fieldsCount, 6);
      expect(t.centerId, 12);
    });

    test('مقادیر null ایمن', () {
      final t = CertificateTemplateModel.fromJson({'id': 1});
      expect(t.title, '');
      expect(t.status, 'draft');
      expect(t.isActive, isFalse);
      expect(t.orientation, 'portrait');
      expect(t.isLandscape, isFalse);
      expect(t.version, 1);
      expect(t.description, '');
    });

    test('version و description و updated_at', () {
      final t = CertificateTemplateModel.fromJson(drfTemplateJson());
      expect(t.version, 4);
      expect(t.description, 'قالب پیش‌فرض دوره‌های تخصصی');
      expect(t.updatedAt, isNotNull);
    });

    test('وضعیت archived فعال نیست', () {
      final t = CertificateTemplateModel.fromJson(
          {...drfTemplateJson(), 'status': 'archived'});
      expect(t.isActive, isFalse);
      expect(t.statusLabel, 'بایگانی');
    });
  });

  group('CertificateFieldModel', () {
    test('پارس کامل', () {
      final f = CertificateFieldModel.fromJson(drfFieldJson());
      expect(f.fieldKey, 'user_name');
      expect(f.label, 'نام دریافت‌کننده');
      expect(f.source, 'user_name');
      expect(f.dataType, 'text');
      expect(f.isRequired, isTrue);
      expect(f.placeholderLabel, 'علی محمدی');
    });

    test('placeholder خالی → label', () {
      final f = CertificateFieldModel.fromJson({
        'field_key': 'course_title',
        'label': 'عنوان دوره',
        'source': 'course_title',
      });
      expect(f.placeholderLabel, 'عنوان دوره');
      expect(f.isCustom, isFalse);
    });

    test('فیلد سفارشی با default_value', () {
      final f = CertificateFieldModel.fromJson({
        'field_key': 'organization_name',
        'label': 'نام سازمان',
        'source': 'custom',
        'default_value': 'مؤسسه جانا',
      });
      expect(f.isCustom, isTrue);
      expect(f.defaultValue, 'مؤسسه جانا');
      expect(f.toWriteJson()['default_value'], 'مؤسسه جانا');
    });
  });

  group('CertificateElementModel', () {
    test('پارس مختصات رشته‌ای/عددی', () {
      final e = CertificateElementModel.fromJson(drfElementJson());
      expect(e.isDynamic, isTrue);
      expect(e.x, 0.25);
      expect(e.y, 0.4);
      expect(e.width, 0.5);
      expect(e.height, 0.08);
      expect(e.rotation, 0.0);
      expect(e.style['font_family'], 'Vazirmatn');
      expect(e.displayText, 'user_name');
    });

    test('فیلدهای Designer — name/visible/locked', () {
      final e = CertificateElementModel.fromJson(drfElementJson());
      expect(e.name, 'نام دانشجو');
      expect(e.visible, isTrue);
      expect(e.locked, isFalse);
      expect(e.isImage, isFalse);
      expect(e.isQr, isFalse);
    });

    test('پارس نوع image با URL', () {
      final e = CertificateElementModel.fromJson({
        'id': 3,
        'element_type': 'image',
        'name': 'امضا',
        'image': '/media/course/templates/logos/sig.png',
        'x': '0.1',
        'y': '0.1',
        'width': '0.2',
        'height': '0.2',
        'visible': false,
        'locked': true,
      });
      expect(e.isImage, isTrue);
      expect(e.visible, isFalse);
      expect(e.locked, isTrue);
      expect(e.image, contains('sig.png'));
    });

    test('toJson — image_data فقط وقتی مقدار دارد', () {
      const withFile = CertificateElementModel(
        elementType: 'image',
        imageData: 'QUJD',
        x: 0.1, y: 0.1, width: 0.2, height: 0.2,
      );
      expect(withFile.toJson()['image_data'], 'QUJD');
      expect(withFile.toJson()['image'], isNull);

      const plain = CertificateElementModel(
        elementType: 'text',
        text: 'x',
        name: '',
        visible: false,
        x: 0.1, y: 0.1, width: 0.2, height: 0.2,
      );
      expect(plain.toJson().containsKey('image_data'), isFalse);
      expect(plain.toJson()['visible'], false);
      expect(plain.toJson()['name'], '');
    });

    test('copyWith حفظ id برای update و حذف برای create', () {
      final e = CertificateElementModel.fromJson(drfElementJson());
      final updated = e.copyWith(name: 'تازه');
      expect(updated.id, 21);
      expect(updated.name, 'تازه');
      // مسیر create در Designer از constructor بدون id استفاده می‌کند:
      const fresh = CertificateElementModel(
        elementType: 'text', text: 'x', x: 0, y: 0,
      );
      expect(fresh.toJson().containsKey('id'), isFalse);
    });

    test('text ساده', () {
      final e = CertificateElementModel.fromJson({
        'element_type': 'text',
        'field_key': null,
        'text': 'با موفقیت به پایان رساند',
        'x': 0.1,
        'y': 0.3,
        'width': 0.8,
        'height': 0.1,
      });
      expect(e.isDynamic, isFalse);
      expect(e.displayText, 'با موفقیت به پایان رساند');
    });

    test('toJson برای Layout — بدون id یعنی create', () {
      const e = CertificateElementModel(
        elementType: 'dynamic_text',
        fieldKey: 'user_name',
        x: 0.25,
        y: 0.4,
        width: 0.5,
        height: 0.08,
      );
      final j = e.toJson();
      expect(j.containsKey('id'), isFalse);
      expect(j['element_type'], 'dynamic_text');
      expect(j['field_key'], 'user_name');
      expect(j['x'], 0.25);
    });

    test('toJson با id برای update', () {
      final e = CertificateElementModel.fromJson(drfElementJson());
      expect(e.toJson()['id'], 21);
    });
  });

  group('CertificateModel', () {
    test('پارس لیست (student_name از snapshot)', () {
      final c = CertificateModel.fromJson(drfCertificateListJson());
      expect(c.id, 5);
      expect(c.certificateNumber.startsWith('CRT-2026'), isTrue);
      expect(c.courseTitle, 'دوره جامع فلاتر');
      expect(c.studentName, 'علی رضایی');
      expect(c.isIssued, isTrue);
      expect(c.hasFile, isTrue);
      expect(c.templateId, 7);
    });

    test('پارس جزئیات با snapshot', () {
      final c = CertificateModel.fromJson({
        'id': 9,
        'certificate_number': 'X',
        'verification_code': 'Y',
        'status': 'revoked',
        'snapshot_data': {
          'values': {'user_name': 'مریم', 'course_title': 'دوره X'},
        },
      });
      expect(c.isRevoked, isTrue);
      expect(c.statusLabel, 'باطل‌شده');
      expect(c.studentName, 'مریم');
      expect(c.courseTitle, isNull);
      expect(c.snapshot!['values'], isNotNull);
    });
  });
}
