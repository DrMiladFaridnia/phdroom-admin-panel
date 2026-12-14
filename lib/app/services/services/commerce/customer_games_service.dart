// سرویس مشتری بازی‌ها: فهرست، بازی، صفحه تاس، جریان، لیدربورد، جایزه روزانه.
// نتیجه بازی فقط از بک‌اند می‌آید.

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

class CustomerGamesService extends CommerceBaseService {
  static const _base = 'api/v1/';

  Future<List<GameModel>> active({String? gameType}) async {
    try {
      final r = await dio.get('${_base}games/active/', queryParameters: {
        if (gameType != null && gameType.isNotEmpty) 'game_type': gameType,
      });
      final data = unwrap(r);
      if (data is! List) return const [];
      return data
          .whereType<Map<String, dynamic>>()
          .map(GameModel.fromJson)
          .toList();
    } catch (e) {
      fail(e);
    }
  }

  Future<GameModel> detail(int id) async {
    try {
      final r = await dio.get('${_base}games/$id/');
      return GameModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<GameRemainingModel> remaining(int id) async {
    try {
      final r = await dio.get('${_base}games/$id/remaining/');
      final data = unwrap(r);
      return GameRemainingModel.fromJson(
        data is Map<String, dynamic> ? data : null,
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<GamePlayResultModel> play({
    required int gameId,
    required String idempotencyKey,
    String? deviceIdentifier,
    Map<String, dynamic>? action,
  }) async {
    try {
      final r = await dio.post('${_base}games/$gameId/play/', data: {
        'idempotency_key': idempotencyKey,
        if (deviceIdentifier != null && deviceIdentifier.isNotEmpty)
          'device_identifier': deviceIdentifier,
        if (action != null && action.isNotEmpty) 'action': action,
      });
      return GamePlayResultModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<BoardStateModel> board(int id) async {
    try {
      final r = await dio.get('${_base}games/$id/board/');
      final data = unwrap(r);
      return BoardStateModel.fromJson(
        data is Map<String, dynamic> ? data : null,
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<List<GamePlayLogModel>> myPlays() async {
    try {
      final r = await dio.get('${_base}games/plays/my/');
      final data = unwrap(r);
      if (data is! List) return const [];
      return data
          .whereType<Map<String, dynamic>>()
          .map(GamePlayLogModel.fromJson)
          .toList();
    } catch (e) {
      fail(e);
    }
  }

  Future<FlowStateModel> flowState(int campaignId) async {
    try {
      final r = await dio.get('${_base}campaigns/$campaignId/flow/');
      final data = unwrap(r);
      return FlowStateModel.fromJson(
        data is Map<String, dynamic> ? data : null,
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<FlowStateModel> advanceFlow(
    int campaignId, {
    String action = 'next',
    Map<String, dynamic>? payload,
  }) async {
    try {
      final r = await dio.post('${_base}campaigns/$campaignId/flow/advance/', data: {
        'action': action,
        'payload': ?payload,
      });
      final data = unwrap(r);
      return FlowStateModel.fromJson(
        data is Map<String, dynamic> ? data : null,
      );
    } catch (e) {
      fail(e);
    }
  }

  Future<List<LeaderboardEntryModel>> leaderboard(int campaignId) async {
    try {
      final r = await dio.get('${_base}campaigns/$campaignId/leaderboard/');
      final data = unwrap(r);
      if (data is! List) return const [];
      return data
          .whereType<Map<String, dynamic>>()
          .map(LeaderboardEntryModel.fromJson)
          .toList();
    } catch (e) {
      fail(e);
    }
  }

  Future<DailyClaimModel> claimDaily({int? campaignId}) async {
    try {
      final r = await dio.post('${_base}campaigns/daily-claim/', data: {
        'campaign_id': ?campaignId,
      });
      return DailyClaimModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }
}
