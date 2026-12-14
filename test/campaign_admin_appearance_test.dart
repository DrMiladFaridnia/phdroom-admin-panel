// test/campaign_admin_appearance_test.dart
//
// قرارداد «ظاهر، ویترین، بنر و مرحلهٔ چالش» در سمت ادمین:
// کلیدهای ارسالی باید همان شکل `campaigns/display.py` و
// `StageWriteSerializer` بک‌اند باشد؛ مسیرها هم دقیقاً همان routeهای ثبت‌شده.

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/campaigns_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/wheels_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/campaign_appearance_form.dart';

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
      await requestStream.fold<List<int>>(<int>[], (a, c) => a..addAll(c));
    }
    return handler(options);
  }
}

ResponseBody _ok(Object data) => ResponseBody.fromString(
  jsonEncode({'success': true, 'status_code': 200, 'message': 'ok', 'data': data}),
  200,
  headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
);

/// پاسخ هر مسیر را از بدنهٔ درخواست می‌سازد تا سرویس‌ها مدل برگشتی را
/// بتوانند باز کنند.
ResponseBody _route(RequestOptions o) {
  final p = o.path;
  if (p.contains('/stages/')) {
    return _ok({
      'id': 41,
      'campaign': 7,
      'order': 1,
      'title': 'اولین خرید',
      'mission_type': 'FIRST_PURCHASE',
      'target_value': 1,
      'reward_kind': 'DISCOUNT_COUPON',
      'reward_value': 10,
    });
  }
  if (p.startsWith('api/v1/wheels/')) {
    return _ok({'id': 3, 'title': 'گردونه'});
  }
  return _ok({'id': 7, 'code': 'C-7', 'title': 'کمپین'});
}

const _fullConfig = {
  'color': '#0A8BC2',
  'badge': {'text': 'ویژه', 'icon': 'crown'},
  'cta': {
    'label': 'همین حالا',
    'target': 'wheel',
    'url': '',
  },
  'hero_heading': 'جشن پاییزه',
  'hero_caption': 'تا پایان مهر',
  'cta_note': 'سهمیه محدود',
  'share_text': 'با دوستت سهیم شو',
  'share_enabled': true,
};

