// دیالوگ مشترک ایجاد جلسهٔ پرونده (CaseSession)
// برای جلسات اضافهٔ مشاور، جلسه بالینی و جلسات تب پرونده.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/matchmaking/services/session_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/matchmaking_form_widgets.dart';

/// نمایش دیالوگ ایجاد جلسهٔ پرونده.
///
/// [sessionType] اگر داده شود، نوع جلسه قفل می‌شود (مثلاً فقط `counselor`).
Future<bool?> showCreateCaseSessionDialog(
  BuildContext context, {
  required int caseId,
  String? caseNumber,
  String? sessionType,
  String title = 'زمان‌بندی جلسه جدید',
  VoidCallback? onSuccess,
}) {
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_CreateCaseSessionBodyState>();
  return showAdminDialog<bool>(
    context,
    title: title,
    subtitle: (caseNumber == null || caseNumber.isEmpty)
        ? null
        : 'پرونده $caseNumber',
    icon: Icons.event_available_rounded,
    width: 560,
    height: 640,
    body: _CreateCaseSessionBody(
      key: formKey,
      busy: busy,
      caseId: caseId,
      lockedSessionType: sessionType,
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
        label: 'ثبت جلسه',
        icon: Icons.event_available_rounded,
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _CreateCaseSessionBody extends StatefulWidget {
  const _CreateCaseSessionBody({
    super.key,
    required this.busy,
    required this.caseId,
    this.lockedSessionType,
    this.onSuccess,
  });

  final ValueNotifier<bool> busy;
  final int caseId;
  final String? lockedSessionType;
  final VoidCallback? onSuccess;

  @override
  State<_CreateCaseSessionBody> createState() => _CreateCaseSessionBodyState();
}

class _CreateCaseSessionBodyState extends State<_CreateCaseSessionBody> {
  final SessionService _sessionService = SessionService();
  DateTime? _selectedDateTime;
  final _locationCtl = TextEditingController();
  final _noteCtl = TextEditingController();

  static const _sessionTypes = {
    'counselor': 'مشاور',
    'mediator': 'واسط',
    'clinical': 'بالینی',
  };

  late String _selectedType =
      widget.lockedSessionType ?? 'counselor';

  @override
  void dispose() {
    _locationCtl.dispose();
    _noteCtl.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    if (_selectedDateTime == null) {
      ToastService().showErrorGlobal('لطفاً زمان جلسه را انتخاب کنید');
      return;
    }
    final location = _locationCtl.text.trim();
    if (location.isEmpty) {
      ToastService().showErrorGlobal('آدرس/محل جلسه الزامی است');
      return;
    }

    widget.busy.value = true;
    final center = Provider.of<CenterProvider>(context, listen: false);
    final result = await _sessionService.createCaseSession(
      caseId: widget.caseId,
      sessionType: _selectedType,
      scheduledAt: _selectedDateTime?.toIso8601String(),
      location: location,
      note: _noteCtl.text.trim(),
      centerId: center.centerId,
      regionId: center.regionId,
    );
    widget.busy.value = false;
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('جلسه با موفقیت ایجاد شد');
      widget.onSuccess?.call();
      Navigator.of(context, rootNavigator: true).pop(true);
    } else {
      ToastService().showErrorGlobal(
        result['error'] as String? ?? 'خطا در ایجاد جلسه',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final typeLocked = widget.lockedSessionType != null;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!typeLocked) ...[
            Text(
              'نوع جلسه',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 17,
                fontWeight: FontWeight.w800,
                height: 1.4,
                color: p.primary500,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _selectedType,
              isExpanded: true,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14,
                color: p.onSurface,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: p.inputBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: p.primary500, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
              ),
              items: _sessionTypes.entries
                  .map(
                    (e) => DropdownMenuItem(
                      value: e.key,
                      child: Text(
                        e.value,
                        style: const TextStyle(fontFamily: 'Vazirmatn'),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedType = v);
              },
            ),
            const SizedBox(height: 14),
          ] else ...[
            Text(
              'نوع جلسه: ${_sessionTypes[_selectedType] ?? _selectedType}',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
          ],
          MatchmakingDateField(
            label: 'زمان جلسه',
            icon: Icons.schedule_rounded,
            value: _selectedDateTime,
            onChanged: (dt) => setState(() => _selectedDateTime = dt),
          ),
          const SizedBox(height: 14),
          MatchmakingFormField(
            label: 'آدرس / محل جلسه',
            icon: Icons.location_on_rounded,
            controller: _locationCtl,
            hint: 'مثال: دفتر مرکزی، طبقه ۲...',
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
      ),
    );
  }
}
