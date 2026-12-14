import "package:billing/src/features/discounts/domain/discount_models.dart";
import "package:billing/src/features/orders/data/billing_repository.dart";
import "package:billing/src/features/refunds/domain/refund_models.dart";
import "package:flutter_test/flutter_test.dart";

class _FakeDiscountRepo {
  DiscountValidation validate({required String code}) {
    if (code == "EXPIRED") {
      throw StateError("expired");
    }
    return const DiscountValidation(
      code: "SAVE10",
      discountAmount: "10000",
      payableAmount: "90000",
    );
  }
}

void main() {
  test("tenant context holds scope values", () {
    const ctx = BillingTenantContext(centerId: 10, regionId: 20);
    expect(ctx.centerId, 10);
    expect(ctx.regionId, 20);
  });

  test("fake discount repository validates active code", () {
    final repo = _FakeDiscountRepo();
    final result = repo.validate(code: "SAVE10");
    expect(result.discountAmount, "10000");
    expect(result.payableAmount, "90000");
  });

  test("fake discount repository rejects expired code", () {
    final repo = _FakeDiscountRepo();
    expect(() => repo.validate(code: "EXPIRED"), throwsStateError);
  });

  test("cancel settlement models expose penalty amount", () {
    const settlement = CancelSettlement(
      penalty: CancelPenalty(
        id: 1,
        bookingId: 9,
        amount: "25000",
        status: "applied",
        evaluation: <String, dynamic>{"within_free_window": false},
      ),
      refund: BillingRefund(
        id: 2,
        amount: "75000",
        status: "completed",
        orderId: 3,
        bookingId: 9,
      ),
    );
    expect(settlement.penalty.amount, "25000");
    expect(settlement.refund?.amount, "75000");
    expect(settlement.replayed, isFalse);
  });
}
