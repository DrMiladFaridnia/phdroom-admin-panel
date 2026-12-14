// test/course_shop_payload_test.dart
//
// تست سرویس سفارش/پرداخت/ثبت‌نام LMS — آداپتر fake روی dio
// بررسی: مسیر/متد درست، فیلترها، پارس پاسخ پاکت‌دار (orders/payments/
// enrollments با progress) و خطاها

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/course/models/cart_models.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';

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
  ) async {
    if (requestStream != null) {
      final bytes = await requestStream.fold<List<int>>(
        <int>[],
        (acc, chunk) => acc..addAll(chunk),
      );
      options.data = utf8.decode(bytes, allowMalformed: true);
    }
    return handler(options);
  }
}

ResponseBody _envelope(Map<String, dynamic> data, [int status = 200]) =>
    ResponseBody.fromString(
      jsonEncode(
          {'success': true, 'status_code': status, 'message': 'ok', 'data': data}),
      status,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );

ResponseBody _errorEnvelope(
  Map<String, dynamic> errors,
  int status, [
  String message = 'خطا',
]) =>
    ResponseBody.fromString(
      jsonEncode({
        'success': false,
        'status_code': status,
        'message': message,
        'data': null,
        'errors': errors,
      }),
      status,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );

Map<String, dynamic> _orderJson({
  int id = 1,
  String status = 'paid',
  String total = '1450000',
  int itemsCount = 2,
}) =>
    {
      'id': id,
      'order_number': 'ORD-1',
      'status': status,
      'subtotal': total,
      'discount_amount': '0',
      'tax_amount': '0',
      'total_amount': total,
      'currency': 'IRT',
      'items_count': itemsCount,
      'created_at': '2026-09-13T10:00:00Z',
    };

Map<String, dynamic> _paymentJson({
  int id = 5,
  String status = 'successful',
}) =>
    {
      'id': id,
      'order': 1,
      'order_number': 'ORD-1',
      'amount': '1450000',
      'status': status,
      'gateway': 'fake',
      'transaction_id': 'tx-1',
      'tracking_code': 'TRK-9',
      'paid_at': '2026-09-13T10:05:00Z',
      'failure_reason': null,
      'created_at': '2026-09-13T10:00:00Z',
    };

Map<String, dynamic> _enrollmentJson({
  int id = 3,
  int courseId = 7,
}) =>
    {
      'id': id,
      'course': courseId,
      'course_title': 'دوره تست',
      'course_slug': 'c-7',
      'cover_image': null,
      'status': 'active',
      'enrolled_at': '2026-09-13T09:00:00Z',
      'completed_at': null,
      'expires_at': null,
      'progress': {
        'id': 1,
        'enrollment': id,
        'course_id': courseId,
        'total_items': 4,
        'completed_items': 1,
        'progress_percent': '25.00',
        'last_syllabus': null,
        'last_accessed_at': null,
        'started_at': null,
        'completed_at': null,
        'updated_at': null,
      },
    };

