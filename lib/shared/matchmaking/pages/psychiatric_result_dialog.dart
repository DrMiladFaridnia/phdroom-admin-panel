// lib/app/pages/matchmaking/widgets/psychiatric_result_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// ثبت نتیجه روانپزشکی.
// ساختار یکسان با discounts_admin_dialogs: kitInputDecoration + AdminPrimaryButton.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/models/psychiatric_referral_model.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';

Future<bool?> showPsychiatricResultDialog(
  BuildContext context, {
  required PsychiatricReferralModel referral,
  String caseNumber = '',
  String customerName = '',
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_PsychiatricResultBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'ثبت نتیجه روانپزشکی',
    subtitle: customerName.isNotEmpty
        ? '$customerName${caseNumber.isNotEmpty ? ' · پرونده $caseNumber' : ''}'
        : (caseNumber.isNotEmpty
              ? 'پرونده $caseNumber'
              : 'ثبت نتیجه ارجاع روانپزشکی'),
    icon: Icons.checklist_rounded,
    width: 500,
    height: 600,
    body: _PsychiatricResultBody(
      key: formKey,
      busy: busy,
      referral: referral,
      onSuccess: onSuccess,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت نتیجه',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _PsychiatricResultBody extends StatefulWidget {
  const _PsychiatricResultBody({
    super.key,
    required this.busy,
    required this.referral,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final PsychiatricReferralModel referral;
  final VoidCallback? onSuccess;

  @override
  State<_PsychiatricResultBody> createState() => _PsychiatricResultBodyState();
}

class _PsychiatricResultBodyState extends State<_PsychiatricResultBody> {
  String? _selectedResult;
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.busy.value) return;

    if (_selectedResult == null) {
      ToastService().showErrorGlobal('لطفاً نتیجه را انتخاب کنید');
      return;
    }

    widget.busy.value = true;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    bool success;
    if (_selectedResult == 'approved') {
      success = await caseProvider.approvePsychiatricReferral(
        referralId: widget.referral.id,
        note: _noteController.text.trim().isNotEmpty
            ? _noteController.text.trim()
            : null,
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );
    } else {
      success = await caseProvider.rejectPsychiatricReferral(
        referralId: widget.referral.id,
        note: _noteController.text.trim().isNotEmpty
            ? _noteController.text.trim()
            : null,
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );
    }

    widget.busy.value = false;

    if (success) {
      if (!mounted) return;
      ToastService().showSuccessGlobal('نتیجه روانپزشکی با موفقیت ثبت شد');
      widget.onSuccess?.call();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      if (!mounted) return;
      ToastService().showErrorGlobal(
        caseProvider.submitError ?? 'خطا در ثبت نتیجه روانپزشکی',
      );
    }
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
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                      'اطلاعات ارجاع',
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
                _buildInfoRow('روانپزشک', widget.referral.psychiatristName),
                if (widget.referral.psychiatristCenter != null)
                  _buildInfoRow('مرکز', widget.referral.psychiatristCenter!),
                _buildInfoRow(
                  'تاریخ ارجاع',
                  DateHelper.toPersianDateTime(widget.referral.createdAt),
                ),
                _buildInfoRow(
                  'ارجاع‌دهنده',
                  widget.referral.referredBy?.fullName ?? 'نامشخص',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ===== ثبت نتیجه =====
          const KitFieldLabel('ثبت نتیجه', required: true),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildResultCard(
                  value: 'approved',
                  label: '✅ تأیید',
                  description: 'متقاضی تأیید شد و پرونده ادامه می‌یابد',
                  color: context.success,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildResultCard(
                  value: 'rejected',
                  label: '❌ رد',
                  description: 'متقاضی رد شد و پرونده بسته می‌شود',
                  color: context.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _noteController,
            maxLines: 3,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            decoration: kitInputDecoration(
              context,
              hintText: 'توضیحات نتیجه (اختیاری)...',
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.warning.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: context.warning.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: context.warning,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'شما به عنوان ارجاع‌دهنده این نتیجه را ثبت می‌کنید',
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 12,
                      color: context.warning,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard({
    required String value,
    required String label,
    required String description,
    required Color color,
  }) {
    final isSelected = _selectedResult == value;

    return GestureDetector(
      onTap: () => setState(() => _selectedResult = value),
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
