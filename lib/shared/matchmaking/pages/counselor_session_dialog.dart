// lib/app/pages/matchmaking/widgets/counselor_session_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// جلسه مشاور: ایجاد / تکمیل / لغو جلسه.
// ساختار یکسان با psychiatric_result_dialog: kitInputDecoration + AdminPrimaryButton.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/permission_provider_new.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/matchmaking_form_widgets.dart';

Future<bool?> showCounselorSessionDialog(
  BuildContext context, {
  required int caseId,
  required String caseNumber,
  required String customerName,
  VoidCallback? onSuccess,
}) {
  final formKey = GlobalKey<_CounselorSessionBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: 'جلسه مشاور',
    subtitle: customerName.isNotEmpty
        ? '$customerName · پرونده $caseNumber'
        : 'پرونده $caseNumber',
    icon: Icons.event_outlined,
    width: 520,
    height: 600,
    body: _CounselorSessionBody(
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
      // دکمهٔ اصلی بسته به وضعیت جلسه: «ایجاد جلسه» (جلسه نیست/لغو شده)
      // یا «تکمیل جلسه» (در انتظار برگزاری + دسترسی ویرایش).
      Consumer<CaseProvider>(
        builder: (context, caseProvider, _) {
          final session = caseProvider.counselorSession;
          final isCreating = session == null || session.isCancelled;
          final permissions = PermissionCacheProvider.of(
            context,
            listen: false,
          );
          final canComplete = session != null &&
              session.isScheduled &&
              permissions.isLoaded &&
              permissions.canEdit('/matchmaking/cases');
          return AdminPrimaryButton(
            busy: busy,
            label: isCreating ? 'ایجاد جلسه' : 'تکمیل جلسه',
            enabled: isCreating || canComplete,
            onPressed: () => formKey.currentState?.submit(),
          );
        },
      ),
    ],
  );
}