void main() {
  late CourseService service;
  final captured = <RequestOptions>[];

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    captured.clear();
    ApiClient().dio.httpClientAdapter = _FakeAdapter((options) async {
      captured.add(options);
      final path = options.uri.path;

      if (path.endsWith('/course/orders/') && options.method == 'GET') {
        return _envelope({
          'results': [_orderJson(), _orderJson(id: 2, status: 'pending')],
          'count': 2,
          'total_pages': 1,
          'current_page': 1,
          'has_next': false,
          'has_previous': false,
        });
      }
      if (path.endsWith('/course/orders/12/') && options.method == 'GET') {
        return _envelope({
          ..._orderJson(id: 12),
          'user': 1,
          'items': [
            {
              'id': 100,
              'order': 12,
              'course_id': 7,
              'course_title': 'دوره تست',
              'unit_price': '1450000',
              'discount_amount': '0',
              'final_price': '1450000',
              'created_at': '2026-09-13T10:00:00Z',
            },
          ],
        });
      }
      if (path.endsWith('/course/orders/checkout/') &&
          options.method == 'POST') {
        return _envelope({
          'order_id': 12,
          'order_number': 'ORD-12',
          'status': 'pending',
          'total_amount': '1450000',
          'currency': 'IRT',
          'payment': {
            'id': 5,
            'status': 'pending',
            'payment_url': 'https://pay.example/5',
          },
          'enrollments': null,
        });
      }
      if (path.endsWith('/course/payments/') && options.method == 'GET') {
        return _envelope({
          'results': [
            _paymentJson(),
            _paymentJson(id: 6, status: 'failed'),
          ],
          'count': 2,
          'total_pages': 1,
          'current_page': 1,
          'has_next': false,
          'has_previous': false,
        });
      }
      if (path.endsWith('/verify/') && options.method == 'POST') {
        return _envelope(_paymentJson());
      }
      if (path.endsWith('/course/enrollments/') && options.method == 'GET') {
        return _envelope({
          'results': [_enrollmentJson()],
          'count': 1,
          'total_pages': 1,
          'current_page': 1,
          'has_next': false,
          'has_previous': false,
        });
      }
      if (path.endsWith('/my-enrollment/') && options.method == 'GET') {
        return _envelope(_enrollmentJson());
      }
      return _errorEnvelope({'detail': 'یافت نشد'}, 404, 'یافت نشد');
    });
    service = CourseService();
  });

  group('getOrders', () {
    test('مسیر و پارس paginated', () async {
      final result = await service.getOrders();
      expect(result['success'], isTrue);
      final pg = result['data'] as CoursePaginated<OrderModel>;
      expect(pg.results.length, 2);
      expect(pg.results.first.orderNumber, 'ORD-1');
      expect(pg.results.first.status, 'paid');
      expect(pg.results.first.statusLabel, 'پرداخت‌شده');
      expect(pg.results.last.statusLabel, 'در انتظار پرداخت');
      expect(captured.last.method, 'GET');
      expect(captured.last.uri.path, endsWith('/course/orders/'));
    });

    test('فیلتر status به query پاس می‌شود', () async {
      await service.getOrders(status: 'paid', page: 2);
      final q = captured.last.uri.queryParameters;
      expect(q['status'], 'paid');
      expect(q['page'], '2');
    });
  });

  group('getOrder', () {
    test('جزئیات با items پارس می‌شود', () async {
      final result = await service.getOrder(12);
      expect(result['success'], isTrue);
      final order = result['data']['order'] as OrderModel;
      final items = result['data']['items'] as List<OrderItemModel>;
      expect(order.id, 12);
      expect(items.length, 1);
      expect(items.first.courseTitle, 'دوره تست');
      expect(items.first.finalPriceInt, 1450000);
    });
  });

  group('checkout', () {
    test('POST checkout → CheckoutResultModel با payment', () async {
      final result = await service.checkout();
      expect(result['success'], isTrue);
      final data = result['data'] as CheckoutResultModel;
      expect(data.orderId, 12);
      expect(data.needsPayment, isTrue);
      expect(data.paymentUrl, 'https://pay.example/5');
      expect(captured.last.method, 'POST');
      expect(captured.last.uri.path, endsWith('/course/orders/checkout/'));
    });
  });

  group('getPayments', () {
    test('مسیر و پارس paginated', () async {
      final result = await service.getPayments();
      expect(result['success'], isTrue);
      final pg = result['data'] as CoursePaginated<PaymentModel>;
      expect(pg.results.length, 2);
      expect(pg.results.first.isSuccessful, isTrue);
      expect(pg.results.last.status, 'failed');
      expect(captured.last.uri.path, endsWith('/course/payments/'));
    });

    test('فیلتر status به query پاس می‌شود', () async {
      await service.getPayments(status: 'successful');
      expect(captured.last.uri.queryParameters['status'], 'successful');
    });
  });

  group('verifyPayment', () {
    test('POST verify با simulate → PaymentModel موفق', () async {
      final result = await service.verifyPayment(
        paymentId: 5,
        gatewayData: const {'simulate': 'success'},
      );
      expect(result['success'], isTrue);
      final payment = result['data'] as PaymentModel;
      expect(payment.isSuccessful, isTrue);
      expect(payment.trackingCode, 'TRK-9');
      expect(captured.last.method, 'POST');
      expect(captured.last.uri.path, endsWith('/course/payments/5/verify/'));
    });
  });

  group('getEnrollments', () {
    test('ردیف با progress (Server-side) پارس می‌شود', () async {
      final result = await service.getEnrollments();
      expect(result['success'], isTrue);
      final pg = result['data'] as CoursePaginated<EnrollmentModel>;
      final row = pg.results.first;
      expect(row.courseTitle, 'دوره تست');
      expect(row.totalItems, 4);
      expect(row.completedItems, 1);
      expect(row.progressPercent, 25.0);
    });
  });

  group('getMyEnrollment', () {
    test('my-enrollment → map با progress merge', () async {
      final result = await service.getMyEnrollment(7);
      expect(result['success'], isTrue);
      final map = result['data'] as Map<String, dynamic>;
      expect(map['progress_percent'], '25.00');
      expect(map['total_items'], 4);
      expect(captured.last.uri.path,
          endsWith('/course/courses/7/my-enrollment/'));
    });
  });

  group('خطاها', () {
    test('404 → success:false', () async {
      final result = await service.getOrder(999);
      expect(result['success'], isFalse);
      expect(result['error'], 'یافت نشد');
    });
  });
}
