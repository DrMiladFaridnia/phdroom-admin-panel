import 'package:client_subscriptions/client_subscriptions.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/widgets/commerce_admin/fa_number_field.dart';

class BenefitDraft {
  BenefitDraft({
    this.kind = 'session',
    List<int>? serviceIds,
    int quantity = 1,
    this.unlimited = false,
    this.mode = 'both',
  })  : serviceIds = List<int>.of(serviceIds ?? const []),
        quantity = TextEditingController(text: faNumberText(quantity));

  String kind;
  List<int> serviceIds;
  final TextEditingController quantity;
  bool unlimited;
  String mode;

  void dispose() => quantity.dispose();

  ClientPlanBenefitData toData(int index) {
    return ClientPlanBenefitData(
      kind: kind,
      serviceIds: List<int>.of(serviceIds),
      quantity: unlimited ? null : parseFaNumber(quantity.text),
      isUnlimited: unlimited,
      mode: mode,
      sortOrder: index,
    );
  }
}

class PlanWizardDraft {
  PlanWizardDraft({ClientPlanData? initial, bool duplicate = false}) {
    if (initial == null) {
      benefits.add(BenefitDraft());
      return;
    }
    code = duplicate ? '' : initial.code;
    title.text = duplicate ? '${initial.title} (کپی)' : initial.title;
    planType = initial.planType.isEmpty ? 'individual' : initial.planType;
    status = duplicate ? 'draft' : initial.status;
    basePrice.text = faNumberText(initial.basePrice);
    if (initial.salePrice != null) {
      salePrice.text = faNumberText(initial.salePrice);
    }
    final days = initial.validityDays ?? 30;
    if (const {30, 60, 90, 180}.contains(days)) {
      validityDays = days;
      validityCustom = false;
    } else {
      validityDays = days;
      validityCustom = true;
      validityCustomText.text = faNumberText(days);
    }
    cancelWindow.text = faNumberText(initial.cancelWindowHours);
    noShowConsumes = initial.noShowConsumes;
    freezeAllowed = initial.freezeAllowed;
    freezeMaxTimes = initial.freezeMaxTimes < 1 ? 1 : initial.freezeMaxTimes;
    freezeMaxDays.text = faNumberText(
      initial.freezeMaxDays < 1 ? 14 : initial.freezeMaxDays,
    );
    maxBeneficiaries.text = faNumberText(
      initial.maxBeneficiaries < 2 ? 2 : initial.maxBeneficiaries,
    );
    visibility = initial.visibility.isEmpty ? 'public_app' : initial.visibility;
    corporateCode.text = initial.corporateCode;
    if (initial.benefits.isEmpty) {
      benefits.add(BenefitDraft());
    } else {
      for (final benefit in initial.benefits) {
        benefits.add(
          BenefitDraft(
            kind: benefit.kind.isEmpty ? 'session' : benefit.kind,
            serviceIds: benefit.serviceIds,
            quantity: benefit.quantity ?? 1,
            unlimited: benefit.isUnlimited,
            mode: benefit.mode.isEmpty ? 'both' : benefit.mode,
          ),
        );
      }
    }
  }

  String code = '';
  String planType = 'individual';
  String status = 'draft';
  String visibility = 'public_app';
  bool noShowConsumes = true;
  bool freezeAllowed = false;
  int freezeMaxTimes = 1;
  bool validityCustom = false;
  int validityDays = 30;

  final title = TextEditingController();
  final basePrice = TextEditingController();
  final salePrice = TextEditingController();
  final validityCustomText = TextEditingController();
  final cancelWindow = TextEditingController(text: faNumberText(24));
  final freezeMaxDays = TextEditingController(text: faNumberText(14));
  final maxBeneficiaries = TextEditingController(text: faNumberText(2));
  final corporateCode = TextEditingController();
  final benefits = <BenefitDraft>[];

  void dispose() {
    for (final row in benefits) {
      row.dispose();
    }
    for (final controller in [
      title,
      basePrice,
      salePrice,
      validityCustomText,
      cancelWindow,
      freezeMaxDays,
      maxBeneficiaries,
      corporateCode,
    ]) {
      controller.dispose();
    }
  }

  int resolvedValidityDays() {
    if (!validityCustom) return validityDays;
    return parseFaNumber(validityCustomText.text) ?? 0;
  }

