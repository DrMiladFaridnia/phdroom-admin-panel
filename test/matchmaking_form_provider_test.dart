// test/matchmaking_form_provider_test.dart
//
// تست‌های جامع MatchmakingFormProvider
// ناوبری، اعتبارسنجی هر مرحله، ارسال فرم

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/matchmaking/providers/matchmaking_form_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// ساخت فرم کامل معتبر برای تست ارسال
MatchmakingFormData fullForm() {
  final d = MatchmakingFormData()
    ..gender = 'male'
    ..firstName = 'علی'
    ..lastName = 'محمدی'
    ..nationalId = '1234567890'
    ..age = 28
    ..city = 'تهران'
    ..phoneNumber = '09123456789'
    ..maritalStatus = 'never_married'
    ..militaryStatus = 'finished'
    ..educationLevel = 'bachelor'
    ..educationField = 'کامپیوتر'
    ..educationStatus = 'graduated'
    ..employmentStatus = 'full_time'
    ..jobTitle = 'برنامه‌نویس'
    ..jobCategory = 'it'
    ..height = 178
    ..weight = 75
    ..skinTone = 'fair'
    ..hairColor = 'black'
    ..eyeColor = 'dark_brown'
    ..religion = 'shia'
    ..religiosityLevel = 'religious'
    ..prayerStatus = 'always'
    ..fastingStatus = 'all_ramadan'
    ..khomsPractice = 'yes'
    ..religiousEvents = 'sometimes'
    ..healthStatus = ['healthy']
    ..fertilityStatus = 'healthy'
    ..majorSurgery = 'no'
    ..sportActivity = 'sometimes'
    ..socialMediaUsage = 'moderate'
    ..travelFrequency = 'once_or_twice_year'
    ..ethnicity = 'fars'
    ..parentStatus = 'both_alive'
    ..familyWealth = 'good'
    ..birthOrder = 'first'
    ..hobbies = ['reading']
    ..genderRoles = 'semi_modern'
    ..idealChildren = 'two'
    ..migrationPlan = 'no'
    ..mahrMinSekkeh = 14
    ..mahrMaxSekkeh = 114
    ..selfIntro = 'توضیح کوتاه'
    ..partnerExpectations = 'انتظارات';
  return d;
}

/// آداپتر تقلبی برای Dio که پاسخ ثابت برمی‌گرداند
class FakeHttpAdapter implements HttpClientAdapter {
  final Map<String, ResponseBody> responsesByPath = {};
  final List<String> requestedPaths = [];
  final List<dynamic> sentBodies = [];
  int failAllWith = 0; // اگر >0 باشد همه با این کد خطا می‌دهند
  String? failAllMessage;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requestedPaths.add(options.path);
    sentBodies.add(options.data);

    if (failAllWith > 0) {
      throw DioException(
        requestOptions: options,
        response: Response(
          requestOptions: options,
          statusCode: failAllWith,
          data: {'message': failAllMessage ?? 'خطا'},
        ),
        type: DioExceptionType.badResponse,
      );
    }

    final body = responsesByPath[options.path];
    if (body == null) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    return body;
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MatchmakingFormProvider - navigation', () {
    test('شروع از اولین گام', () {
      final p = MatchmakingFormProvider();
      expect(p.currentMainStep, 0);
      expect(p.currentSubStep, 0);
      expect(p.isFirstStep, isTrue);
      expect(p.isLastStep, isFalse);
    });

    test('گروه اول فقط یک استپ دارد؛ next به گروه بعد می‌رود', () {
      final p = MatchmakingFormProvider();
      p.nextStep();
      expect(p.currentMainStep, 1);
      expect(p.currentSubStep, 0);
    });

    test('حرکت به استپ بعد در گروه با چند استپ', () {
      final p = MatchmakingFormProvider()..goToStep(1, 0);
      p.nextStep();
      expect(p.currentMainStep, 1);
      expect(p.currentSubStep, 1);
    });

    test('در آخرین استپ، next تغییری ایجاد نمی‌کند', () {
      final p = MatchmakingFormProvider()..goToStep(4, 2);
      expect(p.isLastStep, isTrue);
      p.nextStep();
      expect(p.currentMainStep, 4);
      expect(p.currentSubStep, 2);
    });

    test('حرکت به استپ قبلی', () {
      final p = MatchmakingFormProvider()..goToStep(1, 1);
      p.previousStep();
      expect(p.currentMainStep, 1);
      expect(p.currentSubStep, 0);
    });

    test('حرکت به استپ قبلی از گروه قبل', () {
      final p = MatchmakingFormProvider()..goToStep(1, 0);
      p.previousStep();
      expect(p.currentMainStep, 0);
      expect(p.currentSubStep, 0);
    });

    test('goToMainStep نامعتبر بی‌اثر است', () {
      final p = MatchmakingFormProvider();
      p.goToMainStep(99);
      expect(p.currentMainStep, 0);
    });

