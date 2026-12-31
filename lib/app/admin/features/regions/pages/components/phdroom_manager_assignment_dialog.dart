import 'package:flutter/material.dart';
import 'package:smart_admin_app/app/services/services/phdroom_institute_manager_service.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/user_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

/// Uses the existing central admin modal kit. No local role or scope is granted.
Future<bool?> showPhdRoomManagerAssignmentDialog(
  BuildContext context, {
  required int instituteId,
  required String instituteName,
  int? currentManagerId,
}) async {
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_ManagerAssignmentFormState>();
  try {
    return await showAdminDialog<bool>(
      context,
      title: 'تعیین مدیر مؤسسه',
      subtitle: instituteName,
      icon: Icons.manage_accounts_outlined,
      width: 760,
      height: 640,
      body: _ManagerAssignmentForm(
        key: formKey,
        instituteId: instituteId,
        currentManagerId: currentManagerId,
        busy: busy,
      ),
      actions: [
        ValueListenableBuilder<bool>(
          valueListenable: busy,
          builder: (_, saving, __) => KitSecondaryButton(
            label: 'انصراف',
            onPressed: saving ? null : () => Navigator.of(context, rootNavigator: true).pop(false),
          ),
        ),
        AdminPrimaryButton(
          busy: busy,
          label: 'ثبت مدیر',
          onPressed: () => formKey.currentState?.submit(),
        ),
      ],
    );
  } finally { busy.dispose(); }
}

class _ManagerAssignmentForm extends StatefulWidget {
  const _ManagerAssignmentForm({
    super.key,
    required this.instituteId,
    required this.currentManagerId,
    required this.busy,
  });
  final int instituteId;
  final int? currentManagerId;
  final ValueNotifier<bool> busy;
  @override
  State<_ManagerAssignmentForm> createState() => _ManagerAssignmentFormState();
}

class _ManagerAssignmentFormState extends State<_ManagerAssignmentForm> {
  final _form = GlobalKey<FormState>();
  final _service = PhdRoomInstituteManagerService();
  final _userService = UserService();
  final _first = TextEditingController(), _last = TextEditingController(),
      _phone = TextEditingController(), _national = TextEditingController(),
      _email = TextEditingController(), _query = TextEditingController();
  bool _newAccount = true, _searching = false;
  List<UserModel> _candidates = [];
  int? _selected;
  String? _error;
  int _searchVersion = 0;

  String _digits(String value) => value.trim().replaceAllMapped(
      RegExp('[۰-۹٠-٩]'), (m) => ((m[0]!.codeUnitAt(0) >= 0x06f0
          ? m[0]!.codeUnitAt(0) - 0x06f0
          : m[0]!.codeUnitAt(0) - 0x0660)).toString());

  Future<void> _search() async {
    if (_searching || widget.busy.value) return;
    final version = ++_searchVersion;
    setState(() { _searching = true; _error = null; });
    try {
      final result = await _userService.getUsers(
        page: 1, pageSize: 100, query: _query.text.trim(),
        centerId: -1, regionId: widget.instituteId,
      );
      if (!mounted || version != _searchVersion) return;
      if (result['success'] != true) {
        setState(() { _error = 'دریافت فهرست کاربران مؤسسه انجام نشد.'; });
        return;
      }
      final candidates = (result['results'] as List? ?? const [])
          .whereType<UserModel>().where((u) => u.isActive && !u.isSuperuser).toList();
      setState(() {
        _candidates = candidates;
        _selected = candidates.any((u) => u.id == _selected)
            ? _selected : candidates.any((u) => u.id == widget.currentManagerId)
                ? widget.currentManagerId : null;
      });
    } catch (_) {
      if (mounted && version == _searchVersion) setState(() { _error = 'ارتباط با سرور برقرار نشد.'; });
    } finally {
      if (mounted && version == _searchVersion) setState(() { _searching = false; });
    }
  }