  ClientPlanData toPreviewPlan() {
    final base = parseFaNumber(basePrice.text) ?? 0;
    final sale = salePrice.text.trim().isEmpty
        ? null
        : parseFaNumber(salePrice.text);
    return ClientPlanData(
      title: title.text.trim(),
      planType: planType,
      status: status,
      basePrice: base,
      salePrice: sale,
      effectivePrice: sale ?? base,
      validityDays: resolvedValidityDays(),
      cancelWindowHours: parseFaNumber(cancelWindow.text) ?? 0,
      noShowConsumes: noShowConsumes,
      freezeAllowed: freezeAllowed,
      freezeMaxTimes: freezeAllowed ? freezeMaxTimes : 0,
      freezeMaxDays: parseFaNumber(freezeMaxDays.text) ?? 0,
      maxBeneficiaries: planType == 'family'
          ? (parseFaNumber(maxBeneficiaries.text) ?? 1)
          : 1,
      visibility: visibility,
      corporateCode: corporateCode.text.trim(),
      benefits: [
        for (var i = 0; i < benefits.length; i++) benefits[i].toData(i),
      ],
    );
  }

  Map<String, dynamic> toPayload() {
    final sale = salePrice.text.trim().isEmpty
        ? null
        : parseFaNumber(salePrice.text);
    final body = <String, dynamic>{
      if (code.trim().isNotEmpty) 'code': code.trim(),
      'title': title.text.trim(),
      'plan_type': planType,
      'status': status,
      'base_price': parseFaNumber(basePrice.text) ?? 0,
      'sale_price': sale,
      'currency': 'IRT',
      'validity_days': resolvedValidityDays(),
      'cancel_window_hours': parseFaNumber(cancelWindow.text) ?? 24,
      'no_show_consumes': noShowConsumes,
      'freeze_allowed': freezeAllowed,
      'freeze_max_times': freezeAllowed ? (freezeMaxTimes < 1 ? 1 : freezeMaxTimes) : 0,
      'freeze_max_days': freezeAllowed ? (parseFaNumber(freezeMaxDays.text) ?? 0) : 0,
      'max_beneficiaries': planType == 'family'
          ? (parseFaNumber(maxBeneficiaries.text) ?? 2)
          : 1,
      'visibility': visibility,
      'corporate_code':
          visibility == 'corporate_code' ? corporateCode.text.trim() : '',
      'benefits': [
        for (var i = 0; i < benefits.length; i++)
          {
            'kind': benefits[i].kind,
            'title': '',
            'service_ids': benefits[i].serviceIds,
            'quantity': benefits[i].unlimited
                ? null
                : parseFaNumber(benefits[i].quantity.text),
            'is_unlimited': benefits[i].unlimited,
            'period': 'whole_term',
            'mode': benefits[i].mode,
            'sort_order': i,
          },
      ],
    };
    return body;
  }

  String? validateStep(int step) {
    switch (step) {
      case 0:
        if (title.text.trim().isEmpty) return 'عنوان پلن را بنویسید.';
        if (benefits.isEmpty) return 'حداقل یک مزیت اضافه کنید.';
        for (final row in benefits) {
          if (!row.unlimited) {
            final count = parseFaNumber(row.quantity.text);
            if (count == null || count < 1) {
              return 'تعداد هر مزیت را وارد کنید یا نامحدود را روشن کنید.';
            }
          }
        }
        if (planType == 'family') {
          final max = parseFaNumber(maxBeneficiaries.text) ?? 0;
          if (max < 2) return 'پلن خانواده حداقل ۲ ذی‌نفع می‌خواهد.';
        }
        return null;
      case 1:
        final price = parseFaNumber(basePrice.text);
        if (price == null || price < 0) return 'قیمت پایه را وارد کنید.';
        if (salePrice.text.trim().isNotEmpty) {
          final sale = parseFaNumber(salePrice.text);
          if (sale == null || sale < 0) return 'قیمت فروش نامعتبر است.';
        }
        if (resolvedValidityDays() < 1) return 'مدت اعتبار باید حداقل ۱ روز باشد.';
        return null;
      case 2:
        final window = parseFaNumber(cancelWindow.text);
        if (window == null || window < 0) return 'مهلت لغو را به ساعت وارد کنید.';
        if (freezeAllowed) {
          final days = parseFaNumber(freezeMaxDays.text) ?? 0;
          if (days < 1) return 'حداکثر روز فریز را مشخص کنید.';
        }
        if (visibility == 'corporate_code' && corporateCode.text.trim().isEmpty) {
          return 'برای نمایش با کد سازمانی، کد را بنویسید.';
        }
        if (status == 'active' && benefits.isEmpty) {
          return 'پلن فعال باید حداقل یک مزیت داشته باشد.';
        }
        return null;
      default:
        return null;
    }
  }
}
