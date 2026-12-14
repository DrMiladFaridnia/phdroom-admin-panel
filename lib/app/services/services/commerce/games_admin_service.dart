// ادمین بازی‌ها: تعریف، اسلات، بازی‌ها، کاتالوگ جایزه، گراف جریان.

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class GamesAdminService extends CommerceBaseService {
  static const _games = 'api/v1/games/admin/';
  static const _rewards = 'api/v1/rewards/admin/';
  static const _overview = 'api/v1/gamification/admin/overview/';

  Future<GamificationOverviewModel> overview() async {
    try {
      final r = await dio.get(_overview);
      return GamificationOverviewModel.fromJson(
        unwrap(r) as Map<String, dynamic>,
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<Paged<GameModel>> listGames({int page = 1, String? gameType}) async {
    try {
      final r = await dio.get(_games, queryParameters: {
        'page': page,
        if (gameType != null && gameType.isNotEmpty) 'game_type': gameType,
      });
      return Paged.fromJson(r.data, GameModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  /// همه بازی‌ها (برای انتخاب اسلات بدون gid).
  Future<List<GameModel>> listAllGames({String? gameType}) async {
    try {
      final r = await dio.get(_games, queryParameters: {
        'page': 'all',
        if (gameType != null && gameType.isNotEmpty) 'game_type': gameType,
      });
      final raw = unwrap(r);
      if (raw is List) {
        return raw
            .whereType<Map<String, dynamic>>()
            .map(GameModel.fromJson)
            .toList();
      }
      return Paged.fromJson(r.data, GameModel.fromJson).results;
    } catch (e) {
      fail(e);
    }
  }

  Future<GameModel> detail(int id) async {
    try {
      final r = await dio.get('$_games$id/');
      return GameModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<GameModel> create(Map<String, dynamic> payload) async {
    try {
      final r = await dio.post(_games, data: payload);
      return GameModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<GameModel> update(int id, Map<String, dynamic> payload) async {
    try {
      final r = await dio.patch('$_games$id/', data: payload);
      return GameModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<void> deactivate(int id) async {
    try {
      await dio.delete('$_games$id/');
    } catch (e) {
      fail(e);
    }
  }

  Future<List<GamePrizeSlotModel>> listSlots(int gameId) async {
    try {
      final r = await dio.get('$_games$gameId/slots/');
      final data = unwrap(r);
      if (data is! List) return const [];
      return data
          .whereType<Map<String, dynamic>>()
          .map(GamePrizeSlotModel.fromJson)
          .toList();
    } catch (e) {
      fail(e);
    }
  }

  Future<GamePrizeSlotModel> createSlot(
    int gameId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final r = await dio.post('$_games$gameId/slots/', data: payload);
      return GamePrizeSlotModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<GamePrizeSlotModel> updateSlot(
    int gameId,
    int slotId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final r = await dio.patch('$_games$gameId/slots/$slotId/', data: payload);
      return GamePrizeSlotModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<void> deactivateSlot(int gameId, int slotId) async {
    try {
      await dio.delete('$_games$gameId/slots/$slotId/');
    } catch (e) {
      fail(e);
    }
  }

  Future<Paged<GamePlayLogModel>> listPlays(int gameId, {int page = 1}) async {
    try {
      final r = await dio.get('$_games$gameId/plays/', queryParameters: {
        'page': page,
      });
      return Paged.fromJson(r.data, GamePlayLogModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<Paged<RewardDefinitionModel>> listRewards({
    int page = 1,
    String? rewardType,
  }) async {
    try {
      final r = await dio.get(_rewards, queryParameters: {
        'page': page,
        if (rewardType != null && rewardType.isNotEmpty) 'reward_type': rewardType,
      });
      return Paged.fromJson(r.data, RewardDefinitionModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<RewardDefinitionModel> createReward(Map<String, dynamic> payload) async {
    try {
      final r = await dio.post(_rewards, data: payload);
      return RewardDefinitionModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<RewardDefinitionModel> updateReward(
    int id,
    Map<String, dynamic> payload,
  ) async {
    try {
      final r = await dio.patch('$_rewards$id/', data: payload);
      return RewardDefinitionModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<CampaignFlowModel> flow(int campaignId) async {
    try {
      final r = await dio.get('api/v1/campaigns/admin/$campaignId/flow/');
      return CampaignFlowModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<CampaignFlowModel> saveFlow(
    int campaignId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final r = await dio.put(
        'api/v1/campaigns/admin/$campaignId/flow/',
        data: payload,
      );
      return CampaignFlowModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }
}
