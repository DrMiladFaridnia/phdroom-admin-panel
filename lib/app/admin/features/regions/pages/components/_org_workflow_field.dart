// lib/app/pages/regions/components/_org_workflow_field.dart
//
// بخش مشترک «گردش‌کار اختصاصی» دیالوگ‌های سازمانی (مرکز و موسسه).
//
// دامنهٔ مقصد با همان sentinel پروژه بیان می‌شود:
//   • مرکز   → (center_id=مرکز, region_id=-1)
//   • موسسه → (center_id=-1,    region_id=منطقه)   یعنی گردش‌کار به خودش ارجاع
//     می‌دهد، نه به هیچ مرکز زیرمجموعه‌ای.
//
// نکتهٔ کلیدی که باگ «همیشه در حال لود» را می‌بندد: `center_id`/`region_id` در
// کوئری کانال **دامنهٔ نشست** است و لایه‌های دسترسی Django (`CenterContextMixin` →
// CenterAccessPermission + MenuPermission + وتوی اشتراک) دقیقاً همان را می‌سنجند.
// اگر دیالوگ دامنهٔ رکوردِ مقصد را آن‌جا بفرستد، مدیر کل/منطقهٔ غیرسوپریوزر ۴۰۳
// می‌گیرد (سوپریوزر رد می‌شود و باگ دیده نمی‌شد). پس نشست = خودِ کاربر
// (CenterProvider) و مقصد = کانال جداگانهٔ `for_center_id`/`for_region_id`.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/matchmaking/models/workflow_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/services/workflow_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/app/admin/features/matchmaking/pages/workflow/workflow_steps_dialog.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_org_workflow_setup_dialog.dart';

// ============================================================
// 📌 حالت «ایجاد»: دکمهٔ انتخاب مراحل گردش‌کار اختصاصی
// ============================================================

/// کارت توضیحی + دکمهٔ «انتخاب مراحل گردش‌کار اختصاصی» در فرم ایجاد.
///
/// اینجا عمداً هیچ تیکی وجود ندارد: ساختن گردش‌کار اختصاصی یک تصمیم
/// با دیالوگ است. [onPick] همان دیالوگ مشترک را باز می‌کند و نتیجه در [plan]
/// نگه داشته می‌شود. چون پیش از ذخیره دامنه‌ای برای نقش وجود ندارد، آن
/// دیالوگ فقط مرحله‌ها را می‌سنجد و درست پس از ذخیرهٔ رکورد همین دیالوگ با
/// دامنهٔ واقعی باز می‌شود تا نقش هر مرحله انتخاب و گردش‌کار ساخته شود.
class OrgWorkflowCreateField extends StatelessWidget {
  const OrgWorkflowCreateField({
    super.key,
    required this.entityLabel,
    required this.plan,
    required this.onPick,
    required this.onClear,
  });

  /// 'مرکز' یا 'موسسه' — همان واژه‌ای که در سراسر دیالوگ استفاده می‌شود.
  final String entityLabel;

  /// null یعنی کاربر هنوز گردش‌کار اختصاصی نخواسته؛ این [entityLabel] از
  /// گردش‌کار مدیریت کل ارث می‌برد.
  final List<OrgWorkflowStepPlan>? plan;

  /// باز کردن دیالوگ انتخاب مراحل (حالت deferred — رکورد هنوز شناسه ندارد).
  final VoidCallback onPick;