  void _reportFailure(String message) {
    if (!mounted) return;
    setState(() { _error = message; });
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> submit() async {
    if (widget.busy.value || _searching) return;
    if (_newAccount && !(_form.currentState?.validate() ?? false)) return;
    if (!_newAccount && _selected == null) {
      setState(() { _error = 'ابتدا یک حساب از همین مؤسسه انتخاب کنید.'; });
      return;
    }
    setState(() { _error = null; });
    widget.busy.value = true;
    try {
      if (_newAccount) {
        await _service.createAndAssign(
          instituteId: widget.instituteId,
          firstName: _first.text.trim(), lastName: _last.text.trim(),
          phone: _digits(_phone.text), nationalId: _digits(_national.text),
          email: _email.text.trim(),
        );
      } else {
        await _service.assignExisting(instituteId: widget.instituteId, userId: _selected!);
      }
      if (!mounted) return;
      widget.busy.value = false;
      Navigator.of(context, rootNavigator: true).pop(true);
    } on PhdRoomManagerException catch (e) {
      _reportFailure(e.message);
    } catch (_) {
      _reportFailure('ثبت مدیر انجام نشد. دوباره تلاش کنید.');
    } finally {
      if (mounted && widget.busy.value) widget.busy.value = false;
    }
  }

  @override
  void dispose() {
    _searchVersion++;
    for (final c in [_first,_last,_phone,_national,_email,_query]) { c.dispose(); }
    super.dispose();
  }

  Widget _field(TextEditingController c, String label, {
    bool isRequired = true, TextInputType? type, IconData? icon,
    String? hint, bool ltr = false, String? Function(String?)? validator,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        KitFieldLabel(label, required: isRequired),
        TextFormField(
          controller: c, keyboardType: type,
          textDirection: ltr ? TextDirection.ltr : null,
          textAlign: TextAlign.start,
          style: AdminText.ts(AdminText.field, FontWeight.w600, colors.onSurface),
          decoration: InputDecoration(
            hintText: hint, prefixIcon: icon == null ? null : Icon(icon, size: 20),
            filled: true, fillColor: colors.surfaceContainerLowest,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(AdminTokens.radiusSm)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
              borderSide: BorderSide(color: colors.outlineVariant),
            ),
          ),
          validator: validator ?? (value) => isRequired && (value ?? '').trim().isEmpty
              ? 'این فیلد ضروری است.' : null,
        ),
      ]),
    );
  }

  Widget _modeOption({required bool create, required IconData icon,
    required String title, required String detail, required bool saving}) {
    final colors = Theme.of(context).colorScheme;
    final selected = _newAccount == create;
    void choose() {
      if (saving || selected) return;
      setState(() { _newAccount = create; _error = null; });
      if (!create && _candidates.isEmpty) _search();
    }
    return Semantics(selected: selected, button: true, child: Material(
      color: selected ? colors.primary.withValues(alpha: .065) : colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AdminTokens.radius),
        side: BorderSide(color: selected ? colors.primary : colors.outlineVariant)),
      child: InkWell(
        borderRadius: BorderRadius.circular(AdminTokens.radius),
        onTap: saving ? null : choose,
        child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
          Container(width: 42, height: 42,
            decoration: BoxDecoration(color: colors.primary.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(AdminTokens.radiusSm)),
            child: Icon(icon, color: colors.primary)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: AdminText.ts(AdminText.cell, FontWeight.w800, colors.onSurface)),
            const SizedBox(height: 4),
            Text(detail, style: AdminText.ts(AdminText.sectionHelp, FontWeight.w500, colors.onSurfaceVariant)),
          ])),
          const SizedBox(width: 8),
          Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            color: selected ? colors.primary : colors.outline, size: 21),
        ])),
      ),
    ));
  }

  Widget _pair(Widget first, Widget second) => LayoutBuilder(builder: (_, box) {
    if (box.maxWidth < 480) return Column(children: [first, const SizedBox(height: 8), second]);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: first), const SizedBox(width: 12), Expanded(child: second),
    ]);
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), colors = theme.colorScheme;
    return ValueListenableBuilder<bool>(
      valueListenable: widget.busy,
      builder: (context, saving, _) => IgnorePointer(
        ignoring: saving,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: .06),
                  borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
                  border: Border.all(color: colors.primary.withValues(alpha: .16)),
                ),
                padding: const EdgeInsets.all(16),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  CircleAvatar(backgroundColor: colors.primary.withValues(alpha: .1),
                    foregroundColor: colors.primary, child: const Icon(Icons.shield_outlined)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('دسترسی محدود به همین مؤسسه',
                      style: AdminText.ts(AdminText.cardTitle, FontWeight.w800, colors.onSurface)),
                    const SizedBox(height: 4),
                    Text('مدیر بعد از ورود به اپ PhD Room، فقط مؤسسهٔ خودش را مدیریت می‌کند. رمز یا کد ورود به جای او تعیین نمی‌شود.',
                      style: AdminText.ts(AdminText.sectionHelp, FontWeight.w500, colors.onSurfaceVariant)),
                  ])),
                ]),
              ),
              const SizedBox(height: 18),
              Text('روش تعیین مدیر', style: AdminText.ts(AdminText.sectionTitle, FontWeight.w800, colors.onSurface)),
              const SizedBox(height: 10),
              _pair(
                _modeOption(create: true, icon: Icons.person_add_alt_1_outlined,
                  title: 'ایجاد حساب مدیر', detail: 'ثبت مشخصات حساب جدید', saving: saving),
                _modeOption(create: false, icon: Icons.manage_accounts_outlined,
                  title: 'انتخاب حساب موجود', detail: 'از کاربران همین مؤسسه', saving: saving),
              ),
              const SizedBox(height: 16),
              Text(_newAccount ? 'مشخصات مدیر' : 'حساب مدیر مؤسسه',
                style: AdminText.ts(AdminText.sectionTitle, FontWeight.w800, colors.onSurface)),
              const SizedBox(height: 12),
              if (_newAccount) ...[
                _pair(_field(_first, 'نام', icon: Icons.person_outline, type: TextInputType.name),
                  _field(_last, 'نام خانوادگی', icon: Icons.person_outline, type: TextInputType.name)),
                _pair(_field(_phone, 'شماره همراه', icon: Icons.phone_outlined, ltr: true,
                    type: TextInputType.phone, hint: '۰۹xxxxxxxxx',
                    validator: (v) => RegExp(r'^09[0-9]{9}$').hasMatch(_digits(v ?? '')) ? null : 'شماره همراه معتبر وارد کنید.'),
                  _field(_national, 'کد ملی', icon: Icons.badge_outlined, ltr: true,
                    type: TextInputType.number,
                    validator: (v) => RegExp(r'^[0-9]{10}$').hasMatch(_digits(v ?? '')) ? null : 'کد ملی ۱۰ رقمی وارد کنید.')),
                _field(_email, 'ایمیل (اختیاری)', icon: Icons.mail_outline, isRequired: false,
                  ltr: true, type: TextInputType.emailAddress),
              ] else ...[
                KitFieldLabel('جست‌وجوی کاربر همین مؤسسه'),
                TextField(controller: _query, onSubmitted: (_) => _search(),
                    decoration: InputDecoration(hintText: 'نام یا نام کاربری',
                      filled: true, fillColor: colors.surfaceContainerLowest,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(AdminTokens.radiusSm)),
                      suffixIcon: IconButton(
                        onPressed: _searching ? null : _search, icon: const Icon(Icons.search_rounded),
                        tooltip: 'جست‌وجو'))),
                const SizedBox(height: 12),
                if (_searching) const LinearProgressIndicator()
                else if (_candidates.isEmpty && _error == null)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(border: Border.all(color: colors.outlineVariant),
                      borderRadius: BorderRadius.circular(AdminTokens.radiusSm)),
                    child: Text('حساب فعالی در این مؤسسه پیدا نشد. می‌توانید حساب مدیر را ایجاد کنید.',
                      style: AdminText.ts(AdminText.sectionHelp, FontWeight.w500, colors.onSurfaceVariant)),
                  )
                else if (_candidates.isNotEmpty) ...[
                  KitFieldLabel('حساب مدیر', required: true),
                  DropdownButtonFormField<int>(
                    key: ValueKey((_selected, _candidates.length)),
                    isExpanded: true, initialValue: _selected,
                    decoration: InputDecoration(filled: true, fillColor: colors.surfaceContainerLowest,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(AdminTokens.radiusSm))),
                    items: [for (final u in _candidates) DropdownMenuItem(value: u.id,
                      child: Text(u.fullName ?? u.username, overflow: TextOverflow.ellipsis))],
                    onChanged: (id) => setState(() { _selected = id; _error = null; }),
                  ),
                ],
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                Semantics(liveRegion: true, child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: colors.errorContainer.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(AdminTokens.radiusSm)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.error_outline, size: 20, color: colors.error),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: theme.textTheme.bodyMedium?.copyWith(color: colors.error))),
                  ]),
                )),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
