import 'package:client_subscriptions/client_subscriptions.dart';
import 'package:flutter/material.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/fa_number_field.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/client_subscriptions_ui.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/plan_wizard_draft.dart';

class PlanWizardStepView extends StatelessWidget {
  const PlanWizardStepView({
    super.key,
    required this.draft,
    required this.step,
    required this.services,
    required this.onChanged,
  });

  final PlanWizardDraft draft;
  final int step;
  final List<ServiceData> services;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return switch (step) {
      0 => _benefits(context),
      1 => _price(context),
      _ => _rules(context),
    };
  }

  Widget _benefits(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitFieldLabel('نوع پلن', required: true),
        const ClientSubHint('عادی یک نفر است؛ خانواده چند ذی‌نفع دارد؛ سازمانی با کد قرارداد فروخته می‌شود.'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in ClientSubscriptionsStrings.planTypes)
              ChoiceChip(
                label: Text(item.$2),
                selected: draft.planType == item.$1,
                onSelected: (_) {
                  draft.planType = item.$1;
                  onChanged();
                },
              ),
          ],
        ),
        const SizedBox(height: 4),
        ClientSubHint(ClientSubscriptionsStrings.planTypeHint(draft.planType)),
        KitTextField(
          controller: draft.title,
          label: 'عنوان',
          icon: Icons.title_rounded,
          required: true,
          onChanged: (_) => onChanged(),
        ),
        const ClientSubHint('نامی که مراجع و پذیرش روی کارت می‌بینند.'),
        if (draft.planType == 'family') ...[
          FaNumberField(
            controller: draft.maxBeneficiaries,
            label: 'حداکثر ذی‌نفع',
            icon: Icons.groups_outlined,
            required: true,
            onChanged: (_) => onChanged(),
          ),
          const ClientSubHint('مالک هم شمرده می‌شود؛ حداقل ۲ نفر.'),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                'مزایا',
                style: AdminText.ts(AdminText.field, FontWeight.w800, context.onSurface),
              ),
            ),
            TextButton.icon(
              onPressed: () {
                draft.benefits.add(BenefitDraft());
                onChanged();
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('مزیت'),
            ),
          ],
        ),
        const ClientSubHint('هر ردیف یک خدمت، تعداد و حالت برگزاری است.'),
        for (var i = 0; i < draft.benefits.length; i++) ...[
          _BenefitRow(
            index: i,
            row: draft.benefits[i],
            services: services,
            canRemove: draft.benefits.length > 1,
            onChanged: onChanged,
            onRemove: () {
              draft.benefits.removeAt(i).dispose();
              onChanged();
            },
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _price(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FaNumberField(
          controller: draft.basePrice,
          label: 'قیمت',
          icon: Icons.payments_outlined,
          suffixText: 'تومان',
          required: true,
          onChanged: (_) => onChanged(),
        ),
        const ClientSubHint('مبلغ اصلی قبل از تخفیف فروش.'),
        FaNumberField(
          controller: draft.salePrice,
          label: 'قیمت فروش',
          icon: Icons.local_offer_outlined,
          suffixText: 'تومان',
          onChanged: (_) => onChanged(),
        ),
        const ClientSubHint('خالی بماند تا همان قیمت اصلی فروخته شود.'),
        const SizedBox(height: 8),
        const KitFieldLabel('اعتبار', required: true),
        const ClientSubHint('بعد از این مدت، ماندهٔ استفاده‌نشده منقضی می‌شود.'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final days in const [30, 60, 90, 180])
              ChoiceChip(
                label: Text('$days روز'),
                selected: !draft.validityCustom && draft.validityDays == days,
                onSelected: (_) {
                  draft.validityCustom = false;
                  draft.validityDays = days;
                  onChanged();
                },
              ),
            ChoiceChip(
              label: const Text('سفارشی'),
              selected: draft.validityCustom,
              onSelected: (_) {
                draft.validityCustom = true;
                onChanged();
              },
            ),
          ],
        ),
        if (draft.validityCustom) ...[
          const SizedBox(height: 8),
          FaNumberField(
            controller: draft.validityCustomText,
            label: 'تعداد روز',
            icon: Icons.edit_calendar_outlined,
            required: true,
            onChanged: (_) => onChanged(),
          ),
        ],
      ],
    );
  }

  Widget _rules(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FaNumberField(
          controller: draft.cancelWindow,
          label: 'مهلت لغو',
          icon: Icons.timer_outlined,
          suffixText: 'ساعت',
          required: true,
          onChanged: (_) => onChanged(),
        ),
        const ClientSubHint('تا این ساعت بعد از خرید، لغو با پیش‌نمایش استرداد ممکن است.'),
        _switch(
          context,
          label: 'غیبت جلسه را مصرف می‌کند',
          hint: 'اگر مراجع نیاید، یک واحد از مانده کم می‌شود.',
          value: draft.noShowConsumes,
          onChanged: (value) {
            draft.noShowConsumes = value;
            onChanged();
          },
        ),
        _switch(
          context,
          label: 'فریز مجاز است',
          hint: 'اشتراک موقتاً متوقف می‌شود و پایان اعتبار به تعویق می‌افتد.',
          value: draft.freezeAllowed,
          onChanged: (value) {
            draft.freezeAllowed = value;
            onChanged();
          },
        ),
        if (draft.freezeAllowed)
          FaNumberField(
            controller: draft.freezeMaxDays,
            label: 'حداکثر روز فریز',
            icon: Icons.ac_unit_rounded,
            required: true,
            onChanged: (_) => onChanged(),
          ),
        if (draft.freezeAllowed)
          const ClientSubHint('جمع روزهای فریز در طول دوره از این سقف بیشتر نمی‌شود.'),
        const SizedBox(height: 8),
        const KitFieldLabel('نمایش'),
        const ClientSubHint('کجا این پلن برای فروش دیده شود.'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in ClientSubscriptionsStrings.visibilities)
              ChoiceChip(
                label: Text(item.$2),
                selected: draft.visibility == item.$1,
                onSelected: (_) {
                  draft.visibility = item.$1;
                  onChanged();
                },
              ),
          ],
        ),
        if (draft.visibility == 'corporate_code') ...[
          const SizedBox(height: 8),
          KitTextField(
            controller: draft.corporateCode,
            label: 'کد سازمانی',
            icon: Icons.vpn_key_outlined,
            ltr: true,
            required: true,
            onChanged: (_) => onChanged(),
          ),
          const ClientSubHint('بدون این کد، پلن در اپ مراجع باز نمی‌شود.'),
        ],
        const SizedBox(height: 12),
        const KitFieldLabel('وضعیت'),
        const ClientSubHint('پیش‌نویس فروخته نمی‌شود. فعال باید حداقل یک مزیت داشته باشد.'),
        Wrap(
          spacing: 8,
          children: [
            for (final item in ClientSubscriptionsStrings.planStatuses)
              if (item.$1 != 'archived' || draft.status == 'archived')
                ChoiceChip(
                  label: Text(item.$2),
                  selected: draft.status == item.$1,
                  onSelected: item.$1 == 'archived'
                      ? null
                      : (_) {
                          draft.status = item.$1;
                          onChanged();
                        },
                ),
          ],
        ),
      ],
    );
  }

  Widget _switch(
    BuildContext context, {
    required String label,
    required String hint,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AdminText.ts(AdminText.field, FontWeight.w700, context.onSurface),
              ),
            ),
            KitToggle(value: value, onChanged: onChanged),
          ],
        ),
        ClientSubHint(hint),
      ],
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.index,
    required this.row,
    required this.services,
    required this.canRemove,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final BenefitDraft row;
  final List<ServiceData> services;
  final bool canRemove;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final options = [
      for (final service in services)
        TaxonomyOption(value: service.id, label: service.name),
    ];
    final selected = [
      for (final id in row.serviceIds)
        TaxonomyOption(
          value: id,
          label: _name(id),
        ),
    ];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
        border: Border.all(color: context.outlineVariant.withValues(alpha: 0.75)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'مزیت ${index + 1}',
                style: AdminText.ts(13, FontWeight.w800, context.onSurface),
              ),
              const Spacer(),
              if (canRemove)
                IconButton(
                  tooltip: 'حذف مزیت',
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
            ],
          ),
          Wrap(
            spacing: 6,
            children: [
              for (final item in ClientSubscriptionsStrings.benefitKinds)
                ChoiceChip(
                  label: Text(item.$2),
                  selected: row.kind == item.$1,
                  onSelected: (_) {
                    row.kind = item.$1;
                    onChanged();
                  },
                ),
            ],
          ),
          const ClientSubHint('جلسه، صندلی کارگاه، یا ارزیابی.'),
          if (options.isEmpty)
            const ClientSubHint('خدمتی در کاتالوگ این مرکز نیست؛ تعداد را همین‌جا بگذارید.')
          else
            AdminOptionPicker(
              label: 'خدمت',
              hint: 'یک یا چند خدمت',
              searchHint: 'نام خدمت…',
              multiple: true,
              icon: Icons.medical_services_outlined,
              staticOptions: options,
              selected: selected,
              onChanged: (picked) {
                row.serviceIds = [
                  for (final item in picked)
                    if (item.value is int) item.value as int,
                ];
                onChanged();
              },
            ),
          const ClientSubHint('خالی یعنی این مزیت به خدمت خاصی قفل نیست.'),
          if (!row.unlimited)
            FaNumberField(
              controller: row.quantity,
              label: 'تعداد',
              icon: Icons.pin_outlined,
              required: true,
              onChanged: (_) => onChanged(),
            ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'نامحدود',
                  style: AdminText.ts(AdminText.field, FontWeight.w700, context.onSurface),
                ),
              ),
              KitToggle(
                value: row.unlimited,
                onChanged: (value) {
                  row.unlimited = value;
                  onChanged();
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              for (final item in ClientSubscriptionsStrings.benefitModes)
                ChoiceChip(
                  label: Text(item.$2),
                  selected: row.mode == item.$1,
                  onSelected: (_) {
                    row.mode = item.$1;
                    onChanged();
                  },
                ),
            ],
          ),
          const ClientSubHint('حضوری، آنلاین، یا هر دو.'),
        ],
      ),
    );
  }

  String _name(int id) {
    for (final service in services) {
      if (service.id == id) return service.name;
    }
    return 'خدمت $id';
  }
}