  /// بی‌اثر کردن انتخاب (بازگشت به ارث‌بری).
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final picked = plan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel('گردش‌کار $entityLabel'),
        picked == null ? _buildNotice() : _buildPicked(picked),
      ],
    );
  }

  Widget _buildNotice() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DialogKit.noticeBg,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: DialogKit.noticeBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.account_tree_outlined,
                  size: 18,
                  color: DialogKit.noticeText,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'گردش‌کار اختصاصی',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: DialogKit.noticeText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'به‌طور پیش‌فرض این $entityLabel از گردش‌کار مدیریت کل ارث '
                      'می‌برد. اگر مسیر خودش را می‌خواهد، با دکمهٔ زیر مرحله‌های '
                      'گردش‌کار اختصاصی‌اش را انتخاب کنید؛ پس از ذخیرهٔ '
                      '$entityLabel، همان‌جا نقش مسئول هر مرحله هم انتخاب می‌شود.',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 11.5,
                        color: DialogKit.noticeText.withValues(alpha: 0.85),
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OrgActionButton(
              label: 'انتخاب مراحل گردش‌کار اختصاصی',
              icon: Icons.playlist_add_check_rounded,
              onPressed: onPick,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPicked(List<OrgWorkflowStepPlan> steps) {
    final off = steps.where((s) => !s.enabled).toList();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: DialogKit.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_tree_rounded,
                size: 18,
                color: DialogKit.toggleOn,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'گردش‌کار اختصاصی: ${DialogKit.fa(steps.length)} مرحله',
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            off.isEmpty
                ? 'همهٔ مرحله‌ها فعال‌اند · نقش مسئول پس از ذخیرهٔ '
                      '$entityLabel انتخاب می‌شود'
                : '${DialogKit.fa(off.length)} مرحله خاموش: '
                      '${off.map((s) => s.featureTitle).join('، ')} · '
                      'نقش مسئول پس از ذخیرهٔ $entityLabel انتخاب می‌شود',
            style: const TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 11.5,
              color: DialogKit.muted,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OrgActionButton(
                label: 'تغییر مرحله‌ها',
                icon: Icons.edit_note_rounded,
                onPressed: onPick,
              ),
              OrgActionButton(
                label: 'لغو گردش‌کار اختصاصی',
                icon: Icons.close_rounded,
                danger: true,
                onPressed: onClear,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 📌 بخش مدیریت گردش‌کار اختصاصی یک دامنه (در حالت ویرایش)
// ============================================================

class OrgWorkflowField extends StatefulWidget {
  const OrgWorkflowField({
    super.key,
    required this.centerId,
    required this.regionId,
    required this.requesterCenterId,
    required this.requesterRegionId,
    required this.entityLabel,
    required this.workflowTitle,
  });

  /// دامنهٔ مقصد: مرکز `(id, -1)` یا موسسه `(-1, id)`.
  final int centerId;
  final int regionId;

  /// دامنهٔ خودِ درخواست‌کننده (CenterProvider) — کانال دسترسی.
  final int requesterCenterId;
  final int requesterRegionId;

  /// 'مرکز' یا 'موسسه' — برای برچسب و متن‌ها.
  final String entityLabel;

  /// عنوان گردش‌کاری که با دکمهٔ «ایجاد گردش‌کار اختصاصی» ساخته می‌شود.
  final String workflowTitle;

  @override
  State<OrgWorkflowField> createState() => _OrgWorkflowFieldState();
}

class _OrgWorkflowFieldState extends State<OrgWorkflowField> {
  final WorkflowAdminService _service = WorkflowAdminService();

  WorkflowModel? _active;
  bool _loading = true;
  bool _busy = false;
  String _error = '';

  /// یک‌بار در هر باز شدن دیالوگ؛ بازسازی زیردرخت (بنر دسترسی ↔ فرم) نباید
  /// همان درخواست را دوباره راه بینداند.
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// گردش‌کار اختصاصیِ فعالِ دامنهٔ مقصد را می‌خواند: نشست = دامنهٔ خودِ کاربر،
  /// مقصد = کانال for_*. اگر فعالی در دامنهٔ مقصد نبود، آن دامنه از مدیریت کل
  /// ارث می‌برد.
  Future<void> _load() async {
    if (_started && _loading) return;
    _started = true;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final rows = await _service
          .list(
            centerId: widget.requesterCenterId,
            regionId: widget.requesterRegionId,
            forCenterId: widget.centerId,
            forRegionId: widget.regionId,
          )
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      final actives = rows
          .where((w) =>
              w.isActive &&
              w.centerId == widget.centerId &&
              w.regionId == widget.regionId)
          .toList();
      setState(() {
        _active = actives.isEmpty ? null : actives.first;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  /// دیالوگ مشترک گردش‌کار اختصاصی: اگر دامنه گردش‌کار ندارد می‌سازدش، و اگر
  /// دارد نقش مسئول هر مرحله را انتخاب/ذخیره می‌کند. هیچ نوشتنی بی‌دیالوگ
  /// انجام نمی‌شود (کاری با تیک یا تکلیک نداریم).
  Future<void> _openSetup() async {
    final hadWorkflow = _active != null;
    final res = await showOrgWorkflowSetupDialog(
      context,
      deferred: false,
      centerId: widget.centerId,
      regionId: widget.regionId,
      requesterCenterId: widget.requesterCenterId,
      requesterRegionId: widget.requesterRegionId,
      entityLabel: widget.entityLabel,
      workflowTitle: widget.workflowTitle,
      existing: _active,
    );
    if (!mounted) return;
    if (res?.saved == true) {
      ToastService().showSuccessGlobal(
        hadWorkflow
            ? 'مرحله‌ها و نقش‌های گردش‌کار این ${widget.entityLabel} به‌روز شد'
            : 'گردش‌کار اختصاصی این ${widget.entityLabel} ساخته شد',
      );
    }
    await _load();
  }

  Future<void> _manageSteps() async {
    final w = _active;
    if (w == null) return;
    final changed = await showWorkflowStepsDialog(
      context,
      workflowId: w.id,
      centerId: widget.requesterCenterId,
      regionId: widget.requesterRegionId,
      forCenterId: widget.centerId,
      forRegionId: widget.regionId,
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _deactivate() async {
    final w = _active;
    if (w == null) return;
    final r = await showAdminConfirm(
      context,
      title: 'غیرفعال کردن گردش‌کار اختصاصی',
      message:
          'پس از غیرفعال شدن، پرونده‌های تازهٔ این ${widget.entityLabel} از '
          'گردش‌کار مدیریت کل ارث می‌برند. پرونده‌های جاری روی همین گردش‌کار '
          'می‌مانند.',
      confirmLabel: 'غیرفعال کن',
      danger: true,
      icon: Icons.power_settings_new_rounded,
    );
    if (!r.confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await _service
          .deactivate(
            w.id,
            centerId: widget.requesterCenterId,
            regionId: widget.requesterRegionId,
          )
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      ToastService().showSuccessGlobal(
        'گردش‌کار اختصاصی غیرفعال شد؛ این ${widget.entityLabel} از مدیریت کل ارث می‌برد',
      );
      await _load();
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ToastService().showErrorGlobal(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ToastService().showErrorGlobal(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel('گردش‌کار ${widget.entityLabel}'),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            ),
          )
        else if (_error.isNotEmpty)
          _buildError()
        else if (_active != null)
          _buildActive()
        else
          _buildInherited(),
      ],
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DialogKit.noticeBg,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: DialogKit.noticeBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _error,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.noticeText,
              ),
            ),
          ),
          TextButton(
            onPressed: _busy ? null : _load,
            child: const Text('تلاش دوباره'),
          ),
        ],
      ),
    );
  }

  Widget _buildInherited() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DialogKit.noticeBg,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: DialogKit.noticeBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.call_merge_rounded,
                  size: 18,
                  color: DialogKit.noticeText,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ارث‌بری از گردش‌کار مدیریت کل',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: DialogKit.noticeText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'این ${widget.entityLabel} گردش‌کار اختصاصی ندارد و '
                      'پرونده‌هایش از گردش‌کار مدیریت کل پیش می‌روند. برای '
                      'شخصی‌سازی مسیرِ همین ${widget.entityLabel} یک گردش‌کار '
                      'اختصاصی بسازید.',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 11.5,
                        color: DialogKit.noticeText.withValues(alpha: 0.85),
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OrgActionButton(
              label: 'ایجاد گردش‌کار اختصاصی',
              icon: Icons.add_circle_outline_rounded,
              onPressed: _openSetup,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActive() {
    final w = _active!;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: DialogKit.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.account_tree_rounded,
                size: 18,
                color: DialogKit.toggleOn,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  w.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: DialogKit.toggleOn.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'فعال',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: DialogKit.toggleOn,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${DialogKit.fa(w.enabledCount)} مرحلهٔ فعال از ${DialogKit.fa(w.steps.length)}'
            '${w.inUse ? ' · در حال استفاده توسط پرونده‌ها' : ''}',
            style: const TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 11.5,
              color: DialogKit.muted,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OrgActionButton(
                label: 'انتخاب نقش مراحل',
                icon: Icons.admin_panel_settings_rounded,
                onPressed: _openSetup,
              ),
              OrgActionButton(
                label: 'مدیریت مراحل',
                icon: Icons.linear_scale_rounded,
                busy: _busy,
                onPressed: _manageSteps,
              ),
              OrgActionButton(
                label: 'غیرفعال کردن و ارث‌بری',
                icon: Icons.power_settings_new_rounded,
                busy: _busy,
                danger: true,
                onPressed: _deactivate,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// دکمهٔ کوچکِ اکشن‌های بخش‌های سازمانی (گردش‌کار و نقش‌ها) — هم‌سبک با
/// فیلدهای دیالوگ.
class OrgActionButton extends StatelessWidget {
  const OrgActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.busy = false,
    this.danger = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool busy;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? DialogKit.required : DialogKit.close;
    return SizedBox(
      height: 36,
      child: ElevatedButton.icon(
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withValues(alpha: 0.1),
          foregroundColor: color,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          ),
        ),
        icon: busy
            ? SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              )
            : Icon(icon, size: 16),
        label: Text(
          label,
          style: const TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
