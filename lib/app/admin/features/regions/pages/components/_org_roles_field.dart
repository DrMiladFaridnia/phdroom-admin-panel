// lib/app/pages/regions/components/_org_roles_field.dart
//
// بخش مشترک «نقش‌های این سازمان» در دیالوگ‌های مرکز و موسسه.
//
// دامنهٔ نمایش و ساخت، دقیقاً همان مرکز/موسسه‌ای است که دیالوگاش باز شده:
//   • مرکز  → (center_id=C, region_id=-1)
//   • موسسه → (center_id=-1, region_id=R)   یعنی نقش‌های خودِ موسسه
//
// چرا دو کانال دامنه؟ `center_id`/`region_id` در کوئری کانال **دامنهٔ نشست**
// است و لایه‌های دسترسی Django (CenterContextMixin → CenterAccessPermission +
// MenuPermission + وتوی اشتراک) همان را می‌سنجند؛ مقصد با کانال جداگانهٔ
// `for_center_id`/`for_region_id` می‌رود و خودِ بک‌اند با owns_scope تصمیم
// می‌کند که مدیر منطقه روی مراکز داخل منطقهٔ خودش و مدیر کل روی همهٔ دامنه‌ها
// اجازهٔ کار دارد. برای همین نقش‌های ساخته‌شدهٔ این بخش مستقیماً در dropdown
// «نقش مسئول» مراحلِ گردش‌کار همان دامنه می‌نشینند.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/app/admin/features/access_control/pages/role_form_dialog.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_org_workflow_field.dart';

class OrgRolesField extends StatefulWidget {
  const OrgRolesField({
    super.key,
    required this.centerId,
    required this.regionId,
    required this.requesterCenterId,
    required this.requesterRegionId,
    required this.entityLabel,
    this.entityName = '',
  });

  /// دامنهٔ مقصد: مرکز `(id, -1)` یا موسسه `(-1, id)`.
  final int centerId;
  final int regionId;

  /// دامنهٔ خودِ درخواست‌کننده (CenterProvider) — کانال دسترسی.
  final int requesterCenterId;
  final int requesterRegionId;

  /// 'مرکز' یا 'موسسه' — برای برچسب و متن‌ها.
  final String entityLabel;

  /// نام سازمان، برای پیام «نقش در دامنهٔ … ثبت می‌شود».
  final String entityName;

  @override
  State<OrgRolesField> createState() => _OrgRolesFieldState();
}

class _OrgRolesFieldState extends State<OrgRolesField> {
  final RoleService _service = RoleService();

  List<RoleModel> _roles = const [];
  int _total = 0;
  int _page = 1;
  bool _hasNext = false;

  bool _loading = true;
  bool _busy = false;
  String _error = '';

