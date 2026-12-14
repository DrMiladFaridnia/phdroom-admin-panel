// Kit dialogs for provider↔service assignment and counselor license.
// Pattern: discounts_admin_dialogs + service_catalog_dialogs (showAdminDialog).

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;
import 'package:providers/providers.dart';
import 'package:service_catalog/service_catalog.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/profiles/pages/profiles_admin_dialogs.dart' show profilesApiErrorMessage;

// ─── Assignment (ProviderService) ───────────────────────────────────────────

class AssignmentEditSeed {
  const AssignmentEditSeed({
    required this.providerId,
    required this.link,
  });

  final int providerId;
  final ProviderServiceLink link;
}

Future<bool?> showProviderAssignmentDialog(
  BuildContext context, {
  required List<ProviderSummary> providers,
  required List<ServiceData> services,
  AssignmentEditSeed? existing,
}) {
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_AssignmentFormState>();
  return showAdminDialog<bool>(
    context,
    title: 'تخصیص خدمت به مشاور',
    subtitle: 'تعیین خدمات مجاز هر مشاور و تعرفه یا مدت اختصاصی',
    icon: Icons.link_outlined,
    width: 620,
    height: 560,
    onClose: () {
      if (busy.value) return;
      Navigator.of(context, rootNavigator: true).pop(false);
    },
    body: _AssignmentForm(
      key: formKey,
      busy: busy,
      providers: providers,
      services: services,
      existing: existing,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () {
          if (busy.value) return;
          Navigator.of(context, rootNavigator: true).pop(false);
        },
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: existing == null ? 'ثبت تخصیص' : 'ذخیره',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  ).whenComplete(busy.dispose);
}

class _AssignmentForm extends ConsumerStatefulWidget {
  const _AssignmentForm({
    super.key,
    required this.busy,
    required this.providers,
    required this.services,
    this.existing,
  });

  final ValueNotifier<bool> busy;
  final List<ProviderSummary> providers;
  final List<ServiceData> services;
  final AssignmentEditSeed? existing;

  @override
  ConsumerState<_AssignmentForm> createState() => _AssignmentFormState();
}

class _AssignmentFormState extends ConsumerState<_AssignmentForm> {
  late int? _providerId;
  late int? _serviceId;
  late final TextEditingController _durationCtrl;
  late final TextEditingController _priceCtrl;
  late bool _active;
  String? _providerErr;
  String? _serviceErr;
  String _banner = '';

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _providerId = e?.providerId ??
        (widget.providers.isNotEmpty ? widget.providers.first.id : null);
    _serviceId = e?.link.serviceId ??
        (widget.services.isNotEmpty ? widget.services.first.id : null);
    final dur = e?.link.customDurationMinutes;
    final price = e?.link.customPrice;
    _durationCtrl = TextEditingController(text: dur == null ? '' : '$dur');
    _priceCtrl = TextEditingController(text: price == null ? '' : '$price');
    _active = e?.link.isActive ?? true;
  }

  @override
  void dispose() {
    _durationCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  int? _parseOptionalInt(String raw) {
    final normalized = raw.trim().replaceAllMapped(
      RegExp(r'[۰-۹]'),
      (m) => '${'۰۱۲۳۴۵۶۷۸۹'.indexOf(m[0]!)}',
    ).replaceAll(',', '').replaceAll('،', '').replaceAll(' ', '');
    if (normalized.isEmpty) return null;
    return int.tryParse(normalized);
  }

  Future<List<ProviderServiceLink>> _linksFor(
    int providerId, {
    required int centerId,
    required int regionId,
  }) {
    return ref.read(providerServicesRepositoryProvider).listServices(
          providerId,
          centerId: centerId,
          regionId: regionId,
        );
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final providerId = _providerId;
    final serviceId = _serviceId;
    String? providerErr;
    String? serviceErr;
    if (providerId == null) providerErr = 'مشاور را انتخاب کنید';
    if (serviceId == null) serviceErr = 'خدمت را انتخاب کنید';
    if (providerErr != null || serviceErr != null) {
      setState(() {
        _providerErr = providerErr;
        _serviceErr = serviceErr;
        _banner = '';
      });
      return;
    }

    widget.busy.value = true;
    setState(() {
      _providerErr = null;
      _serviceErr = null;
      _banner = '';
    });

    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final cid = center.centerId;
    final rid = center.regionId;
    final newLink = ProviderServiceLink(
      id: widget.existing?.link.id ?? 0,
      serviceId: serviceId!,
      centerId: cid,
      regionId: rid,
      customDurationMinutes: _parseOptionalInt(_durationCtrl.text),
      customPrice: _parseOptionalInt(_priceCtrl.text),
      isActive: _active,
    );

    try {
      final repo = ref.read(providerServicesRepositoryProvider);
      final existing = widget.existing;

      if (existing != null && existing.providerId != providerId) {
        final oldLinks = await _linksFor(
          existing.providerId,
          centerId: cid,
          regionId: rid,
        );
        await repo.putServices(
          existing.providerId,
          [
            for (final l in oldLinks)
              if (l.serviceId != existing.link.serviceId) l,
          ],
          centerId: cid,
          regionId: rid,
        );
      }

      final current = await _linksFor(
        providerId!,
        centerId: cid,
        regionId: rid,
      );
      final skipServiceId = existing != null && existing.providerId == providerId
          ? existing.link.serviceId
          : null;
      final next = <ProviderServiceLink>[
        for (final l in current)
          if (l.serviceId != serviceId && l.serviceId != skipServiceId) l,
        newLink,
      ];

      await repo.putServices(
        providerId,
        next,
        centerId: cid,
        regionId: rid,
      );
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        existing == null ? 'تخصیص ثبت شد' : 'تخصیص به‌روزرسانی شد',
      );
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      final shown = msg.isNotEmpty ? msg : 'ذخیره تخصیص ناموفق بود';
      setState(() => _banner = shown);
      ToastService().showError(context, shown);
    }
  }

  @override
  Widget build(BuildContext context) {
    final providerItems = [
      for (final pr in widget.providers) (pr.id, pr.fullName),
    ];
    final serviceItems = [
      for (final s in widget.services) (s.id, s.name),
    ];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_banner.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _banner,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: DialogKit.required,
                ),
              ),
            ),
          const KitFieldLabel('مشاور', required: true),
          AdminDropdown<int>(
            value: _providerId,
            items: providerItems,
            searchable: true,
            searchHint: 'جستجوی مشاور…',
            onChanged: (v) => setState(() {
              _providerId = v;
              _providerErr = null;
            }),
          ),
          if (_providerErr != null) ...[
            const SizedBox(height: 6),
            Text(
              _providerErr!,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.required,
              ),
            ),
          ],
          const SizedBox(height: 14),
          const KitFieldLabel('خدمت', required: true),
          AdminDropdown<int>(
            value: _serviceId,
            items: serviceItems,
            searchable: true,
            searchHint: 'جستجوی خدمت…',
            onChanged: (v) => setState(() {
              _serviceId = v;
              _serviceErr = null;
            }),
          ),
          if (_serviceErr != null) ...[
            const SizedBox(height: 6),
            Text(
              _serviceErr!,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.required,
              ),
            ),
          ],
          const SizedBox(height: 14),
          MFormRow(
            children: [
              KitTextField(
                controller: _durationCtrl,
                label: 'مدت اختصاصی',
                hint: 'خالی = مدت پایه خدمت',
                icon: Icons.timer_outlined,
                keyboardType: TextInputType.number,
                suffixText: 'دقیقه',
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹]')),
                ],
              ),
              KitTextField(
                controller: _priceCtrl,
                label: 'تعرفه اختصاصی',
                hint: 'خالی = تعرفه پایه خدمت',
                icon: Icons.payments_outlined,
                keyboardType: TextInputType.number,
                suffixText: 'تومان',
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹]')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              KitToggle(
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
              const SizedBox(width: 10),
              const Text(
                'فعال',
                style: TextStyle(fontFamily: DialogKit.font, fontSize: 13.5),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── License (ProviderProfile) ──────────────────────────────────────────────

Future<bool?> showProviderLicenseDialog(
  BuildContext context, {
  required List<ProviderSummary> counselors,
  ProviderSummary? existing,
}) {
  final busy = ValueNotifier<bool>(false);
  final formKey = GlobalKey<_LicenseFormState>();
  final isEdit = existing != null && existing.hasLicenseRegistered;
  return showAdminDialog<bool>(
    context,
    title: 'ثبت / ویرایش پروانه مشاور',
    subtitle: isEdit
        ? 'به‌روزرسانی مشخصات پروانه'
        : 'ثبت شماره، مرجع و تاریخ انقضای پروانه',
    icon: Icons.badge_outlined,
    width: 580,
    height: 520,
    onClose: () {
      if (busy.value) return;
      Navigator.of(context, rootNavigator: true).pop(false);
    },
    body: _LicenseForm(
      key: formKey,
      busy: busy,
      counselors: counselors,
      existing: existing,
      readOnlyCounselor: existing != null,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () {
          if (busy.value) return;
          Navigator.of(context, rootNavigator: true).pop(false);
        },
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: isEdit ? 'ذخیره' : 'ثبت پروانه',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  ).whenComplete(busy.dispose);
}

class _LicenseForm extends ConsumerStatefulWidget {
  const _LicenseForm({
    super.key,
    required this.busy,
    required this.counselors,
    this.existing,
    this.readOnlyCounselor = false,
  });

  final ValueNotifier<bool> busy;
  final List<ProviderSummary> counselors;
  final ProviderSummary? existing;
  final bool readOnlyCounselor;

  @override
  ConsumerState<_LicenseForm> createState() => _LicenseFormState();
}

class _LicenseFormState extends ConsumerState<_LicenseForm> {
  late int? _providerId;
  late final TextEditingController _numberCtrl;
  late final TextEditingController _issuerCtrl;
  DateTime? _expiresAt;
  String? _providerErr;
  String? _numberErr;
  String _banner = '';

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _providerId = e?.id ??
        (widget.counselors.isNotEmpty ? widget.counselors.first.id : null);
    _numberCtrl = TextEditingController(text: e?.licenseNumber ?? '');
    _issuerCtrl = TextEditingController(text: e?.licenseIssuer ?? '');
    final raw = e?.licenseExpiresAt?.trim();
    _expiresAt = raw == null || raw.isEmpty ? null : DateTime.tryParse(raw);
  }

  @override
  void dispose() {
    _numberCtrl.dispose();
    _issuerCtrl.dispose();
    super.dispose();
  }

  String _expiryLabel() {
    final d = _expiresAt;
    if (d == null) return 'انتخاب تاریخ';
    final j = Jalali.fromDateTime(d.toLocal());
    final raw =
        '${j.year}/${j.month.toString().padLeft(2, '0')}/${j.day.toString().padLeft(2, '0')}';
    return NumberHelper.toPersian(raw);
  }

  Future<void> _pickExpiry() async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: _expiresAt,
        includeTime: false,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _expiresAt = DateTime(picked.year, picked.month, picked.day));
  }

  String? _isoDate(DateTime? d) {
    if (d == null) return null;
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final providerId = _providerId;
    final number = _numberCtrl.text.trim();
    String? providerErr;
    String? numberErr;
    if (providerId == null) providerErr = 'مشاور را انتخاب کنید';
    if (number.isEmpty) numberErr = 'شماره پروانه الزامی است';
    if (providerErr != null || numberErr != null) {
      setState(() {
        _providerErr = providerErr;
        _numberErr = numberErr;
        _banner = '';
      });
      return;
    }

    widget.busy.value = true;
    setState(() {
      _providerErr = null;
      _numberErr = null;
      _banner = '';
    });

    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final cid = center.centerId;
    final rid = center.regionId;
    final selected = widget.counselors.cast<ProviderSummary?>().firstWhere(
          (e) => e?.id == providerId,
          orElse: () => widget.existing,
        );
    final body = <String, dynamic>{
      'license_number': number,
      'license_issuer': _issuerCtrl.text.trim(),
      'license_expires_at': _isoDate(_expiresAt),
    };

    try {
      final repo = ref.read(profilesRepositoryProvider);
      final editing = widget.existing != null &&
          widget.existing!.hasLicenseRegistered;
      if (editing) {
        await repo.updateProvider(
          providerId!,
          body,
          centerId: cid,
          regionId: rid,
        );
      } else if (selected?.userProfileId != null) {
        // ProviderListCreateView — upsert by user_profile_id.
        await repo.createProvider(
          {
            'user_profile_id': selected!.userProfileId,
            ...body,
            'delivery_modes': selected.deliveryModes.isEmpty
                ? ['in_person']
                : selected.deliveryModes,
          },
          centerId: cid,
          regionId: rid,
        );
      } else {
        await repo.updateProvider(
          providerId!,
          body,
          centerId: cid,
          regionId: rid,
        );
      }
      if (!mounted) return;
      ToastService().showSuccess(
        context,
        editing ? 'پروانه به‌روزرسانی شد' : 'پروانه ثبت شد',
      );
      Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      final msg = profilesApiErrorMessage(e, fallback: 'ذخیره پروانه ناموفق بود');
      setState(() => _banner = msg);
      ToastService().showError(context, msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final c in widget.counselors) (c.id, c.fullName),
    ];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_banner.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F0),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFFCCC7)),
              ),
              child: Text(
                _banner,
                style: AdminText.ts(
                  12.5,
                  FontWeight.w600,
                  const Color(0xFFCF1322),
                ),
              ),
            ),
          const KitFieldLabel('مشاور', required: true),
          AdminDropdown<int>(
            value: _providerId,
            items: items,
            searchable: !widget.readOnlyCounselor,
            searchHint: 'جستجوی مشاور…',
            enabled: !widget.readOnlyCounselor,
            onChanged: widget.readOnlyCounselor
                ? (_) {}
                : (v) => setState(() {
                      _providerId = v;
                      _providerErr = null;
                    }),
          ),
          if (_providerErr != null) ...[
            const SizedBox(height: 6),
            Text(
              _providerErr!,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: DialogKit.required,
              ),
            ),
          ],
          const SizedBox(height: 14),
          KitTextField(
            controller: _numberCtrl,
            label: 'شماره پروانه',
            icon: Icons.badge_outlined,
            ltr: true,
            required: true,
            errorText: _numberErr,
            onChanged: (_) {
              if (_numberErr != null) setState(() => _numberErr = null);
            },
          ),
          const SizedBox(height: 14),
          KitTextField(
            controller: _issuerCtrl,
            label: 'مرجع صادرکننده',
            icon: Icons.account_balance_outlined,
            hint: 'مثلاً سازمان نظام روان‌شناسی',
          ),
          const SizedBox(height: 14),
          const KitFieldLabel('تاریخ انقضا'),
          InkWell(
            onTap: _pickExpiry,
            borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
            child: Container(
              height: DialogKit.inputHeight,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
                border: Border.all(color: DialogKit.inputBorder),
              ),
              padding: const EdgeInsetsDirectional.only(start: 10, end: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.event_outlined,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _expiryLabel(),
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  if (_expiresAt != null)
                    IconButton(
                      tooltip: 'پاک کردن',
                      onPressed: () => setState(() => _expiresAt = null),
                      icon: const Icon(Icons.clear_rounded, size: 18),
                    )
                  else
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// وضعیت پروانه برای بج جدول.
({String status, String label}) licenseStatusOf(ProviderSummary p) {
  if (!p.hasLicenseRegistered) {
    return (status: 'INACTIVE', label: 'ثبت‌نشده');
  }
  if (p.licenseExpired) {
    return (status: 'EXPIRED', label: 'منقضی');
  }
  final expiry = p.licenseExpiresAt == null
      ? null
      : DateTime.tryParse(p.licenseExpiresAt!);
  if (expiry != null) {
    final days = expiry
        .toLocal()
        .difference(DateTime.now())
        .inDays;
    if (days < 0) {
      return (status: 'EXPIRED', label: 'منقضی');
    }
    if (days <= 30 || p.licenseExpiringSoon) {
      return (status: 'GRACE', label: 'رو به انقضا');
    }
  } else if (p.licenseExpiringSoon) {
    return (status: 'GRACE', label: 'رو به انقضا');
  }
  return (status: 'ACTIVE', label: 'معتبر');
}

String licenseExpiryFa(ProviderSummary p) {
  final raw = p.licenseExpiresAt?.trim();
  if (raw == null || raw.isEmpty) return '—';
  final d = DateTime.tryParse(raw);
  if (d == null) return NumberHelper.toPersian(raw);
  return DateHelper.toPersianDateShort(d.toLocal());
}
