// test/matchmaking_form_model_test.dart
//
// تست‌های مدل فرم همسر‌یابی (MatchmakingFormData)
// تبدیل به JSON، نرمال‌سازی مقادیر، کامل بودن فرم، اولویت‌ها

import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';

MatchmakingFormData _validData() {
  final d = MatchmakingFormData()
    ..gender = 'male'
    ..firstName = 'علی'
    ..lastName = 'محمدی'
    ..nationalId = '1234567890'
    ..city = 'تهران'
    ..phoneNumber = '09123456789'
    ..maritalStatus = 'never_married'
    ..age = 28
    ..height = 178
    ..weight = 75
    ..educationLevel = 'bachelor'
    ..employmentStatus = 'full_time';
  return d;
}

void main() {
  group('MatchmakingFormData.profileToJson', () {
    test('مقادیر معتبر بدون تغییر در JSON ذخیره می‌شوند', () {
      final json = _validData().profileToJson();
      expect(json['city'], 'تهران');
      expect(json['height'], 178);
      expect(json['weight'], 75);
      expect(json['marital_status'], 'never_married');
    });

    test('رشته خالی/تهی → "None"', () {
      final d = MatchmakingFormData()..city = '';
      final json = d.profileToJson();
      expect(json['city'], 'None');
      expect(json['province'], 'None');
    });

    test('عدد null یا صفر/منفی → -1', () {
      final d = MatchmakingFormData();
      final json = d.profileToJson();
      expect(json['height'], -1);
      expect(json['weight'], -1);
      expect(json['mahr_min_sekkeh'], -1);
    });

    test('لیست‌ها به همان شکل نگه داشته می‌شوند', () {
      final d = MatchmakingFormData()
        ..menDress = ['formal', 'casual']
        ..healthStatus = ['healthy']
        ..hobbies = ['reading']
        ..substanceUse = [];
      final json = d.profileToJson();
      expect(json['men_dress'], ['formal', 'casual']);
      expect(json['health_status'], ['healthy']);
      expect(json['hobbies'], ['reading']);
      expect(json['substance_use'], []);
    });

    test('extraData شامل مقادیر «سایر» می‌شود', () {
      final d = MatchmakingFormData()
        ..hobbyOther = 'کوهنوردی'
        ..jobCategory = 'other'
        ..jobTitle = 'مشاور'
        ..politicalOrientation = 'other'
        ..politicalOrientationOther = 'مستقل'
        ..ethnicity = 'other'
        ..ethnicityOther = 'بلوچ'
        ..religion = 'otherReligion'
        ..religionOther = 'دراویش';
      final json = d.profileToJson();
      final extra = json['extra_data'] as Map<String, dynamic>;
      expect(extra['hobby_other'], 'کوهنوردی');
      expect(extra['job_category_other'], 'مشاور');
      expect(extra['political_orientation_other'], 'مستقل');
      expect(extra['ethnicity_other'], 'بلوچ');
      expect(extra['religion_other'], 'دراویش');
    });

    test('extraData «سایر» بدون توضیح، مقدار None می‌گیرد', () {
      final d = MatchmakingFormData()..jobCategory = 'other';
      final json = d.profileToJson();
      final extra = json['extra_data'] as Map<String, dynamic>;
      expect(extra['job_category_other'], 'None');
    });

    test('extraData «سایر» برای غیر از other اضافه نمی‌شود', () {
      final d = MatchmakingFormData()..jobCategory = 'it';
      final json = d.profileToJson();
      final extra = json['extra_data'] as Map<String, dynamic>;
      expect(extra.containsKey('job_category_other'), isFalse);
    });
  });

  group('MatchmakingFormData.priorityToJson', () {
    test('فیلد درآمد به income_min تبدیل می‌شود', () {
      final d = MatchmakingFormData()
        ..priorityNumberValues['income'] = 50;
      final json = d.priorityToJson();
      expect(json['income_min'], 50);
    });

    test('اهمیت‌ها با پسوند _importance ارسال می‌شوند', () {
      final d = MatchmakingFormData()
        ..priorityImportances['age_diff'] = 'important';
      final json = d.priorityToJson();
      expect(json['age_diff_importance'], 'important');
    });

    test('اهمیت خالی → no_matter', () {
      final d = MatchmakingFormData()
        ..priorityImportances['age_diff'] = 'None';
      final json = d.priorityToJson();
      expect(json['age_diff_importance'], 'no_matter');
    });

    test('مقادیر چندگانه/تکی/عددی درست ارسال می‌شوند', () {
      final d = MatchmakingFormData()
        ..priorityMultiValues['spouse_history'] = [
          'spouse_history_never_married',
          'no_matter',
        ]
        ..prioritySingleValues['education_min'] = 'education_min_bachelor'
        ..priorityNumberValues['height_min'] = 165
        ..priorityNumberValues['height_max'] = 185;
      final json = d.priorityToJson();
      expect(json['spouse_history'],
          ['spouse_history_never_married', 'no_matter']);
      expect(json['education_min'], 'education_min_bachelor');
      expect(json['height_min'], 165);
      expect(json['height_max'], 185);
    });

    test('مقدار تکی None به عنوان None ارسال می‌شود', () {
      final d = MatchmakingFormData()
        ..prioritySingleValues['education_min'] = 'None';
      final json = d.priorityToJson();
      expect(json['education_min'], 'None');
    });
  });

  group('MatchmakingFormData.isComplete', () {
    test('فرم خالی ناقص است', () {
      expect(MatchmakingFormData().isComplete, isFalse);
    });

    test('بدون قد ناقص است', () {
      final d = _validData()..height = null;
      expect(d.isComplete, isFalse);
    });

    test('بدون وضعیت تأهل ناقص است', () {
      final d = _validData()..maritalStatus = null;
      expect(d.isComplete, isFalse);
    });

    test('بدون شهر ناقص است', () {
      final d = _validData()..city = null;
      expect(d.isComplete, isFalse);
    });

    test('با تمام فیلدهای اجباری کامل است', () {
      expect(_validData().isComplete, isTrue);
    });
  });

  group('MatchmakingFormData.isPriorityAnswered', () {
    test('فیلد چندگزینه‌ای خالی → false', () {
      final d = MatchmakingFormData();
      expect(d.isPriorityAnswered('spouse_history'), isFalse);
    });

    test('فیلد چندگزینه‌ای پر → true', () {
      final d = MatchmakingFormData()
        ..priorityMultiValues['spouse_history'] = ['spouse_history_never_married'];
      expect(d.isPriorityAnswered('spouse_history'), isTrue);
    });

    test('فیلد تکی None → false', () {
      final d = MatchmakingFormData()
        ..prioritySingleValues['education_min'] = 'None';
      expect(d.isPriorityAnswered('education_min'), isFalse);
    });

    test('فیلد تکی پر → true', () {
      final d = MatchmakingFormData()
        ..prioritySingleValues['education_min'] = 'education_min_bachelor';
      expect(d.isPriorityAnswered('education_min'), isTrue);
    });

    test('فیلد عددی -1 → false', () {
      final d = MatchmakingFormData()
        ..priorityNumberValues['income'] = -1;
      expect(d.isPriorityAnswered('income'), isFalse);
    });

    test('فیلد عددی معتبر → true', () {
      final d = MatchmakingFormData()
        ..priorityNumberValues['income'] = 50;
      expect(d.isPriorityAnswered('income'), isTrue);
    });
  });
}