void main() {
  final captured = <RequestOptions>[];

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    captured.clear();
    ApiClient().dio.httpClientAdapter = _FakeAdapter((o) async {
      captured.add(o);
      return _route(o);
    });
  });

  group('display_config contract', () {
    test('toConfig produces the exact nested shape the backend cleans', () {
      const cfg = CampaignDisplayConfig(
        color: '#0A8BC2',
        badgeText: 'ویژه',
        badgeIcon: 'crown',
        ctaLabel: 'همین حالا',
        ctaTarget: CampaignDisplayConfig.ctaTargetWheel,
        heroHeading: 'جشن پاییزه',
        heroCaption: 'تا پایان مهر',
        ctaNote: 'سهمیه محدود',
        shareText: 'با دوستت سهیم شو',
        shareEnabled: true,
      );
      expect(cfg.toConfig(), _fullConfig);
    });

    test('fromConfig reads the serializer payload back without loss', () {
      final back = CampaignDisplayConfig.fromConfig(
        Map<String, dynamic>.from(_fullConfig),
      ).toConfig();
      expect(back, _fullConfig);
    });

    test('an empty payload falls back to the campaign CTA target', () {
      final cfg = CampaignDisplayConfig.fromConfig(const {});
      expect(cfg.ctaTarget, CampaignDisplayConfig.ctaTargetCampaign);
      expect(cfg.shareEnabled, isFalse);
      expect(cfg.color, isEmpty);
    });

    test('validator rejects exactly what clean_display_config rejects', () {
      const base = CampaignDisplayConfig(
        color: '#0A8BC2',
        ctaTarget: CampaignDisplayConfig.ctaTargetCampaign,
      );
      expect(validateDisplayConfig(base), isNull);
      expect(
        validateDisplayConfig(
          const CampaignDisplayConfig(color: 'blue'),
        ),
        isNotNull,
      );
      expect(
        validateDisplayConfig(const CampaignDisplayConfig(badgeIcon: 'nope')),
        isNotNull,
      );
      expect(
        validateDisplayConfig(
          const CampaignDisplayConfig(
            ctaTarget: CampaignDisplayConfig.ctaTargetExternal,
            ctaUrl: 'ftp://x',
          ),
        ),
        isNotNull,
      );
      expect(
        validateDisplayConfig(
          CampaignDisplayConfig(heroHeading: 'ح' * 61),
        ),
        isNotNull,
      );
      expect(
        validateDisplayConfig(
          const CampaignDisplayConfig(shareEnabled: true, shareText: ''),
        ),
        isNotNull,
      );
    });
  });

  group('banner rules', () {
    test('client mirrors the backend limits so the page never breaks', () {
      expect(kBannersMaxBytes, 3 * 1024 * 1024);
      expect(kBannerMinWidth, 750);
      expect(kBannerMinRatio, 1.6);
      expect(kBannerMaxRatio, 4.2);
      expect(kBannerExtensions, containsAll(['jpg', 'png', 'webp']));
    });
  });

  group('challenge stage payload', () {
    test('wheel chance carries no value, coupon keeps its percent', () {
      const chance = ChallengeStageModel(
        id: 0,
        order: 2,
        title: 'چرخش',
        missionType: 'WHEEL_SPIN',
        targetValue: 3,
        rewardKind: 'WHEEL_CHANCE',
      );
      expect(chance.toPayload(), {
        'order': 2,
        'title': 'چرخش',
        'description': '',
        'mission_type': 'WHEEL_SPIN',
        'target_value': 3,
        'reward_kind': 'WHEEL_CHANCE',
        'reward_value': null,
      });

      const coupon = ChallengeStageModel(
        id: 0,
        order: 1,
        title: 'خرید',
        rewardKind: 'DISCOUNT_COUPON',
        rewardValue: 15,
      );
      expect(coupon.toPayload()['reward_value'], 15);
    });
  });

  group('admin endpoints', () {
    test('stage CRUD uses the campaign-scoped stage routes', () async {
      await CampaignsAdminService().listStages(7);
      await CampaignsAdminService().createStage(7, {'order': 1, 'title': 'x'});
      await CampaignsAdminService().updateStage(7, 41, {'order': 2});
      await CampaignsAdminService().deleteStage(7, 41);
      expect(
        captured.map((o) => '${o.method} ${o.path}'),
        [
          'GET api/v1/campaigns/admin/7/stages/',
          'POST api/v1/campaigns/admin/7/stages/',
          'PATCH api/v1/campaigns/admin/7/stages/41/',
          'DELETE api/v1/campaigns/admin/7/stages/41/',
        ],
      );
    });

    test('listStages parses the enveloped rows', () async {
      final rows = await CampaignsAdminService().listStages(7);
      expect(rows.single.id, 41);
      expect(rows.single.missionType, 'FIRST_PURCHASE');
      expect(rows.single.rewardValue, 10);
    });

    test('banner uploads are multipart on both campaign and wheel routes',
        () async {
      await CampaignsAdminService()
          .uploadBanner(
            7,
            bytes: const [1, 2, 3],
            filename: 'a.png',
          );
      await WheelsAdminService()
          .uploadBanner(
            3,
            bytes: const [1, 2, 3],
            filename: 'b.jpg',
          );
      final campaign = captured.first;
      final wheel = captured.last;
      expect(campaign.path, 'api/v1/campaigns/admin/7/banner/');
      expect(wheel.path, 'api/v1/wheels/admin/3/banner/');
      for (final o in [campaign, wheel]) {
        final data = o.data as FormData;
        expect(data.files.map((f) => f.key), contains('banner_image'));
      }
    });
  });

  group('wheel and campaign models read the new fields', () {
    test('wheel falls back to list-visible and keeps its own display', () {
      final w = WheelModel.fromJson(const {
        'id': 3,
        'title': 'گردونه',
        'display_config': _fullConfig,
        'banner_image': '/media/banner.png',
        'rules': ['هر نفر یک چرخش'],
        'is_featured': true,
        'showcase_order': 4,
      });
      expect(w.display.ctaTarget, 'wheel');
      expect(w.bannerImage, '/media/banner.png');
      expect(w.rules, ['هر نفر یک چرخش']);
      expect(w.showInList, isTrue);
      expect(w.isFeatured, isTrue);
      expect(w.showcaseOrder, 4);
    });

    test('campaign keeps showcase flags when the backend omits them', () {
      final c = CampaignModel.fromJson(const {'id': 7, 'code': 'C-7'});
      expect(c.showInList, isTrue);
      expect(c.isFeatured, isFalse);
      expect(c.showcaseOrder, 0);
      expect(c.display.color, isEmpty);
    });
  });
}
