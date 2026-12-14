import 'entities.dart';

abstract class ReferralsRepository {
  Future<List<ReferralData>> list({
    required int centerId,
    required int regionId,
    String? status,
    bool inbox = false,
    int? caseId,
  });

  Future<ReferralData> create({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<ReferralData> send(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<ReferralData> accept(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<ReferralData> reject(
    int id, {
    required int centerId,
    required int regionId,
  });

  Future<ReferralData> recordOutcome(
    int id, {
    required int centerId,
    required int regionId,
    required String outcomeSummary,
  });
}