class _CounselorSessionBody extends StatefulWidget {
  const _CounselorSessionBody({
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
  State<_CounselorSessionBody> createState() => _CounselorSessionBodyState();
}

class _CounselorSessionBodyState extends State<_CounselorSessionBody> {
  DateTime? _selectedDateTime;
  final TextEditingController _locationCtl = TextEditingController();
  final TextEditingController _noteCtl = TextEditingController();

  late PermissionCacheProvider _permissionProvider;

  bool get _canEdit {
    if (!_permissionProvider.isLoaded) return false;
    return _permissionProvider.canEdit('/matchmaking/cases');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permissionProvider = PermissionCacheProvider.of(context, listen: false);
  }

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  @override
  void dispose() {
    _locationCtl.dispose();
    _noteCtl.dispose();
    super.dispose();
  }

  Future<void> _loadSession() async {
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    await caseProvider.loadCounselorSession(
      caseId: widget.caseId,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );
  }

  /// اکشن اصلی دیالوگ: ایجاد جلسهٔ جدید یا تکمیل جلسهٔ در انتظار.
  Future<void> submit() async {
    if (widget.busy.value) return;

    final caseProvider = Provider.of<CaseProvider>(context, listen: false);
    final session = caseProvider.counselorSession;
    final isCreating = session == null || session.isCancelled;

    if (isCreating) {
      await _createSession();
    } else {
      await _completeSession();
    }
  }

  Future<void> _createSession() async {
    if (_selectedDateTime == null) {
      ToastService().showErrorGlobal('لطفاً تاریخ و زمان جلسه را انتخاب کنید');
      return;
    }
    if (_locationCtl.text.trim().isEmpty) {
      ToastService().showErrorGlobal('آدرس/محل جلسه الزامی است');
      return;
    }

    widget.busy.value = true;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    final success = await caseProvider.createCounselorSession(
      caseId: widget.caseId,
      scheduledAt: _selectedDateTime!,
      location: _locationCtl.text.trim(),
      note: _noteCtl.text.trim(),
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    widget.busy.value = false;

    if (success) {
      if (!mounted) return;
      ToastService().showSuccessGlobal('جلسه مشاور با موفقیت ایجاد شد');
      widget.onSuccess?.call();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      if (!mounted) return;
      ToastService().showErrorGlobal(
        caseProvider.submitError ?? 'خطا در ایجاد جلسه مشاور',
      );
    }
  }

  Future<void> _completeSession() async {
    widget.busy.value = true;

    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final caseProvider = Provider.of<CaseProvider>(context, listen: false);

    final session = caseProvider.counselorSession;
    if (session == null) {
      ToastService().showErrorGlobal('جلسه‌ای برای تکمیل وجود ندارد');
      widget.busy.value = false;
      return;
    }

    final success = await caseProvider.completeCounselorSession(
      sessionId: session.id,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );

    widget.busy.value = false;

    if (success) {
      if (!mounted) return;
      ToastService().showSuccessGlobal('جلسه مشاور با موفقیت تکمیل شد');
      widget.onSuccess?.call();
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      if (!mounted) return;
      ToastService().showErrorGlobal(
        caseProvider.submitError ?? 'خطا در تکمیل جلسه مشاور',
      );
    }
  }

  Future<void> _cancelSession() async {
    final confirm = await showAdminConfirm(
      context,
      title: 'لغو جلسه',
      message: 'آیا از لغو این جلسه مطمئن هستید؟',
      confirmLabel: 'لغو جلسه',
      danger: true,
      icon: Icons.cancel_outlined,
    );

    if (!mounted) return;

    if (confirm.confirmed) {
      widget.busy.value = true;

      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );
      final caseProvider = Provider.of<CaseProvider>(context, listen: false);

      final session = caseProvider.counselorSession;
      if (session == null) {
        ToastService().showErrorGlobal('جلسه‌ای برای لغو وجود ندارد');
        widget.busy.value = false;
        return;
      }

      final success = await caseProvider.cancelCounselorSession(
        sessionId: session.id,
        centerId: centerProvider.centerId,
        regionId: centerProvider.regionId,
      );

      widget.busy.value = false;

      if (success) {
        if (!mounted) return;
        ToastService().showSuccessGlobal('جلسه مشاور با موفقیت لغو شد');
        await _loadSession(); // دوباره لود کن تا استیت آپدیت شود
      } else {
        if (!mounted) return;
        ToastService().showErrorGlobal(
          caseProvider.submitError ?? 'خطا در لغو جلسه مشاور',
        );
      }
    }
  }

  Widget _buildCaseInfo() {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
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
                  widget.caseNumber,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),
                Text(
                  widget.customerName,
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
    );
  }

  Widget _buildSessionInfo(CaseProvider caseProvider) {
    final session = caseProvider.counselorSession;

    if (session == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.warning.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.warning.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: context.warning),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '⚠️ جلسه مشاور ایجاد نشده است',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.warning,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final statusColor = session.isCompleted
        ? context.success
        : session.isCancelled
        ? context.error
        : context.warning;

    final statusIcon = session.isCompleted
        ? Icons.check_circle_rounded
        : session.isCancelled
        ? Icons.cancel_rounded
        : Icons.schedule_rounded;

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
              Icon(statusIcon, color: statusColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  session.statusDisplay,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
              if (session.isScheduled && _canEdit)
                ValueListenableBuilder<bool>(
                  valueListenable: widget.busy,
                  builder: (context, isBusy, _) {
                    return KitSecondaryButton(
                      label: 'لغو جلسه',
                      icon: Icons.cancel_outlined,
                      width: 120,
                      height: 38,
                      fontSize: 13,
                      foregroundColor: context.error,
                      borderColor: context.error.withOpacity(0.4),
                      onPressed: isBusy ? null : _cancelSession,
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            'تاریخ برگزاری',
            DateHelper.toPersianDateTime(session.scheduledAt),
          ),
          if (session.heldAt != null)
            _buildInfoRow(
              'تاریخ برگزاری',
              DateHelper.toPersianDateTime(session.heldAt!),
            ),
          _buildInfoRow('برگزارکننده', session.heldBy?.fullName ?? 'نامشخص'),
          if (session.hasAssessment)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: context.success,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'فرم ارزیابی تکمیل شده است',
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 13,
                      color: context.success,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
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

  Widget _buildCreateForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 8),
        Text(
          'تاریخ و زمان جلسه:',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        MatchmakingDateField(
          label: 'تاریخ و زمان جلسه',
          icon: Icons.schedule_rounded,
          value: _selectedDateTime,
          onChanged: (dt) => setState(() => _selectedDateTime = dt),
        ),
        const SizedBox(height: 14),
        MatchmakingFormField(
          label: 'آدرس / محل جلسه',
          icon: Icons.location_on_rounded,
          controller: _locationCtl,
          hint: 'مثال: دفتر مرکزی...',
          maxLines: 2,
        ),
        const SizedBox(height: 14),
        MatchmakingFormField(
          label: 'توضیحات (اختیاری)',
          icon: Icons.notes_rounded,
          controller: _noteCtl,
          hint: 'مثال: هماهنگی انجام شد...',
          maxLines: 3,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_permissionProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Consumer<CaseProvider>(
      builder: (context, caseProvider, child) {
        final isLoading = caseProvider.isLoading;
        final showCreateForm = !isLoading &&
            (caseProvider.counselorSession == null ||
                caseProvider.counselorSession!.isCancelled);

        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ===== اطلاعات پرونده =====
              _buildCaseInfo(),
              const SizedBox(height: 16),

              // ===== اطلاعات جلسه =====
              if (isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else
                _buildSessionInfo(caseProvider),
              const SizedBox(height: 16),

              // ===== فرم ایجاد جلسه =====
              if (showCreateForm) _buildCreateForm(),
            ],
          ),
        );
      },
    );
  }
}