    test('goToStep نامعتبر بی‌اثر است', () {
      final p = MatchmakingFormProvider();
      p.goToStep(4, 99);
      expect(p.currentSubStep, 0);
    });
  });

  group('MatchmakingFormProvider - validation per step', () {
    MatchmakingFormProvider providerWith(MatchmakingFormData d) {
      final p = MatchmakingFormProvider();
      p.updateFormData(d);
      p.clearError();
      return p;
    }

    test('استپ مشخصات فردی با فرم خالی نامعتبر است', () {
      final p = providerWith(MatchmakingFormData());
      expect(p.validateCurrentStep(), isFalse);
      expect(p.errorMessage, isNotNull);
    });

    test('استپ مشخصات فردی با فرم کامل معتبر است', () {
      final d = MatchmakingFormData()
        ..gender = 'male'
        ..firstName = 'علی'
        ..lastName = 'محمدی'
        ..nationalId = '1234567890'
        ..city = 'تهران'
        ..phoneNumber = '09123456789'
        ..maritalStatus = 'never_married'
        ..age = 28
        ..militaryStatus = 'finished';
      final p = providerWith(d);
      expect(p.validateCurrentStep(), isTrue);
    });

    test('برای خانم وضعیت سربازی لازم نیست', () {
      final d = MatchmakingFormData()
        ..gender = 'female'
        ..firstName = 'مریم'
        ..lastName = 'احمدی'
        ..nationalId = '1234567891'
        ..city = 'شیراز'
        ..phoneNumber = '09123456788'
        ..maritalStatus = 'never_married'
        ..age = 26;
      final p = providerWith(d);
      expect(p.validateCurrentStep(), isTrue);
    });

    test('استپ تحصیلات: رشته خالی نامعتبر', () {
      final d = MatchmakingFormData()
        ..educationLevel = 'bachelor'
        ..educationStatus = 'graduated';
      final p = providerWith(d)..goToStep(1, 0);
      expect(p.validateCurrentStep(), isFalse);
    });

    test('استپ تحصیلات کامل معتبر', () {
      final d = MatchmakingFormData()
        ..educationLevel = 'bachelor'
        ..educationField = 'کامپیوتر'
        ..educationStatus = 'graduated';
      final p = providerWith(d)..goToStep(1, 0);
      expect(p.validateCurrentStep(), isTrue);
    });

    test('استپ اشتغال: بیکار بدون عنوان شغل معتبر است', () {
      final d = MatchmakingFormData()..employmentStatus = 'unemployed';
      final p = providerWith(d)..goToStep(1, 1);
      expect(p.validateCurrentStep(), isTrue);
    });

    test('استپ اشتغال: شاغل بدون عنوان شغل نامعتبر است', () {
      final d = MatchmakingFormData()..employmentStatus = 'full_time';
      final p = providerWith(d)..goToStep(1, 1);
      expect(p.validateCurrentStep(), isFalse);
    });

    test('استپ ظاهر: بدون قد نامعتبر', () {
      final d = MatchmakingFormData()
        ..weight = 75
        ..skinTone = 'fair'
        ..hairColor = 'black'
        ..eyeColor = 'dark_brown';
      final p = providerWith(d)..goToStep(2, 0);
      expect(p.validateCurrentStep(), isFalse);
    });

    test('استپ سلامت کامل معتبر', () {
      final d = MatchmakingFormData()
        ..healthStatus = ['healthy']
        ..fertilityStatus = 'healthy'
        ..majorSurgery = 'no'
        ..sportActivity = 'sometimes'
        ..socialMediaUsage = 'moderate'
        ..travelFrequency = 'once_or_twice_year';
      final p = providerWith(d)..goToStep(2, 2);
      expect(p.validateCurrentStep(), isTrue);
    });

    test('استپ سرگرمی: بدون انتخاب نامعتبر', () {
      final p = providerWith(MatchmakingFormData())..goToStep(3, 2);
      expect(p.validateCurrentStep(), isFalse);
    });

    test('استپ سایر: بدون مهریه نامعتبر', () {
      final p = providerWith(MatchmakingFormData())..goToStep(3, 3);
      expect(p.validateCurrentStep(), isFalse);
    });
  });

  group('MatchmakingFormProvider - canGoNext', () {
    test('فرم خالی اجازه ادامه نمی‌دهد', () {
      final p = MatchmakingFormProvider();
      expect(p.canGoNext, isFalse);
    });

    test('فرم مشخصات کامل اجازه ادامه می‌دهد', () {
      final p = MatchmakingFormProvider();
      p.updateFormData(MatchmakingFormData()
        ..gender = 'male'
        ..firstName = 'علی'
        ..lastName = 'محمدی'
        ..nationalId = '1234567890'
        ..city = 'تهران'
        ..phoneNumber = '09123456789'
        ..maritalStatus = 'never_married'
        ..age = 28
        ..militaryStatus = 'finished');
      expect(p.canGoNext, isTrue);
    });
  });

  group('MatchmakingFormProvider - hydrateFromMePayload', () {
    test('استان و شهر و جنسیت از پروفایل سرور پر می‌شوند', () {
      final p = MatchmakingFormProvider();
      p.hydrateFromMePayload({
        'gender': 'female',
        'first_name': 'مریم',
        'last_name': 'احمدی',
        'profile': {
          'province': 'فارس',
          'city': 'شیراز',
          'father_name': 'علی',
          'marital_status': 'neverMarried',
        },
      });
      expect(p.formData.gender, 'female');
      expect(p.formData.firstName, 'مریم');
      expect(p.formData.province, 'فارس');
      expect(p.formData.city, 'شیراز');
      expect(p.formData.fatherName, 'علی');
    });

    test('رشته None از سرور به‌عنوان خالی نادیده گرفته می‌شود', () {
      final p = MatchmakingFormProvider();
      p.updateFormData(MatchmakingFormData()..city = 'تهران');
      p.hydrateFromMePayload({
        'profile': {'province': 'None', 'city': 'None'},
      });
      expect(p.formData.city, 'تهران');
      expect(p.formData.province, isNull);
    });

    test('پیش‌نویس محلی با hydrate بازنویسی نمی‌شود', () {
      final p = MatchmakingFormProvider();
      p.updateFormData(MatchmakingFormData()
        ..city = 'شیراز'
        ..province = 'فارس');
      p.hydrateFromMePayload({
        'profile': {'province': 'تهران', 'city': 'تهران'},
      });
      expect(p.formData.city, 'شیراز');
      expect(p.formData.province, 'فارس');
    });
  });

  group('MatchmakingFormProvider - submitForm', () {
    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      final adapter = FakeHttpAdapter();
      ApiClient().dio.httpClientAdapter = adapter;
      adapter.responsesByPath['/customers/me/'] = ResponseBody.fromString(
        '{"success": true}',
        200,
        headers: {'content-type': ['application/json']},
      );
      adapter.responsesByPath['/customers/profile/'] = ResponseBody.fromString(
        '{"success": true}',
        200,
        headers: {'content-type': ['application/json']},
      );
      adapter.responsesByPath['/customers/priority/'] = ResponseBody.fromString(
        '{"success": true}',
        200,
        headers: {'content-type': ['application/json']},
      );
    });

    test('فرم ناقص اجازه ارسال نمی‌دهد', () async {
      final p = MatchmakingFormProvider();
      p.updateFormData(MatchmakingFormData());
      final ok = await p.submitForm();
      expect(ok, isFalse);
      expect(p.errorMessage, isNotNull);
      expect(p.isSubmitting, isFalse);
    });

    test('ارسال فرم کامل موفق است', () async {
      final p = MatchmakingFormProvider();
      p.updateFormData(fullForm());
      final ok = await p.submitForm();
      expect(ok, isTrue);
      expect(p.errorMessage, isNull);
    });

    test('خطای سرور پروفایل، فرم شکست می‌خورد', () async {
      final adapter = ApiClient().dio.httpClientAdapter as FakeHttpAdapter;
      adapter.responsesByPath['/customers/profile/'] = ResponseBody.fromString(
        '{"success": false, "errors": {"city": "لطفاً شهر را وارد کنید"}}',
        200,
        headers: {'content-type': ['application/json']},
      );
      final p = MatchmakingFormProvider();
      p.updateFormData(fullForm());
      final ok = await p.submitForm();
      expect(ok, isFalse);
      expect(p.errorMessage, contains('شهر'));
    });

    test('بازگشت خطای ارتباط با سرور (شبکه قطع)', () async {
      final adapter = ApiClient().dio.httpClientAdapter as FakeHttpAdapter;
      adapter.responsesByPath.clear();
      final p = MatchmakingFormProvider();
      p.updateFormData(fullForm());
      final ok = await p.submitForm();
      expect(ok, isFalse);
      expect(p.errorMessage, isNotNull);
    });

    test('بازگشت 400 از سرور، خطای سرور نمایش داده می‌شود', () async {
      final adapter = ApiClient().dio.httpClientAdapter as FakeHttpAdapter;
      adapter.failAllWith = 400;
      adapter.failAllMessage = 'درخواست نامعتبر است';
      final p = MatchmakingFormProvider();
      p.updateFormData(fullForm());
      final ok = await p.submitForm();
      expect(ok, isFalse);
      expect(p.errorMessage, contains('درخواست نامعتبر'));
    });
  });

  group('MatchmakingFormProvider - reset', () {
    test('resetForm فرم را پاک می‌کند', () {
      final p = MatchmakingFormProvider();
      p.updateFormData(fullForm());
      p.setError('خطا');
      p.resetForm();
      expect(p.formData.isComplete, isFalse);
      expect(p.currentMainStep, 0);
      expect(p.errorMessage, isNull);
      expect(p.isSubmitting, isFalse);
    });
  });
}
