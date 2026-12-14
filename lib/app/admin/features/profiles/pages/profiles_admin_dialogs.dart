// Shared Admin Kit dialogs for profiles Batch 2 (clients / providers / invitations).
// Pattern mirrors discounts_admin_dialogs: stay open until success, KitTextField,
// icon prefixes, inline validation + real backend error banner.

import 'package:centers/centers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/fa_number_field.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

String profilesApiErrorMessage(Object error, {String fallback = 'خطا در ثبت'}) {
  if (error is DioException) {
    final api = error.apiError;
    final msg = api?.getFirstErrorMessage() ??
        api?.message ??
        (error.response?.data is Map
            ? '${(error.response!.data as Map)['message'] ?? ''}'
            : '');
    final cleaned = userFacingApiMessage(
      msg.isEmpty ? null : msg,
      statusCode: api?.statusCode ?? error.response?.statusCode,
    );
    if (cleaned.trim().isNotEmpty) return cleaned;
  }
  final text = '$error'.trim();
  if (text.isNotEmpty && RegExp(r'[\u0600-\u06FF]').hasMatch(text)) {
    return text;
  }
  return fallback;
}

Future<void> _showOneTimeCodeDialog(
  BuildContext context, {
  required String title,
  required String code,
}) {
  return showAdminDialog<void>(
    context,
    title: title,
    subtitle: 'این کد فقط یک‌بار نمایش داده می‌شود',
    icon: Icons.vpn_key_outlined,
    width: 460,
    height: 280,
    body: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectableText(
            code,
            style: AdminText.ts(22, FontWeight.w800, AdminTokens.ink),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            'کد را اکنون کپی کنید؛ بعداً قابل بازیابی نیست.',
            style: adminCellStyle(color: AdminTokens.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'کپی و بستن',
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: code));
          if (!context.mounted) return;
          Navigator.of(context, rootNavigator: true).pop();
        },
      ),
    ],
  );
}

Widget _errorBanner(String err) {
  if (err.isEmpty) return const SizedBox.shrink();
  return Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF1F0),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFFFFCCC7)),
    ),
    child: Text(
      err,
      style: AdminText.ts(12.5, FontWeight.w600, const Color(0xFFCF1322)),
    ),
  );
}

// ─── Client create ───────────────────────────────────────────────────────────

