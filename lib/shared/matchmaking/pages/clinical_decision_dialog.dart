// lib/app/pages/matchmaking/widgets/clinical_decision_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// ثبت تصمیم بالینی.
// ساختار یکسان با discounts_admin_dialogs: kitInputDecoration + AdminPrimaryButton.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/matchmaking/models/constants.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';

Future<bool?> showClinicalDecisionDialog(
  BuildContext context, {
  required int caseId,
  required String caseNumber,
  required String customerName,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_ClinicalDecisionBodyState>();
  final busy = ValueNotifier<bool>(false);
  final hasDecision = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'تصمیم بالینی',
    subtitle: customerName.isNotEmpty
        ? '$customerName · پرونده $caseNumber'
        : 'پرونده $caseNumber',
    icon: Icons.local_hospital_outlined,
    width: 500,
    height: 600,
    body: _ClinicalDecisionBody(
      key: formKey,
      busy: busy,
      hasDecision: hasDecision,
      caseId: caseId,
      caseNumber: caseNumber,
      customerName: customerName,
      onSuccess: onSuccess,
    ),
    actions: [
      ValueListenableBuilder<bool>(
        valueListenable: hasDecision,
        builder: (_, has, child) => has ? const SizedBox.shrink() : child!,
        child: KitSecondaryButton(
          label: 'انصراف',
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
        ),
      ),
      ValueListenableBuilder<bool>(
        valueListenable: hasDecision,
        builder: (_, has, _) =>
            has ? const SizedBox.shrink() : const SizedBox(width: 10),
      ),
      ValueListenableBuilder<bool>(
        valueListenable: hasDecision,
        builder: (_, has, _) => AdminPrimaryButton(
          busy: busy,
          label: has ? 'بستن' : 'ثبت تصمیم',
          onPressed: () => formKey.currentState?.submit(),
        ),
      ),
    ],
  );
}

