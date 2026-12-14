import "entities.dart";

abstract class ReceptionRepository {
  Future<WalkInBookingResult> createWalkInBooking({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> holdBody,
    String? idempotencyKey,
  });

  Future<DeskPaymentResult> collectTestPayment({
    required int centerId,
    required int regionId,
    required int orderId,
  });

  Future<DeskPaymentResult> collectWalletPayment({
    required int centerId,
    required int regionId,
    required int orderId,
  });

  Future<DeskPaymentResult> createOrderAndPayTest({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> orderBody,
  });

  Future<DeskIntakeResult> createIntakeRequest({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<DeskSessionResult> checkIn({
    required int centerId,
    required int regionId,
    int? bookingId,
    int? sessionId,
    String mode = 'in_person',
  });

  Future<DeskSessionResult> oneClickIntake({
    required int centerId,
    required int regionId,
    required Map<String, dynamic> body,
  });

  Future<DeskQuickSettleResult> quickSettle({
    required int centerId,
    required int regionId,
    required String method,
    required int customerId,
    int? bookingId,
    String? amount,
    String? title,
  });
}