Future<bool?> showCreateClientDialog(BuildContext context) {
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_CreateClientFormState>();
  return showAdminDialog<bool>(
    context,
    title: 'افزودن مراجع',
    subtitle: 'ثبت حضوری مراجع در مرکز جاری',
    icon: Icons.person_add_alt_1_outlined,
    width: 620,
    height: 600,
    body: _CreateClientForm(key: formKey, busy: busy),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () =>
            Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت مراجع',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _CreateClientForm extends ConsumerStatefulWidget {
  const _CreateClientForm({super.key, required this.busy});

  final ValueNotifier<bool> busy;

  @override
  ConsumerState<_CreateClientForm> createState() => _CreateClientFormState();
}

class _CreateClientFormState extends ConsumerState<_CreateClientForm> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _nidCtrl = TextEditingController();
  String? _nameErr;
  String? _phoneErr;
  String? _nidErr;
  String _banner = '';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _nidCtrl.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final nid = _nidCtrl.text.trim();
    String? nameErr;
    String? phoneErr;
    String? nidErr;
    var banner = '';
    if (name.isEmpty) nameErr = 'نام الزامی است';
    if (phone.isEmpty) {
      phoneErr = 'موبایل الزامی است';
    } else if (phone.replaceAll(RegExp(r'\D'), '').length < 10) {
      phoneErr = 'شماره موبایل معتبر نیست';
    }
    if (nid.isEmpty) {
      nidErr = 'کد ملی الزامی است';
    } else if (nid.replaceAll(RegExp(r'\D'), '').length != 10) {
      nidErr = 'کد ملی باید ۱۰ رقم باشد';
    }
    if (nameErr != null || phoneErr != null || nidErr != null) {
      setState(() {
        _nameErr = nameErr;
        _phoneErr = phoneErr;
        _nidErr = nidErr;
        _banner = banner;
      });
      return;
    }
    widget.busy.value = true;
    setState(() {
      _nameErr = null;
      _phoneErr = null;
      _nidErr = null;
      _banner = '';
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(profilesRepositoryProvider).createClient(
        {
          'full_name': name,
          'phone': phone,
          'national_id': nid,
        },
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (!mounted) return;
      ToastService().showSuccess(context, 'مراجع با موفقیت ثبت شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      final msg = profilesApiErrorMessage(e, fallback: 'ثبت مراجع ناموفق بود');
      setState(() => _banner = msg);
      ToastService().showError(context, msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _errorBanner(_banner),
        KitTextField(
          controller: _nameCtrl,
          label: 'نام و نام خانوادگی',
          icon: Icons.badge_outlined,
          required: true,
          errorText: _nameErr,
          onChanged: (_) {
            if (_nameErr != null) setState(() => _nameErr = null);
          },
        ),
        const SizedBox(height: 14),
        KitTextField(
          controller: _phoneCtrl,
          label: 'موبایل',
          icon: Icons.phone_iphone_outlined,
          required: true,
          ltr: true,
          keyboardType: TextInputType.phone,
          errorText: _phoneErr,
          onChanged: (_) {
            if (_phoneErr != null) setState(() => _phoneErr = null);
          },
        ),
        const SizedBox(height: 14),
        KitTextField(
          controller: _nidCtrl,
          label: 'کد ملی',
          icon: Icons.pin_outlined,
          required: true,
          ltr: true,
          keyboardType: TextInputType.number,
          errorText: _nidErr,
          onChanged: (_) {
            if (_nidErr != null) setState(() => _nidErr = null);
          },
        ),
      ],
      ),
    );
  }
}

// ─── Provider create ─────────────────────────────────────────────────────────

Future<bool?> showCreateProviderDialog(BuildContext context) {
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_CreateProviderFormState>();
  return showAdminDialog<bool>(
    context,
    title: 'افزودن مشاور',
    subtitle: 'ثبت پروفایل متخصص برای مرکز جاری',
    icon: Icons.medical_services_outlined,
    width: 620,
    height: 600,
    body: _CreateProviderForm(key: formKey, busy: busy),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () =>
            Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت مشاور',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _CreateProviderForm extends ConsumerStatefulWidget {
  const _CreateProviderForm({super.key, required this.busy});

  final ValueNotifier<bool> busy;

  @override
  ConsumerState<_CreateProviderForm> createState() =>
      _CreateProviderFormState();
}

class _CreateProviderFormState extends ConsumerState<_CreateProviderForm> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _nidCtrl = TextEditingController();
  final _licenseCtrl = TextEditingController();
  String? _nameErr;
  String? _phoneErr;
  String? _nidErr;
  String _banner = '';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _nidCtrl.dispose();
    _licenseCtrl.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final nid = _nidCtrl.text.trim();
    String? nameErr;
    String? phoneErr;
    String? nidErr;
    if (name.isEmpty) nameErr = 'نام الزامی است';
    if (phone.isEmpty) {
      phoneErr = 'موبایل الزامی است';
    } else if (phone.replaceAll(RegExp(r'\D'), '').length < 10) {
      phoneErr = 'شماره موبایل معتبر نیست';
    }
    if (nid.isEmpty) {
      nidErr = 'کد ملی الزامی است';
    } else if (nid.replaceAll(RegExp(r'\D'), '').length != 10) {
      nidErr = 'کد ملی باید ۱۰ رقم باشد';
    }
    if (nameErr != null || phoneErr != null || nidErr != null) {
      setState(() {
        _nameErr = nameErr;
        _phoneErr = phoneErr;
        _nidErr = nidErr;
      });
      return;
    }
    widget.busy.value = true;
    setState(() {
      _nameErr = null;
      _phoneErr = null;
      _nidErr = null;
      _banner = '';
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(profilesRepositoryProvider).createProvider(
        {
          'full_name': name,
          'phone': phone,
          'national_id': nid,
          if (_licenseCtrl.text.trim().isNotEmpty)
            'license_number': _licenseCtrl.text.trim(),
          'delivery_modes': ['in_person'],
        },
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (!mounted) return;
      ToastService().showSuccess(context, 'مشاور با موفقیت ثبت شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      final msg = profilesApiErrorMessage(e, fallback: 'ثبت مشاور ناموفق بود');
      setState(() => _banner = msg);
      ToastService().showError(context, msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _errorBanner(_banner),
        KitTextField(
          controller: _nameCtrl,
          label: 'نام و نام خانوادگی',
          icon: Icons.badge_outlined,
          required: true,
          errorText: _nameErr,
          onChanged: (_) {
            if (_nameErr != null) setState(() => _nameErr = null);
          },
        ),
        const SizedBox(height: 14),
        KitTextField(
          controller: _phoneCtrl,
          label: 'موبایل',
          icon: Icons.phone_iphone_outlined,
          required: true,
          ltr: true,
          keyboardType: TextInputType.phone,
          errorText: _phoneErr,
          onChanged: (_) {
            if (_phoneErr != null) setState(() => _phoneErr = null);
          },
        ),
        const SizedBox(height: 14),
        KitTextField(
          controller: _nidCtrl,
          label: 'کد ملی',
          icon: Icons.pin_outlined,
          required: true,
          ltr: true,
          keyboardType: TextInputType.number,
          errorText: _nidErr,
          onChanged: (_) {
            if (_nidErr != null) setState(() => _nidErr = null);
          },
        ),
        const SizedBox(height: 14),
        KitTextField(
          controller: _licenseCtrl,
          label: 'شماره پروانه (اختیاری)',
          icon: Icons.workspace_premium_outlined,
        ),
      ],
      ),
    );
  }
}

// ─── Provider clinical edit ──────────────────────────────────────────────────

Future<bool?> showEditProviderClinicalDialog(
  BuildContext context,
  ProviderSummary provider,
) {
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_EditProviderClinicalFormState>();
  return showAdminDialog<bool>(
    context,
    title: 'ویرایش پروفایل تخصصی',
    subtitle: provider.fullName.trim().isEmpty
        ? 'به‌روزرسانی فیلدهای بالینی مشاور'
        : 'به‌روزرسانی فیلدهای بالینی «${provider.fullName.trim()}»',
    icon: Icons.edit_note_outlined,
    width: 620,
    height: 600,
    body: _EditProviderClinicalForm(
      key: formKey,
      busy: busy,
      provider: provider,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () =>
            Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ذخیره تغییرات',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _EditProviderClinicalForm extends ConsumerStatefulWidget {
  const _EditProviderClinicalForm({
    super.key,
    required this.busy,
    required this.provider,
  });

  final ValueNotifier<bool> busy;
  final ProviderSummary provider;

  @override
  ConsumerState<_EditProviderClinicalForm> createState() =>
      _EditProviderClinicalFormState();
}

class _EditProviderClinicalFormState
    extends ConsumerState<_EditProviderClinicalForm> {
  late final TextEditingController _specialtiesCtrl;
  late final TextEditingController _licenseCtrl;
  late final TextEditingController _issuerCtrl;
  late final TextEditingController _expiresCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _feeCtrl;
  late final TextEditingController _commissionCtrl;
  List<BranchData> _branches = const [];
  Set<int> _selectedBranchIds = {};
  bool _branchesLoaded = false;
  String _banner = '';

  @override
  void initState() {
    super.initState();
    final pvd = widget.provider;
    _specialtiesCtrl = TextEditingController(text: pvd.specialties.join('، '));
    _licenseCtrl = TextEditingController(text: pvd.licenseNumber);
    _issuerCtrl = TextEditingController(text: pvd.licenseIssuer);
    _expiresCtrl = TextEditingController(text: pvd.licenseExpiresAt ?? '');
    _bioCtrl = TextEditingController(text: pvd.bio);
    _feeCtrl = TextEditingController(
      text: pvd.sessionFee == null ? '' : '${pvd.sessionFee}',
    );
    _commissionCtrl = TextEditingController(
      text: pvd.commissionPercent == null ? '' : '${pvd.commissionPercent}',
    );
    _selectedBranchIds = {...pvd.branchIds};
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadBranches());
  }

  @override
  void dispose() {
    _specialtiesCtrl.dispose();
    _licenseCtrl.dispose();
    _issuerCtrl.dispose();
    _expiresCtrl.dispose();
    _bioCtrl.dispose();
    _feeCtrl.dispose();
    _commissionCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadBranches() async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows = await ref.read(centersRepositoryProvider).listBranches(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _branches = rows;
        _branchesLoaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _branches = const [];
        _branchesLoaded = true;
      });
    }
  }

  List<String> _parseTags(String raw) {
    return raw
        .split(RegExp(r'[,،]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  num? _parseNum(String raw) {
    final normalized = raw.trim().replaceAllMapped(
      RegExp(r'[۰-۹]'),
      (m) => '${'۰۱۲۳۴۵۶۷۸۹'.indexOf(m[0]!)}',
    ).replaceAll(',', '').replaceAll('،', '');
    if (normalized.isEmpty) return null;
    return num.tryParse(normalized);
  }

  String _licenseExpiryLabel() {
    final raw = _expiresCtrl.text.trim();
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return 'انتخاب تاریخ';
    final j = Jalali.fromDateTime(parsed.toLocal());
    return '${j.year}/${j.month.toString().padLeft(2, '0')}/${j.day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickLicenseExpiry() async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: DateTime.tryParse(_expiresCtrl.text.trim()),
        includeTime: false,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final y = picked.year.toString().padLeft(4, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      _expiresCtrl.text = '$y-$m-$d';
    });
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    widget.busy.value = true;
    setState(() => _banner = '');
    final specialties = _parseTags(_specialtiesCtrl.text);
    final fee = _parseNum(_feeCtrl.text);
    final commission = _parseNum(_commissionCtrl.text);
    final branchIds = _selectedBranchIds.toList();
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(profilesRepositoryProvider).updateProvider(
        widget.provider.id,
        {
          'specialties': specialties,
          'license_number': _licenseCtrl.text.trim(),
          'license_issuer': _issuerCtrl.text.trim(),
          'license_expires_at': _expiresCtrl.text.trim().isEmpty
              ? null
              : _expiresCtrl.text.trim(),
          'bio': _bioCtrl.text.trim(),
          'session_fee': ?fee,
          'commission_percent': ?commission,
          'branch_ids': branchIds,
        },
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (!mounted) return;
      ToastService().showSuccess(context, 'پروفایل تخصصی ذخیره شد');
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      final msg =
          profilesApiErrorMessage(e, fallback: 'ذخیره پروفایل تخصصی ناموفق بود');
      setState(() => _banner = msg);
      ToastService().showError(context, msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _errorBanner(_banner),
          KitTextField(
            controller: _specialtiesCtrl,
            label: 'تخصص‌ها (با ویرگول جدا کنید)',
            icon: Icons.psychology_outlined,
          ),
          const SizedBox(height: 14),
          KitTextField(
            controller: _licenseCtrl,
            label: 'شماره پروانه',
            icon: Icons.workspace_premium_outlined,
            ltr: true,
          ),
          const SizedBox(height: 14),
          KitTextField(
            controller: _issuerCtrl,
            label: 'صادرکننده پروانه',
            icon: Icons.account_balance_outlined,
          ),
          const SizedBox(height: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const KitFieldLabel('تاریخ انقضای پروانه'),
              InkWell(
                onTap: _pickLicenseExpiry,
                borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
                child: Container(
                  height: DialogKit.inputHeight,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
                    border: Border.all(color: DialogKit.inputBorder),
                  ),
                  padding: const EdgeInsetsDirectional.only(start: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        margin: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: DialogKit.title.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.event_outlined,
                          size: 20,
                          color: DialogKit.title,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _licenseExpiryLabel(),
                          style: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: DialogKit.labelDark,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: DialogKit.muted,
                      ),
                      const SizedBox(width: 10),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          KitTextField(
            controller: _bioCtrl,
            label: 'بیوگرافی',
            icon: Icons.notes_outlined,
            maxLines: 3,
          ),
          const SizedBox(height: 14),
          FaNumberField(
            controller: _feeCtrl,
            label: 'تعرفه جلسه (تومان)',
            icon: Icons.payments_outlined,
          ),
          const SizedBox(height: 14),
          FaNumberField(
            controller: _commissionCtrl,
            label: 'درصد کمیسیون',
            icon: Icons.percent_outlined,
            maxValue: 100,
          ),
          const SizedBox(height: 14),
          if (_branchesLoaded && _branches.isNotEmpty) ...[
            Text(
              'شعب',
              style: AdminText.ts(12.5, FontWeight.w600, AdminTokens.muted),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final b in _branches)
                  FilterChip(
                    label: Text(b.name.trim().isEmpty ? 'شعبه' : b.name.trim()),
                    selected: _selectedBranchIds.contains(b.id),
                    onSelected: (sel) {
                      setState(() {
                        if (sel) {
                          _selectedBranchIds.add(b.id);
                        } else {
                          _selectedBranchIds.remove(b.id);
                        }
                      });
                    },
                    selectedColor: AdminTokens.bluePale,
                    checkmarkColor: AdminTokens.blue,
                    labelStyle: AdminText.ts(
                      12,
                      FontWeight.w600,
                      _selectedBranchIds.contains(b.id)
                          ? AdminTokens.blue
                          : AdminTokens.ink,
                    ),
                    side: BorderSide(
                      color: _selectedBranchIds.contains(b.id)
                          ? AdminTokens.blue.withValues(alpha: 0.45)
                          : AdminTokens.border,
                    ),
                    backgroundColor: AdminTokens.card,
                  ),
              ],
            ),
          ] else
            Text(
              _branchesLoaded
                  ? 'شعبه‌ای برای این مرکز ثبت نشده'
                  : 'در حال دریافت شعب…',
              style: AdminText.ts(12.5, FontWeight.w600, AdminTokens.muted),
            ),
        ],
      ),
    );
  }
}

// ─── Invitation create ───────────────────────────────────────────────────────

Future<bool?> showCreateInvitationDialog(
  BuildContext context, {
  String? fixedTargetType,
}) {
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_CreateInvitationFormState>();
  final isProviderOnly = fixedTargetType == 'provider';
  return showAdminDialog<bool>(
    context,
    title: isProviderOnly ? 'دعوت متخصص' : 'ساخت دعوت‌نامه',
    subtitle: isProviderOnly
        ? 'با ارسال دعوت‌نامه، متخصص به مرکز می‌پیوندد'
        : 'کد یک‌بارمصرف برای پیوستن به مرکز',
    icon: isProviderOnly
        ? Icons.medical_services_outlined
        : Icons.mail_outline,
    width: 620,
    height: 600,
    body: _CreateInvitationForm(
      key: formKey,
      busy: busy,
      fixedTargetType: fixedTargetType,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () =>
            Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: isProviderOnly ? 'ساخت دعوت' : 'ساخت دعوت‌نامه',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _CreateInvitationForm extends ConsumerStatefulWidget {
  const _CreateInvitationForm({
    super.key,
    required this.busy,
    this.fixedTargetType,
  });

  final ValueNotifier<bool> busy;
  final String? fixedTargetType;

  @override
  ConsumerState<_CreateInvitationForm> createState() =>
      _CreateInvitationFormState();
}

class _CreateInvitationFormState extends ConsumerState<_CreateInvitationForm> {
  final _phoneCtrl = TextEditingController();
  final _daysCtrl = TextEditingController(text: '۷');
  late int _typeIndex;
  String? _phoneErr;
  String? _daysErr;
  String _banner = '';

  static const _types = ['client', 'provider', 'staff'];

  @override
  void initState() {
    super.initState();
    final fixed = widget.fixedTargetType;
    final idx = fixed == null ? 0 : _types.indexOf(fixed);
    _typeIndex = idx < 0 ? 0 : idx;
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _daysCtrl.dispose();
    super.dispose();
  }

  int _parseDays(String raw) {
    final normalized = raw.trim().replaceAllMapped(
      RegExp(r'[۰-۹]'),
      (m) => '${'۰۱۲۳۴۵۶۷۸۹'.indexOf(m[0]!)}',
    );
    return int.tryParse(normalized) ?? 0;
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final phone = _phoneCtrl.text.trim();
    final days = _parseDays(_daysCtrl.text);
    String? phoneErr;
    String? daysErr;
    if (phone.isEmpty) {
      phoneErr = 'موبایل گیرنده الزامی است';
    } else if (phone.replaceAll(RegExp(r'\D'), '').length < 10) {
      phoneErr = 'شماره موبایل معتبر نیست';
    }
    if (days < 1) {
      daysErr = 'اعتبار باید حداقل ۱ روز باشد';
    }
    if (phoneErr != null || daysErr != null) {
      setState(() {
        _phoneErr = phoneErr;
        _daysErr = daysErr;
      });
      return;
    }
    widget.busy.value = true;
    setState(() {
      _phoneErr = null;
      _daysErr = null;
      _banner = '';
    });
    final targetType = widget.fixedTargetType ?? _types[_typeIndex];
    final expires = DateTime.now().toUtc().add(Duration(days: days));
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final created =
          await ref.read(profilesRepositoryProvider).createInvitation(
        {
          'target_type': targetType,
          'phone': phone,
          'expires_at': expires.toIso8601String(),
          'max_uses': 1,
        },
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (!mounted) return;
      final code = created.rawCode;
      if (code != null && code.isNotEmpty) {
        ToastService().showSuccess(context, 'دعوت‌نامه ساخته شد — کد: $code');
        await _showOneTimeCodeDialog(
          context,
          title: 'کد دعوت (فقط یک‌بار)',
          code: code,
        );
      } else {
        ToastService().showSuccess(context, 'دعوت‌نامه با موفقیت ساخته شد');
      }
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      final msg =
          profilesApiErrorMessage(e, fallback: 'ساخت دعوت‌نامه ناموفق بود');
      setState(() => _banner = msg);
      ToastService().showError(context, msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = widget.fixedTargetType != null;
    return SingleChildScrollView(
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _errorBanner(_banner),
        if (!locked) ...[
          Text(
            'نوع دعوت',
            style: AdminText.ts(12.5, FontWeight.w600, AdminTokens.muted),
          ),
          const SizedBox(height: 8),
          AdminChoiceGroup(
            value: _typeIndex,
            options: const [
              AdminChoice(label: 'مراجع', icon: Icons.person_outline),
              AdminChoice(
                label: 'متخصص',
                icon: Icons.medical_services_outlined,
              ),
              AdminChoice(label: 'کارمند', icon: Icons.badge_outlined),
            ],
            onSelected: (i) => setState(() => _typeIndex = i),
          ),
          const SizedBox(height: 14),
        ],
        KitTextField(
          controller: _phoneCtrl,
          label: 'موبایل گیرنده',
          icon: Icons.phone_iphone_outlined,
          required: true,
          ltr: true,
          keyboardType: TextInputType.phone,
          errorText: _phoneErr,
          onChanged: (_) {
            if (_phoneErr != null) setState(() => _phoneErr = null);
          },
        ),
        const SizedBox(height: 14),
        FaNumberField(
          controller: _daysCtrl,
          label: 'اعتبار (روز)',
          icon: Icons.schedule_outlined,
          required: true,
          maxValue: 365,
          errorText: _daysErr,
          onChanged: (_) {
            if (_daysErr != null) setState(() => _daysErr = null);
          },
        ),
      ],
      ),
    );
  }
}
