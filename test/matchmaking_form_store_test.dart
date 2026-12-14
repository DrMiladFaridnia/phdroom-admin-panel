// test/matchmaking_form_store_test.dart
//
// تست‌های ذخیره‌سازی موقت فرم (MatchmakingFormStore)
// سیو/بازیابی/پاک کردن پیش‌نویس در SharedPreferences

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_form_model.dart';
import 'package:smart_admin_app/shared/matchmaking/services/matchmaking_form_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MatchmakingFormStore', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('ذخیره و بازیابی کامل پیش‌نویس', () async {
      final d = MatchmakingFormData()
        ..gender = 'female'
        ..firstName = 'مریم'
        ..lastName = 'احمدی'
        ..city = 'شیراز'
        ..height = 165
        ..menDress = ['formal']
        ..hobbies = ['reading', 'cinema']
        ..priorityNumberValues['income'] = 30
        ..priorityImportances['age_diff'] = 'important';

      await MatchmakingFormStore.save('u1', d);
      final loaded = await MatchmakingFormStore.load('u1');

      expect(loaded, isNotNull);
      expect(loaded!.gender, 'female');
      expect(loaded.firstName, 'مریم');
      expect(loaded.lastName, 'احمدی');
      expect(loaded.city, 'شیراز');
      expect(loaded.height, 165);
      expect(loaded.menDress, ['formal']);
      expect(loaded.hobbies, ['reading', 'cinema']);
      expect(loaded.priorityNumberValues['income'], 30);
      expect(loaded.priorityImportances['age_diff'], 'important');
    });

    test('بازیابی وقتی پیش‌نویسی نیست → null', () async {
      final loaded = await MatchmakingFormStore.load('u1');
      expect(loaded, isNull);
    });

    test('بازیابی وقتی پیش‌نویس رشته خالی است → null', () async {
      SharedPreferences.setMockInitialValues({
        'matchmaking_form_draft__u1': '',
      });
      final loaded = await MatchmakingFormStore.load('u1');
      expect(loaded, isNull);
    });

    test('پاک کردن پیش‌نویس بعد از ثبت موفق', () async {
      await MatchmakingFormStore.save(
        'u1',
        MatchmakingFormData()..city = 'تهران',
      );
      await MatchmakingFormStore.saveStep('u1', 4);
      expect(await MatchmakingFormStore.load('u1'), isNotNull);

      await MatchmakingFormStore.clear('u1');
      expect(await MatchmakingFormStore.load('u1'), isNull);
      expect(await MatchmakingFormStore.loadStep('u1'), 0);
    });

    test('پیش‌نویس یک کاربر برای کاربر دیگر برنمی‌گردد', () async {
      await MatchmakingFormStore.save(
        'u1',
        MatchmakingFormData()..firstName = 'علی',
      );
      await MatchmakingFormStore.saveStep('u1', 6);

      expect(await MatchmakingFormStore.load('u2'), isNull);
      expect(await MatchmakingFormStore.loadStep('u2'), 0);

      final own = await MatchmakingFormStore.load('u1');
      expect(own!.firstName, 'علی');
      expect(await MatchmakingFormStore.loadStep('u1'), 6);
    });

    test('پیش‌نویس قدیمی بدون صاحب خوانده نمی‌شود و پاک می‌شود', () async {
      SharedPreferences.setMockInitialValues({
        'matchmaking_form_draft': jsonEncode({'firstName': 'نفر قبلی', 'city': 'شیراز'}),
        'matchmaking_form_last_step': 5,
      });

      expect(await MatchmakingFormStore.load('u2'), isNull);
      expect(await MatchmakingFormStore.loadStep('u2'), 0);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('matchmaking_form_draft'), isNull);
      expect(prefs.getInt('matchmaking_form_last_step'), isNull);
    });

    test('JSON ناقص/خراب → null (بدون کرش)', () async {
      SharedPreferences.setMockInitialValues({
        'matchmaking_form_draft__u1': '{not valid json',
      });
      final loaded = await MatchmakingFormStore.load('u1');
      expect(loaded, isNull);
    });

    test('JSON با نوع نادرست (لیست به‌جای map) → null', () async {
      SharedPreferences.setMockInitialValues({
        'matchmaking_form_draft__u1': jsonEncode([1, 2, 3]),
      });
      final loaded = await MatchmakingFormStore.load('u1');
      expect(loaded, isNull);
    });

    test('ذخیره و بازیابی استپ آخر', () async {
      await MatchmakingFormStore.saveStep('u1', 3);
      expect(await MatchmakingFormStore.loadStep('u1'), 3);
    });

    test('استپ آخر پیش‌فرض صفر است', () async {
      expect(await MatchmakingFormStore.loadStep('u1'), 0);
    });

    test('شناسه خالی چیزی ذخیره یا بازیابی نمی‌کند', () async {
      await MatchmakingFormStore.save('', MatchmakingFormData()..city = 'تهران');
      await MatchmakingFormStore.saveStep('', 2);
      expect(await MatchmakingFormStore.load(''), isNull);
      expect(await MatchmakingFormStore.loadStep(''), 0);
    });

    test('چرخه کامل: سیو → بارگذاری → ویرایش → سیو دوباره', () async {
      await MatchmakingFormStore.save('u1', MatchmakingFormData()..city = 'تهران');
      final draft = await MatchmakingFormStore.load('u1');
      draft!.city = 'مشهد';
      draft.height = 180;
      await MatchmakingFormStore.save('u1', draft);

      final reloaded = await MatchmakingFormStore.load('u1');
      expect(reloaded!.city, 'مشهد');
      expect(reloaded.height, 180);
    });
  });
}