class _ClinicalDecisionBody extends StatefulWidget {
  const _ClinicalDecisionBody({
    super.key,
    required this.busy,
    required this.hasDecision,
    required this.caseId,
    required this.caseNumber,
    required this.customerName,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final ValueNotifier<bool> hasDecision;
  final int caseId;
  final String caseNumber;
  final String customerName;
  final VoidCallback? onSuccess;

  @override
  State<_ClinicalDecisionBody> createState() => _ClinicalDecisionBodyState();
}

class _ClinicalDecisionBodyState extends State<_ClinicalDecisionBody> {
  String? _selectedDecision;
  final TextEditingController _noteController = TextEditingController();

  bool _isLoading = false;

  // ============================================================
  // 📌 Permission Provider
  // ============================================================

  late PermissionCacheProvider _permissionProvider;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permissionProvider = PermissionCacheProvider.of(context);
  }

  @override
  void initState() {
    super.initState();
    _loadDecision();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadDecision() async {
    setState(() => _isLoading = true);

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    await caseProvider.loadClinicalDecision(
      caseId: widget.caseId,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    if (!mounted) return;
    widget.hasDecision.value = caseProvider.clinicalDecision != null;
    setState(() => _isLoading = false);
  }

  Future<void> submit() async {
    if (widget.busy.value) return;

    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    // تصمیم از قبل ثبت شده: این دکمه فقط دیالوگ را می‌بندد.
    if (caseProvider.clinicalDecision != null) {
      Navigator.of(context, rootNavigator: true).pop(true);
      return;
    }

    if (_selectedDecision == null) {
      ToastService().showErrorGlobal('لطفاً تصمیم بالینی را انتخاب کنید');
      return;
    }

    widget.busy.value = true;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    final success = await caseProvider.createClinicalDecision(
      caseId: widget.caseId,
      decision: _selectedDecision!,
      note: _noteController.text.trim().isNotEmpty
          ? _noteController.text.trim()
          : null,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    widget.busy.value = false;

    if (success) {
      final message = _selectedDecision == MatchmakingConstants.decisionApproved
          ? 'تصمیم بالینی با موفقیت ثبت شد و پرونده به مشاور بازگشت'
          : 'تصمیم بالینی با موفقیت ثبت شد و پرونده بسته شد';
      if (!mounted) return;
      ToastService().showSuccessGlobal(message);
      widget.onSuccess?.call();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      if (!mounted) return;
      ToastService().showErrorGlobal(
        caseProvider.submitError ?? 'خطا در ثبت تصمیم بالینی',
      );
    }
  }

  Widget _buildExistingDecision() {
    return Consumer<CaseProvider>(
      builder: (context, caseProvider, child) {
        final decision = caseProvider.clinicalDecision;

        if (decision == null) {
          return const SizedBox.shrink();
        }

        final isApproved = decision.isApproved;
        final color = isApproved ? context.success : context.error;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.surfaceContainer,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isApproved
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: color,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'تصمیم بالینی ثبت شده است',
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildInfoRow('نتیجه', decision.decisionLabel),
              _buildInfoRow(
                'تصمیم‌گیرنده',
                decision.decidedBy?.fullName ?? 'نامشخص',
              ),
              _buildInfoRow(
                'تاریخ',
                DateHelper.toPersianDateTime(decision.decidedAt),
              ),
              if (decision.note != null && decision.note!.isNotEmpty)
                _buildInfoRow('توضیحات', decision.note!),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: context.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: context.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_permissionProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ===== اطلاعات پرونده =====
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colorScheme.primary.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.folder_rounded,
                    color: colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.customerName.isNotEmpty
                            ? widget.customerName
                            : 'نامشخص',
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        'پرونده ${widget.caseNumber}',
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ===== اطلاعات ارجاع =====
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.info.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.info.withOpacity(0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_rounded, size: 16, color: context.info),
                    const SizedBox(width: 6),
                    Text(
                      '📋 اطلاعات ارجاع',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: context.info,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Consumer<CaseProvider>(
                  builder: (context, caseProvider, child) {
                    final caseItem = caseProvider.currentCase;
                    return Column(
                      children: [
                        _buildInfoRow(
                          'ارجاع‌دهنده',
                          caseItem?.assignedCounselor?.fullName ?? 'نامشخص',
                        ),
                        _buildInfoRow(
                          'تاریخ ارجاع',
                          caseItem != null
                              ? DateHelper.toPersianDateShort(
                                  caseItem.startedAt,
                                )
                              : '—',
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ===== تصمیم موجود / فرم ثبت تصمیم =====
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else
            _buildExistingDecision(),
          const SizedBox(height: 16),
          Consumer<CaseProvider>(
            builder: (context, caseProvider, child) {
              if (caseProvider.clinicalDecision != null) {
                return const SizedBox.shrink();
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'ثبت تصمیم بالینی:',
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildDecisionOptions(),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _noteController,
                    maxLines: 3,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 14,
                      color: colorScheme.onSurface,
                    ),
                    decoration: kitInputDecoration(
                      context,
                      hintText: 'توضیحات (اختیاری)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.warning.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: context.warning.withOpacity(0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 16,
                              color: context.warning,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '⚠️ توجه:',
                              style: TextStyle(
                                fontFamily: DialogKit.font,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: context.warning,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '• تأیید: پرونده به مشاور بازگشت داده می‌شود\n'
                          '• رد: پرونده بسته می‌شود',
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 12,
                            color: context.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDecisionOptions() {
    return Row(
      children: [
        Expanded(
          child: _buildDecisionCard(
            value: MatchmakingConstants.decisionApproved,
            label: '✅ تأیید',
            description: 'پرونده به مشاور بازگشت داده می‌شود',
            color: context.success,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildDecisionCard(
            value: MatchmakingConstants.decisionRejected,
            label: '❌ رد',
            description: 'پرونده بسته می‌شود',
            color: context.error,
          ),
        ),
      ],
    );
  }

  Widget _buildDecisionCard({
    required String value,
    required String label,
    required String description,
    required Color color,
  }) {
    final isSelected = _selectedDecision == value;

    return GestureDetector(
      onTap: () => setState(() => _selectedDecision = value),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : context.surfaceContainer,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : context.outlineVariant,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: isSelected ? color : context.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 11,
                color: context.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
