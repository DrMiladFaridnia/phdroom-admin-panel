// lib/app/pages/matchmaking/widgets/psychiatric_referral_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// ارجاع روانپزشکی.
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
import 'package:smart_admin_app/shared/matchmaking/models/psychiatric_referral_model.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';

Future<bool?> showPsychiatricReferralDialog(
  BuildContext context, {
  required int caseId,
  required String caseNumber,
  required String customerName,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_PsychiatricReferralBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'ارجاع روانپزشکی',
    subtitle: customerName.isNotEmpty
        ? '$customerName · پرونده $caseNumber'
        : 'پرونده $caseNumber',
    icon: Icons.medical_services_outlined,
    width: 520,
    height: 650,
    body: _PsychiatricReferralBody(
      key: formKey,
      busy: busy,
      caseId: caseId,
      caseNumber: caseNumber,
      customerName: customerName,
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
        label: 'ثبت ارجاع',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _PsychiatricReferralBody extends StatefulWidget {
  const _PsychiatricReferralBody({
    super.key,
    required this.busy,
    required this.caseId,
    required this.caseNumber,
    required this.customerName,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final int caseId;
  final String caseNumber;
  final String customerName;
  final VoidCallback? onSuccess;

  @override
  State<_PsychiatricReferralBody> createState() =>
      _PsychiatricReferralBodyState();
}

class _PsychiatricReferralBodyState extends State<_PsychiatricReferralBody> {
  final TextEditingController _psychiatristNameController =
      TextEditingController();
  final TextEditingController _psychiatristCenterController =
      TextEditingController();

  bool _isLoading = false;

  // ============================================================
  // 📌 Permission Provider
  // ============================================================

  late PermissionCacheProvider _permissionProvider;

  bool get _canEdit {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canEdit('/matchmaking/cases');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permissionProvider = PermissionCacheProvider.of(context);
  }

  @override
  void initState() {
    super.initState();
    _loadReferrals();
  }

  @override
  void dispose() {
    _psychiatristNameController.dispose();
    _psychiatristCenterController.dispose();
    super.dispose();
  }

  Future<void> _loadReferrals() async {
    setState(() => _isLoading = true);

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    await caseProvider.loadPsychiatricReferrals(
      caseId: widget.caseId,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    setState(() => _isLoading = false);
  }

  Future<void> submit() async {
    if (widget.busy.value) return;

    final name = _psychiatristNameController.text.trim();
    if (name.isEmpty) {
      ToastService().showErrorGlobal('لطفاً نام روانپزشک را وارد کنید');
      return;
    }

    widget.busy.value = true;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    final success = await caseProvider.createPsychiatricReferral(
      caseId: widget.caseId,
      psychiatristName: name,
      psychiatristCenter: _psychiatristCenterController.text.trim().isNotEmpty
          ? _psychiatristCenterController.text.trim()
          : null,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    widget.busy.value = false;

    if (success) {
      if (!mounted) return;
      ToastService().showSuccessGlobal('ارجاع روانپزشکی با موفقیت ثبت شد');
      widget.onSuccess?.call();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      if (!mounted) return;
      ToastService().showErrorGlobal(
        caseProvider.submitError ?? 'خطا در ثبت ارجاع روانپزشکی',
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

  Widget _buildReferralItem(PsychiatricReferralModel referral) {
    final statusColor = referral.isApproved
        ? context.success
        : referral.isRejected
        ? context.error
        : context.warning;

    final statusIcon = referral.isApproved
        ? Icons.check_circle_rounded
        : referral.isRejected
        ? Icons.cancel_rounded
        : Icons.hourglass_top_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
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
              Icon(statusIcon, color: statusColor, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  referral.psychiatristName,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Text(
                  referral.statusDisplay,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (referral.psychiatristCenter != null &&
              referral.psychiatristCenter!.isNotEmpty)
            _buildInfoRow('مرکز', referral.psychiatristCenter!),
          _buildInfoRow(
            'تاریخ ارجاع',
            DateHelper.toPersianDateTime(referral.createdAt),
          ),
          if (referral.isCompleted && referral.externalResultNote != null)
            _buildInfoRow('نتیجه', referral.externalResultNote!),
          if (referral.isPending && _canEdit)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        // TODO: باز کردن دیالوگ ثبت نتیجه
                        ToastService().showInfoGlobal('در حال توسعه...');
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        side: BorderSide(color: context.primary500),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'ثبت نتیجه',
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 12,
                          color: context.primary500,
                        ),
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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_permissionProvider.isLoading || _isLoading) {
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
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.1),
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

          // ===== لیست ارجاعات =====
          Consumer<CaseProvider>(
            builder: (context, caseProvider, child) {
              if (caseProvider.psychiatricReferrals.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.local_hospital_outlined,
                        size: 48,
                        color: context.onSurfaceVariant.withValues(alpha: 0.3),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'هیچ ارجاع روانپزشکی ثبت نشده است',
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 14,
                          color: context.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: caseProvider.psychiatricReferrals.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  return _buildReferralItem(
                    caseProvider.psychiatricReferrals[index],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 16),

          // ===== فرم ثبت ارجاع جدید =====
          const Divider(),
          const SizedBox(height: 8),
          if (!_canEdit)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'شما دسترسی لازم را ندارید',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 14,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else ...[
            Text(
              'ثبت ارجاع جدید',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _psychiatristNameController,
              textAlign: TextAlign.right,
              style: const TextStyle(fontFamily: DialogKit.font, fontSize: 14),
              decoration: kitInputDecoration(
                context,
                hintText: 'نام روانپزشک *',
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _psychiatristCenterController,
              textAlign: TextAlign.right,
              style: const TextStyle(fontFamily: DialogKit.font, fontSize: 14),
              decoration: kitInputDecoration(
                context,
                hintText: 'مرکز (اختیاری)',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
