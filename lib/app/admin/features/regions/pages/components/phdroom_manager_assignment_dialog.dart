import 'package:flutter/material.dart';
import 'package:smart_admin_app/app/services/services/phdroom_institute_manager_service.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/user_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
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
      width: 620,
      height: 610,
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

  Widget _field(TextEditingController c, String label, {bool isRequired = true, TextInputType? type,
      String? Function(String?)? validator}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: c, keyboardType: type,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      validator: validator ?? (value) => isRequired && (value ?? '').trim().isEmpty ? 'این فیلد ضروری است.' : null,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                decoration: BoxDecoration(color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.all(14),
                child: Text('مدیر بعد از ورود به اپ PhD Room، فقط مؤسسهٔ خودش را مدیریت می‌کند. رمز یا کد ورود به جای او تعیین نمی‌شود.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10, runSpacing: 8,
                children: [
                  ChoiceChip(label: const Text('ایجاد حساب مدیر'), selected: _newAccount,
                    onSelected: (_) { setState(() { _newAccount = true; _error = null; }); }),
                  ChoiceChip(label: const Text('انتخاب حساب موجود'), selected: !_newAccount,
                    onSelected: (_) { setState(() { _newAccount = false; _error = null; }); if (_candidates.isEmpty) _search(); }),
                ],
              ),
              const SizedBox(height: 16),
              if (_newAccount) ...[
                _field(_first, 'نام'),
                _field(_last, 'نام خانوادگی'),
                _field(_phone, 'شماره همراه', type: TextInputType.phone,
                    validator: (v) => RegExp(r'^09[0-9]{9}$').hasMatch(_digits(v ?? '')) ? null : 'شماره همراه معتبر وارد کنید.'),
                _field(_national, 'کد ملی', type: TextInputType.number,
                    validator: (v) => RegExp(r'^[0-9]{10}$').hasMatch(_digits(v ?? '')) ? null : 'کد ملی ۱۰ رقمی وارد کنید.'),
                _field(_email, 'ایمیل (اختیاری)', isRequired: false, type: TextInputType.emailAddress),
              ] else ...[
                TextField(controller: _query, onSubmitted: (_) => _search(),
                    decoration: InputDecoration(labelText: 'جست‌وجوی کاربر همین مؤسسه',
                      border: const OutlineInputBorder(), suffixIcon: IconButton(
                        onPressed: _searching ? null : _search, icon: const Icon(Icons.search_rounded),
                        tooltip: 'جست‌وجو'))),
                const SizedBox(height: 12),
                if (_searching) const Center(child: CircularProgressIndicator())
                else if (_candidates.isEmpty) const Text('حساب فعالی در این مؤسسه پیدا نشد. می‌توانید حساب مدیر را ایجاد کنید.')
                else DropdownButtonFormField<int>(
                  key: ValueKey((_selected, _candidates.length)),
                  isExpanded: true, initialValue: _selected,
                  decoration: const InputDecoration(labelText: 'حساب مدیر', border: OutlineInputBorder()),
                  items: [for (final u in _candidates) DropdownMenuItem(value: u.id,
                      child: Text(u.fullName ?? u.username, overflow: TextOverflow.ellipsis))],
                  onChanged: (id) => setState(() { _selected = id; _error = null; }),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
