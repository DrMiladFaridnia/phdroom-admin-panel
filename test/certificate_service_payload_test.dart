// test/certificate_service_payload_test.dart
//
// تست سرویس گواهینامه — FakeAdapter روی dio (بدون HTTP واقعی)
// بررسی مسیر/متد/payload و پارس پاسخ پاکت‌دار

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/course/models/certificate_models.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/course/services/certificate_service.dart';

class _FakeAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _FakeAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      handler(options);
}

ResponseBody _envelope(dynamic data, [int status = 200]) =>
    ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status_code': status,
        'message': 'ok',
        'data': data,
      }),
      status,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );

void main() {
  late CertificateService service;
  final captured = <RequestOptions>[];

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    captured.clear();
    ApiClient().dio.httpClientAdapter = _FakeAdapter((options) async {
      captured.add(options);
      final path = options.uri.path;
      final method = options.method;

      if (path.endsWith('/course/certificate-templates/') &&
          method == 'GET') {
        return _envelope({
          'results': [
            {
              'id': 7,
              'title': 'قالب تست',
              'status': 'active',
              'orientation': 'landscape',
              'width': 842,
              'height': 595,
              'is_default': false,
              'elements_count': 2,
              'fields_count': 6,
            }
          ],
          'count': 1,
          'total_pages': 1,
          'current_page': 1,
          'has_next': false,
          'has_previous': false,
        });
      }
      if (path.endsWith('/course/certificate-templates/7/') &&
          method == 'GET') {
        return _envelope({
          'id': 7,
          'title': 'قالب تست',
          'orientation': 'portrait',
          'status': 'draft',
          'fields': [
            {'field_key': 'user_name', 'label': 'نام', 'source': 'user_name'}
          ],
          'elements': [
            {
              'id': 3,
              'element_type': 'text',
              'text': 'متن',
              'x': '0.1000',
              'y': '0.2000',
              'width': '0.3000',
              'height': '0.0500',
              'rotation': '0.00',
              'z_index': 1,
              'is_required': false,
              'visible': false,
              'locked': true,
              'name': 'تیتر',
              'style': {'font_size': 24},
            },
            {
              'id': 4,
              'element_type': 'image',
              'name': 'امضا',
              'image': '/media/course/templates/logos/s.png',
              'x': '0.1',
              'y': '0.7',
              'width': '0.2',
              'height': '0.15',
              'visible': true,
              'locked': false,
              'style': {'opacity': 0.9},
            },
          ],
        });
      }
      if (path.endsWith('/course/certificate-templates/') &&
          method == 'POST') {
        return _envelope({
          'id': 8,
          'title': 'قالب جدید',
          'description': 'توضیح',
          'orientation': 'landscape',
          'width': 842,
          'height': 595,
          'status': 'draft',
          'version': 1,
        }, 201);
      }
      if (path.endsWith('/course/certificate-templates/7/') &&
          method == 'PATCH') {
        return _envelope({
          'id': 7,
          'title': 'عنوان ویرایش‌شده',
          'orientation': 'landscape',
          'status': 'active',
          'version': 1,
          'background': null,
          'fields': [],
          'elements': [],
        });
      }
      if (path.endsWith('/course/certificate-templates/7/') &&
          method == 'DELETE') {
        return _envelope(null);
      }
      if (path.endsWith('/course/certificate-templates/7/layout/') &&
          method == 'PUT') {
        return _envelope({
          'created': [
            {'id': 55, 'element_type': 'image', 'image': '/media/x.png'}
          ],
          'updated': [],
          'deleted_count': 0,
          'version': 2,
        });
      }
      if (path.endsWith('/course/certificate-templates/7/preview/') &&
          method == 'GET') {
        return _envelope({
          'values': {'user_name': 'علی محمدی'},
          'verification_code': 'VC',
          'template': {'id': 7, 'elements': []},
        });
      }
      if (path.endsWith('/course/certificate-templates/7/preview-pdf/') &&
          method == 'POST') {
        return ResponseBody.fromBytes(
          const <int>[0x25, 0x50, 0x44, 0x46],
          200,
          headers: {
            Headers.contentTypeHeader: ['application/pdf'],
          },
        );
      }
      if (path.endsWith('/course/certificate-templates/7/fields/') &&
          method == 'POST') {
        return _envelope({
          'id': 41,
          'field_key': 'user_name',
          'label': 'نام دریافت‌کننده',
          'source': 'user_name',
          'data_type': 'text',
          'is_required': false,
        });
      }
      if (path.contains('/certificates/') && method == 'GET' &&
          path.endsWith('/download/')) {
        return ResponseBody.fromBytes(
          const <int>[0x25, 0x50, 0x44, 0x46],
          200,
          headers: {
            Headers.contentTypeHeader: ['application/pdf'],
          },
        );
      }
      if (path.endsWith('/certificates/verify/ABC/') && method == 'GET') {
        return _envelope({'valid': true, 'status': 'issued'});
      }
      if (path.endsWith('/certificates/5/revoke/') && method == 'POST') {
        return _envelope(null);
      }
      if (path.endsWith('/certificates/5/') && method == 'GET') {
        return _envelope({
          'id': 5,
          'certificate_number': 'CRT-1',
          'verification_code': 'VC-1',
          'status': 'issued',
          'has_file': true,
        });
      }
      return _envelope(<String, dynamic>{});
    });
    service = CertificateService();
  });

  group('CertificateService', () {
    test('getTemplates مسیر و پارس paginated', () async {
      final r = await service.getTemplates(status: 'active');
      expect(r['success'], isTrue);
      final pg = r['data'] as CoursePaginated<CertificateTemplateModel>;
      expect(pg.results.single.title, 'قالب تست');
      expect(captured.last.uri.path, contains('/course/certificate-templates/'));
      expect(captured.last.uri.queryParameters['status'], 'active');
    });

    test('getTemplateDetail fields + elements', () async {
      final r = await service.getTemplateDetail(7);
      expect(r['success'], isTrue);
      final data = r['data'] as Map<String, dynamic>;
      final elements =
          (data['elements'] as List).cast<CertificateElementModel>();
      final txt = elements.firstWhere((e) => e.elementType == 'text');
      expect(txt.x, 0.1);
      expect(txt.visible, isFalse);
      expect(txt.locked, isTrue);
      expect(txt.name, 'تیتر');
      final img = elements.firstWhere((e) => e.isImage);
      expect(img.image, contains('s.png'));
      expect(img.style['opacity'], 0.9);
    });

    test('saveLayout PUT با items نرمال‌شده', () async {
      final r = await service.saveLayout(7, [
        const CertificateElementModel(
          elementType: 'text',
          text: 'سلام',
          x: 0.5,
          y: 0.5,
          width: 0.2,
          height: 0.1,
        ),
      ]);
      expect(r['success'], isTrue);
      final req = captured.last;
      expect(req.method, 'PUT');
      expect(req.uri.path, contains('/course/certificate-templates/7/layout/'));
      final body = (req.data is Map)
          ? Map<String, dynamic>.from(req.data as Map)
          : jsonDecode(req.data is String
              ? req.data as String
              : utf8.decode(req.data as List<int>)) as Map<String, dynamic>;
      final el = (body['elements'] as List).first as Map<String, dynamic>;
      expect(el['element_type'], 'text');
      expect(el['x'], 0.5);
    });

    test('saveLayout — version + فیلدهای جدید Designer', () async {
      final r = await service.saveLayout(
        7,
        [
          const CertificateElementModel(
            id: 12,
            elementType: 'text',
            name: 'عنوان',
            text: 'x',
            x: 0.1,
            y: 0.2,
            width: 0.3,
            height: 0.05,
            visible: false,
            locked: true,
          ),
          const CertificateElementModel(
            elementType: 'image',
            name: 'امضا',
            imageData: 'AAA',
            x: 0.5,
            y: 0.5,
            width: 0.2,
            height: 0.2,
          ),
        ],
        version: 1,
      );
      expect(r['success'], isTrue);
      final data = r['data'] as Map<String, dynamic>;
      expect(data['version'], 2);
      expect((data['created'] as List).first['id'], 55);

      final req = captured.last;
      final body =
          Map<String, dynamic>.from(req.data as Map);
      expect(body['version'], 1);
      final els = (body['elements'] as List)
          .cast<Map<String, dynamic>>();
      final withId = els.firstWhere((e) => e.containsKey('id'));
      expect(withId['id'], 12);
      expect(withId['visible'], false);
      expect(withId['locked'], true);
      expect(withId['name'], 'عنوان');
      final img =
          els.firstWhere((e) => e['element_type'] == 'image');
      expect(img['image_data'], 'AAA');
      expect(img.containsKey('image'), isFalse);
    });

    test('previewTemplate — داده واقعی enrollment', () async {
      final r = await service.previewTemplate(7, enrollmentId: 3);
      expect(r['success'], isTrue);
      final data = r['data'] as Map<String, dynamic>;
      expect((data['values'] as Map)['user_name'], 'علی محمدی');
      expect(captured.last.uri.queryParameters['enrollment_id'], '3');
      expect(captured.last.uri.path,
          contains('/course/certificate-templates/7/preview/'));
    });

    test('previewTemplatePdf — بایت PDF', () async {
      final r = await service.previewTemplatePdf(7,
          enrollmentId: 3, values: {'user_name': 'نمونه'});
      expect(r['success'], isTrue);
      expect(r['data'], isA<Uint8List>());
      final req = captured.last;
      final body = Map<String, dynamic>.from(req.data as Map);
      expect(body['enrollment_id'], 3);
      expect((body['values'] as Map)['user_name'], 'نمونه');
    });

    test('createTemplate — multipart با orientation/description', () async {
      final r = await service.createTemplate(
        title: 'قالب جدید',
        orientation: 'landscape',
        width: 842,
        height: 595,
        description: 'توضیح',
      );
      expect(r['success'], isTrue);
      final model = r['data'] as CertificateTemplateModel;
      expect(model.id, 8);
      expect(model.version, 1);
      expect(model.description, 'توضیح');
      final req = captured.last;
      expect(req.method, 'POST');
      // Body می‌تواند FormData یا بایت‌های encode شده باشد
      final d = req.data;
      final raw = d is FormData
          ? d.fields.map((e) => '${e.key}=${e.value}').join('&')
          : d is List<int>
              ? utf8.decode(d, allowMalformed: true)
              : d.toString();
      expect(raw, contains('orientation'));
      expect(raw, contains('landscape'));
      expect(raw, contains('description'));
      expect(raw, contains('توضیح'));
    });

    test('updateTemplate removeBackground — background خالی ارسال می‌شود',
        () async {
      final r = await service.updateTemplate(id: 7, removeBackground: true);
      expect(r['success'], isTrue);
      final req = captured.last;
      expect(req.method, 'PATCH');
      final d = req.data;
      final fields = d is FormData
          ? {for (final e in d.fields) e.key: e.value}
          : <String, String>{};
      expect(fields['background'], '');
    });

    test('updateTemplate — title/orientation/isDefault/status', () async {
      final r = await service.updateTemplate(
        id: 7,
        title: 'عنوان ویرایش‌شده',
        status: 'active',
        isDefault: true,
      );
      expect(r['success'], isTrue);
      final req = captured.last;
      final d = req.data;
      final fields = d is FormData
          ? {for (final e in d.fields) e.key: e.value}
          : <String, String>{};
      expect(fields['title'], 'عنوان ویرایش‌شده');
      expect(fields['status'], 'active');
      expect(fields['is_default'], 'true');
      // عنوان در پاسخ مدل هم parse می‌شود
      expect((r['data'] as CertificateTemplateModel).title,
          'عنوان ویرایش‌شده');
    });

    test('deleteTemplate مسیر و متد', () async {
      final r = await service.deleteTemplate(7);
      expect(r['success'], isTrue);
      expect(captured.last.method, 'DELETE');
      expect(captured.last.uri.path,
          contains('/course/certificate-templates/7/'));
    });

    test('createTemplateField مسیر fields', () async {
      final r = await service.createTemplateField(
        templateId: 7,
        fieldKey: 'user_name',
        label: 'نام دریافت‌کننده',
        source: 'user_name',
      );
      expect(r['success'], isTrue);
      expect((r['data'] as CertificateFieldModel).fieldKey, 'user_name');
      expect(captured.last.uri.path,
          contains('/course/certificate-templates/7/fields/'));
    });

    test('seedDefaultFields — شش فیلد POST می‌شود', () async {
      captured.clear();
      await service.seedDefaultFields(7);
      expect(captured.length, 6);
      expect(captured.every((r) => r.method == 'POST'), isTrue);
    });

    test('revokeCertificate POST با دلیل', () async {
      final r = await service.revokeCertificate(5, reason: 'تقلب');
      expect(r['success'], isTrue);
      expect(captured.last.uri.path, contains('/course/certificates/5/revoke/'));
    });

    test('downloadCertificate بایت برمی‌گرداند', () async {
      final r = await service.downloadCertificate(5);
      expect(r['success'], isTrue);
      expect(r['data'], isA<Uint8List>());
    });

    test('verifyCertificate عمومی', () async {
      final r = await service.verifyCertificate('ABC');
      expect(r['success'], isTrue);
      expect((r['data'] as Map)['valid'], isTrue);
      expect(captured.last.uri.path,
          contains('/course/certificates/verify/ABC/'));
    });
  });
}
