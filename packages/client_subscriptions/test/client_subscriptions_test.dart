import 'package:client_subscriptions/client_subscriptions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('plan and benefit fromJson is tolerant', () {
    final plan = ClientPlanData.fromJson({
      'id': 4,
      'title': 'بسته ۸ جلسه',
      'plan_type': 'individual',
      'status': 'active',
      'base_price': '3200000',
      'sale_price': null,
      'currency_label': 'تومان',
      'validity_days': 90,
      'benefits': [
        {
          'id': 9,
          'kind': 'session',
          'title': 'مشاوره',
          'service_ids': ['12', 13],
          'quantity': 8,
          'is_unlimited': false,
          'period': 'whole_term',
        },
      ],
      'subscriber_count': '3',
      'center_id': 46,
      'region_id': 1,
    });
    expect(plan.title, 'بسته ۸ جلسه');
    expect(plan.code, isEmpty);
    expect(plan.basePrice, 3200000);
    expect(plan.effectivePrice, 3200000);
    expect(plan.salePrice, isNull);
    expect(plan.freezeAllowed, isFalse);
    expect(plan.benefits.single.serviceIds, [12, 13]);
    expect(plan.benefits.single.quantity, 8);
    expect(plan.subscriberCount, 3);
    expect(plan.isActive, isTrue);
    expect(ClientSubscriptionsStrings.planTypeLabel(plan.planType), 'عادی');
    expect(ClientSubscriptionsActions.operateText, contains('فریز'));

    final legacy = ClientPlanData.fromJson({
      'title': 'قدیمی',
      'price_overrides': [
        {'price': 1},
      ],
      'auto_renew': true,
      'installment_count': 3,
      'trial_days': 7,
    });
    expect(legacy.title, 'قدیمی');
    expect(legacy.planType, 'individual');
    expect(legacy.basePrice, 0);
    expect(legacy.benefits, isEmpty);
  });

  test('subscription, preview, and contract fromJson', () {
    final preview = PlanPreviewData.fromJson({
      'summary': 'خلاصه',
      'lines': ['خط ۱', 'خط ۲'],
      'plan_id': 4,
      'title': 'بسته',
      'status': 'draft',
      'plan_type': 'package',
      'effective_price': '1000',
      'currency_label': 'تومان',
    });
    expect(preview.lines, hasLength(2));
    expect(preview.effectivePrice, 1000);

    final sub = ClientSubscriptionData.fromJson({
      'id': 8,
      'plan_id': 4,
      'plan_title': 'بسته ۸ جلسه',
      'owner_customer_id': 15,
      'owner_display_name': 'مینا رضایی',
      'status': 'active',
      'period_end': '2099-01-01T00:00:00Z',
      'paid_amount': '2500000',
      'sponsor_id': 2,
      'beneficiaries': [
        {'id': 1, 'customer_id': 15, 'is_owner': true},
      ],
      'remaining_balances': {'b0:session': 6, 'b1:session': null},
      'installments': [
        {'id': 1, 'sequence': 1, 'amount': 1000000, 'status': 'paid'},
      ],
      'auto_renew': true,
      'coupon_id': 4,
      'plan_snapshot': {
        'plan_type': 'individual',
        'benefits': [
          {'benefit_key': 'b0:session', 'quantity': 8, 'kind': 'session'},
        ],
      },
    });
    expect(sub.ownerDisplayName, 'مینا رضایی');
    expect(sub.paidAmount, 2500000);
    expect(sub.remainingBalances['b0:session'], 6);
    expect(sub.remainingBalances['b1:session'], isNull);
    expect(sub.beneficiaries.single.isOwner, isTrue);
    expect(sub.planSnapshot['plan_type'], 'individual');
    expect(sub.isLowRemaining, isFalse);

    final low = ClientSubscriptionData.fromJson({
      'status': 'active',
      'remaining_balances': {'b0:session': 1},
    });
    expect(low.isLowRemaining, isTrue);

    final contract = CorporateContractData.fromJson({
      'id': 3,
      'organization_id': 9,
      'code': 'ACME',
      'covered_plan_ids': [4, '5'],
      'budget_cap': '10000000',
      'budget_used': 2000000,
      'seat_cap': 20,
      'seats_used': 4,
      'is_active': true,
    });
    expect(contract.coveredPlanIds, [4, 5]);
    expect(contract.budgetCap, 10000000);
    expect(contract.seatsUsed, 4);

    final proration = ProrationPreviewData.fromJson({
      'amount_due': 400000,
      'credit': 0,
      'unused_value': 100000,
      'target_price': 500000,
      'is_upgrade': true,
    });
    expect(proration.amountDue, 400000);
    expect(proration.isUpgrade, isTrue);

    final refund = RefundPreviewData.fromJson({
      'refund_amount': '150000',
      'paid_amount': 300000,
      'cancel_window_hours': 24,
    });
    expect(refund.refundAmount, 150000);
    expect(refund.cancelWindowHours, 24);
    expect(
      ClientSubscriptionsStrings.subscriptionStatusLabel('frozen'),
      'فریز',
    );
  });

  test('subscription report fromJson', () {
    final report = SubscriptionReportData.fromJson({
      'filters': {
        'date_from': '2026-12-01',
        'date_to': '2026-12-05',
        'branch_id': 12,
      },
      'kpis': {
        'active_subscribers': 40,
        'new_this_month': 7,
        'renewal_rate': 62.5,
        'churn_rate': '8.2',
        'revenue_this_month': '12000000',
        'unused_sessions_liability': 3500000,
        'unused_session_units': 14,
      },
      'sales_by_plan': [
        {
          'plan_id': 4,
          'plan_title': 'بسته ۸',
          'sales_count': 5,
          'revenue': 8000000,
        },
      ],
      'utilization_by_plan': [
        {
          'plan_id': 4,
          'plan_title': 'بسته ۸',
          'granted': 40,
          'consumed': 18,
          'utilization_pct': 45.0,
        },
      ],
      'expiring_next_30_days': [
        {
          'date': '2026-12-10',
          'count': 3,
          'plan_titles': ['بسته ۸', 'عضویت'],
        },
      ],
    });
    expect(report.dateFrom, '2026-12-01');
    expect(report.branchId, 12);
    expect(report.kpis.activeSubscribers, 40);
    expect(report.kpis.renewalRate, 62.5);
    expect(report.kpis.churnRate, 8.2);
    expect(report.kpis.revenueThisMonth, 12000000);
    expect(report.kpis.unusedSessionsLiability, 3500000);
    expect(report.salesByPlan.single.salesCount, 5);
    expect(report.utilizationByPlan.single.utilizationPct, 45.0);
    expect(report.expiringNext30Days.single.count, 3);
    expect(report.expiringNext30Days.single.planTitles, ['بسته ۸', 'عضویت']);
  });
}