  /// یک‌بار در هر باز شدن دیالوگ؛ بازسازی زیردرخت (بنر دسترسی ↔ فرم) نباید
  /// همان درخواست را دوباره راه بینداند.
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _load(refresh: true);
  }

  Future<void> _load({bool refresh = false, int? page}) async {
    if (_started && _loading && !refresh) return;
    _started = true;
    final target = page ?? (refresh ? 1 : (_hasNext ? _page + 1 : _page));
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final result = await _service
          .getRoles(
            page: target,
            centerId: widget.requesterCenterId,
            regionId: widget.requesterRegionId,
            forCenterId: widget.centerId,
            forRegionId: widget.regionId,
          )
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      if (result['success'] != true) {
        setState(() {
          _loading = false;
          _error = _failureText(result);
        });
        return;
      }
      final rows = (result['results'] as List?) ?? const [];
      final fresh = rows.whereType<RoleModel>().toList();
      setState(() {
        _roles = page != null || refresh
            ? fresh
            : [..._roles, ...fresh];
        _page = target;
        _total = (result['count'] as num?)?.toInt() ?? _roles.length;
        _hasNext = result['hasNext'] == true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  /// ایجاد نقش در همان دامنهٔ سازمان — از خودِ دیالوگ ایجاد نقش.
  Future<void> _createRole() async {
    if (_busy) return;
    setState(() => _busy = true);
    final name = widget.entityName.trim();
    final scopeNote = 'نقش در دامنهٔ '
        '${name.isNotEmpty ? '${widget.entityLabel} «$name»' : widget.entityLabel}'
        ' ثبت می‌شود — همان دامنه‌ای که گردش‌کار اختصاصی این '
        '${widget.entityLabel} از آن نقش استفاده می‌کند.';
    try {
      await showRoleFormDialog(
        context,
        centerId: widget.centerId,
        regionId: widget.regionId,
        scopeNote: scopeNote,
        onSuccess: () {},
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    await _load(refresh: true);
  }

  Future<void> _editRole(RoleModel role) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await showRoleFormDialog(
        context,
        role: role,
        centerId: widget.centerId,
        regionId: widget.regionId,
        scopeNote: 'این نقش در دامنهٔ ${widget.entityLabel} است.',
        onSuccess: () {},
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    await _load(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel('نقش‌های ${widget.entityLabel}'),
        if (_loading && _roles.isEmpty)
          const _RolesSpinner()
        else if (_error.isNotEmpty && _roles.isEmpty)
          _buildError()
        else
          _buildCard(),
      ],
    );
  }

  Widget _buildError() {
    return _NoticeCard(
      icon: Icons.error_outline_rounded,
      title: 'خواندن نقش‌ها ناموفق بود',
      body: _error,
      action: _busy
          ? null
          : OrgActionButton(
              label: 'تلاش دوباره',
              icon: Icons.refresh_rounded,
              onPressed: () => _load(refresh: true),
            ),
    );
  }

  Widget _buildCard() {
    if (_roles.isEmpty) {
      return _NoticeCard(
        icon: Icons.admin_panel_settings_outlined,
        title: 'این ${widget.entityLabel} هنوز نقشی ندارد',
        body: 'برای اینکه مراحلِ گردش‌کار اختصاصی این ${widget.entityLabel} '
            'به کسی ارجاع داده شود، حداقل یک نقش در همین دامنه بسازید.',
        action: OrgActionButton(
          label: 'ایجاد نقش',
          icon: Icons.person_add_alt_1_rounded,
          busy: _busy,
          onPressed: _createRole,
        ),
      );
    }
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
                Icons.shield_outlined,
                size: 18,
                color: Color(0xFF2C3E50),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${DialogKit.fa(_total)} نقش در دامنهٔ این ${widget.entityLabel}',
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final r in _roles) _RoleChip(role: r, onTap: () => _editRole(r))],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OrgActionButton(
                label: 'ایجاد نقش',
                icon: Icons.person_add_alt_1_rounded,
                busy: _busy,
                onPressed: _createRole,
              ),
              if (_hasNext)
                OrgActionButton(
                  label: 'نمایش بیشتر',
                  icon: Icons.expand_more_rounded,
                  busy: _loading,
                  onPressed: () => _load(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 📌 اجزای نمایشی
// ============================================================

class _RolesSpinner extends StatelessWidget {
  const _RolesSpinner();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.4),
        ),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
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
                child: Icon(icon, size: 18, color: DialogKit.noticeText),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: DialogKit.noticeText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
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
          if (action != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: action!,
            ),
          ],
        ],
      ),
    );
  }
}

/// تراشهٔ یک نقش — با کلیک، همان دیالوگ ویرایش نقش در همان دامنه باز می‌شود.
class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.role, required this.onTap});

  final RoleModel role;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final inactive = !role.isActive;
    final fg = inactive ? DialogKit.muted : const Color(0xFF2C3E50);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: (inactive ? DialogKit.muted : DialogKit.toggleOn)
              .withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          border: Border.all(color: DialogKit.cardBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.person_outline_rounded, size: 15, color: fg),
            const SizedBox(width: 6),
            Text(
              role.name,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            if (role.code.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                role.code,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 10.5,
                  color: DialogKit.muted,
                ),
              ),
            ],
            if (role.isWorkflowBound) ...[
              const SizedBox(width: 6),
              Text(
                '${DialogKit.fa(role.workflowStepCount)} مرحله',
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: DialogKit.muted,
                ),
              ),
            ],
            if (inactive || role.isColleague) ...[
              const SizedBox(width: 6),
              Text(
                inactive ? 'غیرفعال' : 'همکار',
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: DialogKit.required,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// پیام خطای سرویس نقش (Map) — همان کلیدهایی که RoleService پر می‌کند.
String _failureText(Map<String, dynamic> result) {
  final raw = result['error'] ?? result['message'];
  if (raw is Map) {
    return (raw['message'] ?? raw['detail'] ?? raw['code'] ?? '')
        .toString()
        .trim();
  }
  final text = (raw ?? '').toString().trim();
  return text.isEmpty ? 'خواندن نقش‌ها ناموفق بود' : text;
}
