import 'package:client_subscriptions/client_subscriptions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/client_plan_card.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/client_subscriptions_ui.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/plan_wizard_draft.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/plan_wizard_steps.dart';

const _stepLabels = ['چی می‌گیره؟', 'قیمت و اعتبار', 'قوانین و نمایش'];

Future<bool?> showClientPlanWizardDialog(
  BuildContext context, {
  ClientPlanData? initial,
  bool duplicate = false,
}) {
  final busy = ValueNotifier<bool>(false);
  final step = ValueNotifier<int>(0);
  final formKey = GlobalKey<_PlanWizardBodyState>();
  final editing = initial != null && !duplicate;
  return showAdminDialog<bool>(
    context,
    title: editing ? 'ویرایش پلن' : 'پلن جدید',
    subtitle: editing ? initial.title : 'سه گام تا انتشار پلن مراجع',
    icon: Icons.card_membership_rounded,
    width: 1100,
    height: 760,
    onClose: () {
      if (busy.value) return;
      Navigator.of(context, rootNavigator: true).pop(false);
    },
    body: _PlanWizardBody(
      key: formKey,
      initial: initial,
      duplicate: duplicate,
      busy: busy,
      step: step,
    ),
    actions: [
      _WizardFooter(
        step: step,
        busy: busy,
        onClose: () {
          if (busy.value) return;
          Navigator.of(context, rootNavigator: true).pop(false);
        },
        onBack: () => formKey.currentState?.back(),
        onNext: () => formKey.currentState?.nextOrSubmit(),
      ),
    ],
  ).whenComplete(() {
    busy.dispose();
    step.dispose();
  });
}

class _WizardFooter extends StatelessWidget {
  const _WizardFooter({
    required this.step,
    required this.busy,
    required this.onClose,
    required this.onBack,
    required this.onNext,
  });

  final ValueNotifier<int> step;
  final ValueNotifier<bool> busy;
  final VoidCallback onClose;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: step,
      builder: (context, current, _) {
        final primary = current >= 2 ? 'ذخیره پلن' : 'بعدی';
        if (!DialogKit.isDesktopShell(context)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminPrimaryButton(busy: busy, label: primary, onPressed: onNext),
              if (current > 0) ...[
                const SizedBox(height: 8),
                MDialogSecondaryButton(label: 'قبلی', onPressed: onBack),
              ],
              const SizedBox(height: 8),
              MDialogSecondaryButton(label: 'بستن', onPressed: onClose),
            ],
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            KitSecondaryButton(label: 'بستن', width: 96, onPressed: onClose),
            if (current > 0) ...[
              const SizedBox(width: 8),
              KitSecondaryButton(label: 'قبلی', width: 96, onPressed: onBack),
            ],
            const SizedBox(width: 8),
            AdminPrimaryButton(busy: busy, label: primary, onPressed: onNext),
          ],
        );
      },
    );
  }
}

class _PlanWizardBody extends ConsumerStatefulWidget {
  const _PlanWizardBody({
    super.key,
    required this.busy,
    required this.step,
    this.initial,
    this.duplicate = false,
  });

  final ValueNotifier<bool> busy;
  final ValueNotifier<int> step;
  final ClientPlanData? initial;
  final bool duplicate;

  @override
  ConsumerState<_PlanWizardBody> createState() => _PlanWizardBodyState();
}

class _PlanWizardBodyState extends ConsumerState<_PlanWizardBody> {
  late final PlanWizardDraft _draft = PlanWizardDraft(
    initial: widget.initial,
    duplicate: widget.duplicate,
  );
  List<ServiceData> _services = const [];
  String _error = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadServices());
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _loadServices() async {
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      final rows = await ref.read(serviceCatalogRepositoryProvider).listServices(
            centerId: scope.$1,
            regionId: scope.$2,
          );
      if (!mounted) return;
      setState(() => _services = rows);
    } catch (_) {
      if (!mounted) return;
      setState(() => _services = const []);
    }
  }

  void back() {
    if (widget.step.value == 0) return;
    setState(() => _error = '');
    widget.step.value -= 1;
  }

  Future<void> nextOrSubmit() async {
    final current = widget.step.value;
    final err = _draft.validateStep(current);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    if (current < 2) {
      setState(() => _error = '');
      widget.step.value = current + 1;
      return;
    }
    await _submit();
  }

  Future<void> _submit() async {
    for (var i = 0; i < 3; i++) {
      final err = _draft.validateStep(i);
      if (err != null) {
        widget.step.value = i;
        setState(() => _error = err);
        return;
      }
    }
    widget.busy.value = true;
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      final repo = ref.read(clientSubscriptionsRepositoryProvider);
      final body = _draft.toPayload();
      final editing = widget.initial != null && !widget.duplicate;
      if (editing) {
        await repo.updatePlan(
          widget.initial!.id,
          centerId: scope.$1,
          regionId: scope.$2,
          body: body,
        );
      } else {
        await repo.createPlan(
          centerId: scope.$1,
          regionId: scope.$2,
          body: body,
        );
      }
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        editing ? 'پلن به‌روزرسانی شد' : 'پلن ایجاد شد',
      );
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = describeClientSubError(e));
    } finally {
      widget.busy.value = false;
    }
  }

  Map<int, String> get _names => {
        for (final service in _services) service.id: service.name,
      };

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ValueListenableBuilder<int>(
        valueListenable: widget.step,
        builder: (context, current, _) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 860;
              final form = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _StepStrip(step: current),
                  if (_error.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error,
                      style: AdminText.ts(
                        AdminText.field,
                        FontWeight.w600,
                        context.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Expanded(
                    child: SingleChildScrollView(
                      child: PlanWizardStepView(
                        draft: _draft,
                        step: current,
                        services: _services,
                        onChanged: () => setState(() => _error = ''),
                      ),
                    ),
                  ),
                ],
              );
              final preview = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'پیش‌نمایش',
                    style: AdminText.ts(13, FontWeight.w800, context.onSurface),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: kClientPlanCardExtent,
                    child: ClientPlanHoverCard(
                      plan: _draft.toPreviewPlan(),
                      serviceNames: _names,
                    ),
                  ),
                ],
              );
              if (!wide) {
                return Column(
                  children: [
                    preview,
                    const SizedBox(height: 12),
                    Expanded(child: form),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: form),
                  const SizedBox(width: 16),
                  SizedBox(width: 360, child: preview),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _StepStrip extends StatelessWidget {
  const _StepStrip({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _stepLabels.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: i == step
                    ? context.primary.withValues(alpha: 0.12)
                    : context.cardBackground,
                borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
                border: Border.all(
                  color: i == step
                      ? context.primary.withValues(alpha: 0.35)
                      : context.outlineVariant.withValues(alpha: 0.75),
                ),
              ),
              child: Text(
                '${i + 1}. ${_stepLabels[i]}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AdminText.ts(
                  12,
                  FontWeight.w700,
                  i == step ? context.primary : context.onSurface,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
