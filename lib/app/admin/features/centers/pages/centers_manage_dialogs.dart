// دیالوگ‌های هاب مدیریت مرکز — پروفایل/لوگو، شعب، جانا، اشتراک، AI، ماژول‌ها
// الگوی فرم دوستونه‌ی blog/course + showAdminDialog / KitModal
// بستن امن: Navigator.of(dialogContext).pop()

import 'dart:async';

import 'package:ai_gateway/ai_gateway.dart';
import 'package:centers/centers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:integrations/integrations.dart';
import 'package:provider/provider.dart' as p;
import 'package:resource_sharing/resource_sharing.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/app/admin/features/resources/pages/resources_manage_view.dart';
import 'package:smart_admin_app/app/admin/features/service_catalog/pages/service_catalog_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/centers/pages/center_role_mapping_panel.dart';

String centersApiError(Object e, [String fallback = 'عملیات ناموفق بود']) {
  if (e is DioException) {
    final msg = e.friendlyMessage.trim();
    if (msg.isNotEmpty) return msg;
  }
  final msg = e.toString().trim();
  return msg.isNotEmpty ? msg : fallback;
}

/// Holds the KitModal/sheet [BuildContext] so actions can pop safely.
class CentersDialogNav {
  BuildContext? dialogContext;

  void attach(BuildContext ctx) => dialogContext = ctx;

  void pop([Object? result]) {
    final ctx = dialogContext;
    if (ctx == null || !ctx.mounted) return;
    Navigator.of(ctx).pop(result);
  }
}

Widget _attachNav(CentersDialogNav nav, Widget child) {
  return Builder(
    builder: (ctx) {
      nav.attach(ctx);
      return child;
    },
  );
}

// ─── shared chrome ───────────────────────────────────────────────────────────

class CentersStudioFormCard extends StatelessWidget {
  const CentersStudioFormCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: AdminTokens.surface(context, softFill: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 18, color: context.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AdminText.header),
                    const SizedBox(height: 3),
                    Text(subtitle, style: AdminText.headerHelp),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: context.outlineVariant.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class CentersTwoCol extends StatelessWidget {
  const CentersTwoCol({super.key, required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 640) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              left,
              const SizedBox(height: 14),
              right,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            const SizedBox(width: 14),
            Expanded(child: right),
          ],
        );
      },
    );
  }
}

class CentersSwitchCard extends StatelessWidget {
  const CentersSwitchCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    this.onChanged,
    this.enabled = true,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
        border: Border.all(color: context.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AdminText.ts(
                    AdminText.cardTitle,
                    FontWeight.w700,
                    context.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: AdminText.headerHelp),
              ],
            ),
          ),
          IgnorePointer(
            ignoring: !enabled || onChanged == null,
            child: Opacity(
              opacity: enabled ? 1 : 0.45,
              child: KitToggle(
                value: value,
                onChanged: onChanged ?? (_) {},
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── 1. Profile + logo + print header ────────────────────────────────────────

Future<bool?> showCenterProfileDialog(
  BuildContext context, {
  required CenterProfileData profile,
  required bool canManage,
}) {
  final nav = CentersDialogNav();
  final key = GlobalKey<_ProfileDialogBodyState>();
  final busy = ValueNotifier(false);

  return showAdminDialog<bool>(
    context,
    title: CentersStrings.cardProfile,
    subtitle: CentersStrings.cardProfileHelp,
    icon: Icons.badge_outlined,
    width: 780,
    height: 660,
    onClose: () {
      if (busy.value) return;
      nav.pop(false);
    },
    body: _attachNav(
      nav,
      _ProfileDialogBody(
        key: key,
        profile: profile,
        canManage: canManage,
        busy: busy,
        onSaved: () => nav.pop(true),
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () {
          if (busy.value) return;
          nav.pop(false);
        },
      ),
      if (canManage) ...[
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: CentersStrings.save,
          icon: Icons.save_outlined,
          onPressed: () => key.currentState?.save(),
        ),
      ],
    ],
  ).whenComplete(busy.dispose);
}

class _ProfileDialogBody extends ConsumerStatefulWidget {
  const _ProfileDialogBody({
    super.key,
    required this.profile,
    required this.canManage,
    required this.busy,
    required this.onSaved,
  });

  final CenterProfileData profile;
  final bool canManage;
  final ValueNotifier<bool> busy;
  final VoidCallback onSaved;

  @override
  ConsumerState<_ProfileDialogBody> createState() => _ProfileDialogBodyState();
}

class _ProfileDialogBodyState extends ConsumerState<_ProfileDialogBody> {
  late final TextEditingController _leadCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _licenseCtrl;
  late final TextEditingController _logoCtrl;
  late final TextEditingController _stampCtrl;
  late final TextEditingController _primaryCtrl;
  late final TextEditingController _secondaryCtrl;
  late final TextEditingController _domainCtrl;
  late final TextEditingController _centerCodeCtrl;
  late bool _isPublic;
  late String _centerName;
  late Map<String, dynamic> _meetingSettings;

  @override
  void initState() {
    super.initState();
    final me = widget.profile;
    _centerName = me.cloudCenterName;
    _meetingSettings = Map<String, dynamic>.from(me.onlineMeetingSettings);
    _leadCtrl = TextEditingController(text: me.technicalLeadName);
    _addressCtrl = TextEditingController(text: me.publicAddress);
    _phoneCtrl = TextEditingController(text: me.publicPhone);
    _emailCtrl = TextEditingController(text: me.publicEmail);
    _licenseCtrl = TextEditingController(text: me.licenseNumber);
    _logoCtrl = TextEditingController(text: me.logo);
    _stampCtrl = TextEditingController(text: me.stamp);
    _primaryCtrl = TextEditingController(text: me.primaryColor);
    _secondaryCtrl = TextEditingController(text: me.secondaryColor);
    _domainCtrl = TextEditingController(text: me.customDomain);
    _centerCodeCtrl = TextEditingController(text: me.centerCode);
    _isPublic = me.isPublic;
    _logoCtrl.addListener(() => setState(() {}));
    _stampCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _leadCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _licenseCtrl.dispose();
    _logoCtrl.dispose();
    _stampCtrl.dispose();
    _primaryCtrl.dispose();
    _secondaryCtrl.dispose();
    _domainCtrl.dispose();
    _centerCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!widget.canManage || widget.busy.value) return;
    widget.busy.value = true;
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final repo = ref.read(centersRepositoryProvider);
    final oms = Map<String, dynamic>.from(_meetingSettings);
    oms['stamp_url'] = _stampCtrl.text.trim();
    try {
      await repo.patchMe(
        {
          'technical_lead_name': _leadCtrl.text.trim(),
          'public_address': _addressCtrl.text.trim(),
          'public_phone': _phoneCtrl.text.trim(),
          'public_email': _emailCtrl.text.trim(),
          'license_number': _licenseCtrl.text.trim(),
          'is_public': _isPublic,
          'logo': _logoCtrl.text.trim(),
          'primary_color': _primaryCtrl.text.trim(),
          'secondary_color': _secondaryCtrl.text.trim(),
          'custom_domain': _domainCtrl.text.trim(),
          'center_code': _centerCodeCtrl.text.trim().toLowerCase(),
          'online_meeting_settings': oms,
        },
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (!mounted) return;
      ToastService().showSuccess(context, 'ذخیره شد');
      widget.onSaved();
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      ToastService().showError(context, centersApiError(e, 'ذخیره ناموفق بود'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final can = widget.canManage;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CentersStudioFormCard(
            title: 'پروفایل عمومی',
            subtitle: 'اطلاعات تماس و نمایش مرکز برای مراجعان',
            icon: Icons.badge_outlined,
            child: Column(
              children: [
                CentersTwoCol(
                  left: KitTextField(
                    controller: _leadCtrl,
                    label: 'مسئول فنی',
                    icon: IconsaxPlusLinear.user,
                    enabled: can,
                    hint: 'نام مسئول فنی مرکز',
                  ),
                  right: KitTextField(
                    controller: _licenseCtrl,
                    label: 'شماره پروانه',
                    icon: IconsaxPlusLinear.document,
                    enabled: can,
                    ltr: true,
                    hint: 'شماره پروانه فعالیت',
                  ),
                ),
                const SizedBox(height: 14),
                KitTextField(
                  controller: _addressCtrl,
                  label: 'آدرس عمومی',
                  icon: IconsaxPlusLinear.location,
                  enabled: can,
                  maxLines: 2,
                  hint: 'آدرس نمایشی مرکز برای مراجعان',
                ),
                const SizedBox(height: 14),
                CentersTwoCol(
                  left: KitTextField(
                    controller: _phoneCtrl,
                    label: 'تلفن عمومی',
                    icon: IconsaxPlusLinear.call,
                    enabled: can,
                    ltr: true,
                    keyboardType: TextInputType.phone,
                    hint: '۰۲۱…',
                  ),
                  right: KitTextField(
                    controller: _emailCtrl,
                    label: 'ایمیل عمومی',
                    icon: IconsaxPlusLinear.sms,
                    enabled: can,
                    ltr: true,
                    keyboardType: TextInputType.emailAddress,
                    hint: 'info@example.com',
                  ),
                ),
                const SizedBox(height: 14),
                CentersSwitchCard(
                  title: 'نمایش عمومی مرکز',
                  subtitle:
                      'با فعال بودن، مرکز در فهرست‌های عمومی و مینی‌اپ دیده می‌شود',
                  value: _isPublic,
                  enabled: can,
                  onChanged:
                      can ? (v) => setState(() => _isPublic = v) : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CentersStudioFormCard(
            title: 'لوگو، مهر و برند',
            subtitle: 'لوگو و مهر رسمی برای سربرگ چاپی و هویت مرکز',
            icon: Icons.palette_outlined,
            child: Column(
              children: [
                CentersTwoCol(
                  left: KitTextField(
                    controller: _logoCtrl,
                    label: 'آدرس لوگو',
                    icon: IconsaxPlusLinear.image,
                    enabled: can,
                    ltr: true,
                    hint: 'https://…',
                  ),
                  right: KitTextField(
                    controller: _stampCtrl,
                    label: 'آدرس مهر رسمی',
                    icon: IconsaxPlusLinear.verify,
                    enabled: can,
                    ltr: true,
                    hint: 'https://…/stamp.png',
                  ),
                ),
                const SizedBox(height: 14),
                CentersTwoCol(
                  left: KitTextField(
                    controller: _primaryCtrl,
                    label: 'رنگ اصلی',
                    icon: IconsaxPlusLinear.colorfilter,
                    enabled: can,
                    ltr: true,
                    hint: '#RRGGBB',
                  ),
                  right: KitTextField(
                    controller: _secondaryCtrl,
                    label: 'رنگ ثانویه',
                    icon: IconsaxPlusLinear.colorfilter,
                    enabled: can,
                    ltr: true,
                    hint: '#RRGGBB',
                  ),
                ),
                const SizedBox(height: 14),
                CentersTwoCol(
                  left: KitTextField(
                    controller: _domainCtrl,
                    label: 'دامنه اختصاصی',
                    icon: IconsaxPlusLinear.global,
                    enabled: can,
                    ltr: true,
                    hint: 'center.example.com',
                  ),
                  right: KitTextField(
                    controller: _centerCodeCtrl,
                    label: 'کد مرکز (مینی‌اپ)',
                    icon: IconsaxPlusLinear.hashtag,
                    enabled: can,
                    ltr: true,
                    hint: 'لاتین کوچک',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CentersStudioFormCard(
            title: CentersStrings.printHeaderPreview,
            subtitle: CentersStrings.printHeaderHelp,
            icon: Icons.print_outlined,
            child: _PrintHeaderPreview(
              centerName: _centerName.isEmpty ? 'نام مرکز' : _centerName,
              logoUrl: _logoCtrl.text.trim(),
              stampUrl: _stampCtrl.text.trim(),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrintHeaderPreview extends StatelessWidget {
  const _PrintHeaderPreview({
    required this.centerName,
    required this.logoUrl,
    this.stampUrl = '',
  });

  final String centerName;
  final String logoUrl;
  final String stampUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
        border: Border.all(color: context.outlineVariant),
      ),
      child: Row(
        children: [
          _LogoThumb(url: logoUrl),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  centerName,
                  style: AdminText.ts(
                    AdminText.cardTitle,
                    FontWeight.w800,
                    context.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'سربرگ اسناد · رسید · تسویه',
                  style: AdminText.headerHelp,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _LogoThumb(url: stampUrl, fallbackIcon: Icons.verified_outlined),
        ],
      ),
    );
  }
}

class _LogoThumb extends StatelessWidget {
  const _LogoThumb({
    required this.url,
    this.fallbackIcon = Icons.apartment_outlined,
  });

  final String url;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.outlineVariant),
      ),
      child: Icon(fallbackIcon, color: context.primary),
    );
    if (url.isEmpty) return box;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => box,
      ),
    );
  }
}

// ─── 2. Branches ─────────────────────────────────────────────────────────────

Future<void> showCenterBranchesDialog(
  BuildContext context, {
  required bool canManage,
  required FutureOr<void> Function() onChanged,
}) {
  final nav = CentersDialogNav();
  return showAdminDialog<void>(
    context,
    title: CentersStrings.cardBranches,
    subtitle: CentersStrings.cardBranchesHelp,
    icon: Icons.storefront_outlined,
    width: 780,
    height: 660,
    onClose: nav.pop,
    body: _attachNav(
      nav,
      _BranchesDialogBody(
        canManage: canManage,
        onChanged: onChanged,
      ),
    ),
    actions: [
      KitSecondaryButton(label: 'بستن', onPressed: nav.pop),
    ],
  );
}

class _BranchesDialogBody extends ConsumerStatefulWidget {
  const _BranchesDialogBody({
    required this.canManage,
    required this.onChanged,
  });

  final bool canManage;
  final FutureOr<void> Function() onChanged;

  @override
  ConsumerState<_BranchesDialogBody> createState() =>
      _BranchesDialogBodyState();
}

class _BranchesDialogBodyState extends ConsumerState<_BranchesDialogBody> {
  bool _loading = true;
  String? _error;
  List<BranchData> _branches = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows = await ref.read(centersRepositoryProvider).listBranches(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _branches = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = centersApiError(e, 'خطا در دریافت شعب');
      });
    }
  }

  Future<void> _openForm({BranchData? existing}) async {
    if (!widget.canManage) return;
    final formKey = GlobalKey<_BranchFormState>();
    final busy = ValueNotifier(false);
    final formNav = CentersDialogNav();

    final draft = await showAdminDialog<_BranchDraft>(
      context,
      title: existing == null ? CentersStrings.addBranch : 'ویرایش شعبه',
      subtitle: existing == null
          ? 'نام و آدرس شعبه را وارد کنید'
          : 'اطلاعات شعبه را به‌روزرسانی کنید',
      icon: Icons.store_mall_directory_outlined,
      width: 620,
      height: 600,
      onClose: () {
        if (busy.value) return;
        formNav.pop();
      },
      body: _attachNav(
        formNav,
        _BranchForm(
          key: formKey,
          initialName: existing?.name ?? '',
          initialAddress: existing?.address ?? '',
          initialActive: existing?.isActive ?? true,
          onSubmit: (draft) => formNav.pop(draft),
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () {
            if (busy.value) return;
            formNav.pop();
          },
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: existing == null ? 'ثبت شعبه' : 'ذخیره',
          icon: Icons.check_rounded,
          onPressed: () {
            if ((formKey.currentState?.name.trim() ?? '').isEmpty) {
              ToastService().showError(context, 'نام شعبه لازم است');
              return;
            }
            formKey.currentState?.submit();
          },
        ),
      ],
    );
    busy.dispose();
    if (draft == null || draft.name.isEmpty || !mounted) return;

    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final repo = ref.read(centersRepositoryProvider);
    try {
      if (existing == null) {
        await repo.createBranch(
          {
            'name': draft.name,
            'address': draft.address,
            'is_active': draft.isActive,
          },
          centerId: center.centerId,
          regionId: center.regionId,
        );
      } else {
        await repo.patchBranch(
          existing.id,
          {
            'name': draft.name,
            'address': draft.address,
            'is_active': draft.isActive,
          },
          centerId: center.centerId,
          regionId: center.regionId,
        );
      }
      await _load();
      await widget.onChanged();
      if (!mounted) return;
      ToastService().showSuccess(context, 'شعبه ذخیره شد');
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(
        context,
        centersApiError(e, 'ذخیره شعبه ناموفق بود'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AdminEmptyState(
            title: 'خطا',
            subtitle: _error!,
            icon: Icons.error_outline,
          ),
          const SizedBox(height: 12),
          AdminButton(
            label: 'تلاش دوباره',
            icon: Icons.refresh,
            onPressed: _load,
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.canManage)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AdminButton(
              label: CentersStrings.addBranch,
              icon: Icons.add_rounded,
              onPressed: () => _openForm(),
            ),
          ),
        if (widget.canManage) const SizedBox(height: 12),
        Expanded(
          child: _branches.isEmpty
              ? AdminEmptyState(
                  title: 'شعبه‌ای ثبت نشده است',
                  subtitle: widget.canManage
                      ? 'با دکمه «افزودن شعبه» اولین شعبه را ثبت کنید'
                      : 'هنوز شعبه‌ای برای این مرکز تعریف نشده',
                  icon: Icons.storefront_outlined,
                )
              : AdminTableBox(
                  columns: const [
                    AdminColumn('نام شعبه', flex: 2),
                    AdminColumn('آدرس', flex: 3),
                    AdminColumn('وضعیت', flex: 1),
                    AdminColumn(
                      'عملیات',
                      flex: 1,
                      alignment: AlignmentDirectional.center,
                    ),
                  ],
                  rows: [
                    for (final b in _branches)
                      AdminRowData(
                        mobile: [
                          AdminMobileField('نام', b.name),
                          AdminMobileField(
                            'آدرس',
                            b.address.isEmpty ? '—' : b.address,
                          ),
                          AdminMobileField(
                            'وضعیت',
                            b.isActive ? 'فعال' : 'غیرفعال',
                          ),
                        ],
                        cells: [
                          Text(b.name, style: adminCellStyle(bold: true)),
                          Text(
                            b.address.isEmpty ? '—' : b.address,
                            style: adminCellStyle(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          CommerceStatusBadge(
                            status: b.isActive ? 'ACTIVE' : 'INACTIVE',
                          ),
                          if (widget.canManage)
                            AdminRowActionIcon(
                              icon: Icons.edit_outlined,
                              tooltip: 'ویرایش',
                              onTap: () => _openForm(existing: b),
                            )
                          else
                            const SizedBox.shrink(),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _BranchDraft {
  const _BranchDraft({
    required this.name,
    required this.address,
    required this.isActive,
  });

  final String name;
  final String address;
  final bool isActive;
}

class _BranchForm extends StatefulWidget {
  const _BranchForm({
    super.key,
    required this.initialName,
    required this.initialAddress,
    required this.initialActive,
    required this.onSubmit,
  });

  final String initialName;
  final String initialAddress;
  final bool initialActive;
  final ValueChanged<_BranchDraft> onSubmit;

  @override
  State<_BranchForm> createState() => _BranchFormState();
}

class _BranchFormState extends State<_BranchForm> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _addrCtrl;
  late bool _isActive;

  String get name => _nameCtrl.text;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _addrCtrl = TextEditingController(text: widget.initialAddress);
    _isActive = widget.initialActive;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addrCtrl.dispose();
    super.dispose();
  }

  void submit() {
    widget.onSubmit(
      _BranchDraft(
        name: _nameCtrl.text.trim(),
        address: _addrCtrl.text.trim(),
        isActive: _isActive,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitTextField(
            controller: _nameCtrl,
            label: 'نام شعبه',
            icon: IconsaxPlusLinear.building,
            required: true,
            hint: 'مثلاً شعبه مرکزی',
          ),
          const SizedBox(height: 14),
          KitTextField(
            controller: _addrCtrl,
            label: 'آدرس',
            icon: IconsaxPlusLinear.location,
            maxLines: 2,
            hint: 'آدرس کامل شعبه',
          ),
          const SizedBox(height: 16),
          CentersSwitchCard(
            title: 'شعبه فعال است',
            subtitle: 'شعب غیرفعال در پذیرش و رزرو نمایش داده نمی‌شوند',
            value: _isActive,
            onChanged: (v) => setState(() => _isActive = v),
          ),
        ],
      ),
    );
  }
}

// ─── 3. Hatef links ──────────────────────────────────────────────────────────

Future<void> showCenterHatefDialog(BuildContext context) {
  final nav = CentersDialogNav();
  return showAdminDialog<void>(
    context,
    title: CentersStrings.cardHatef,
    subtitle: CentersStrings.cardHatefHelp,
    icon: Icons.link_outlined,
    width: 780,
    height: 660,
    onClose: nav.pop,
    body: _attachNav(nav, const _HatefDialogBody()),
    actions: [
      KitSecondaryButton(label: 'بستن', onPressed: nav.pop),
    ],
  );
}

class _HatefDialogBody extends ConsumerStatefulWidget {
  const _HatefDialogBody();

  @override
  ConsumerState<_HatefDialogBody> createState() => _HatefDialogBodyState();
}

class _HatefDialogBodyState extends ConsumerState<_HatefDialogBody> {
  bool _loading = true;
  String? _error;
  List<PartnerLinkData> _rows = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!ref.read(canManageIntegrationsProvider)) {
      setState(() {
        _loading = false;
        _error = 'مجوز مدیریت اتصال شرکا را ندارید.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows =
          await ref.read(integrationsRepositoryProvider).listCenterLinks(
                centerId: center.centerId,
                regionId: center.regionId,
              );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = centersApiError(e, 'خطا در دریافت وضعیت پیوند');
      });
    }
  }

  Future<void> _sync(PartnerLinkData row) async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final key =
          'hatef-sync-${row.id}-${DateTime.now().millisecondsSinceEpoch}';
      await ref.read(integrationsRepositoryProvider).syncHatef(
            centerId: center.centerId,
            regionId: center.regionId,
            idempotencyKey: key,
            linkId: row.id,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'همگام‌سازی ثبت شد');
      await _load();
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(
        context,
        centersApiError(e, 'همگام‌سازی ناموفق بود'),
      );
    }
  }

  String _accountLabel(PartnerLinkData row, int index) {
    final ref = row.customerRef?.trim();
    if (ref != null && ref.isNotEmpty && !RegExp(r'^c-\d+$').hasMatch(ref)) {
      return ref;
    }
    return 'حساب متصل ${CommerceFormat.qty(index + 1)}';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AdminEmptyState(
            title: 'خطا',
            subtitle: _error!,
            icon: Icons.error_outline,
          ),
          const SizedBox(height: 12),
          AdminButton(
            label: 'تلاش دوباره',
            icon: Icons.refresh,
            onPressed: _load,
          ),
        ],
      );
    }
    if (_rows.isEmpty) {
      return const AdminEmptyState(
        title: IntegrationsStrings.emptyTitle,
        subtitle: IntegrationsStrings.emptySubtitle,
        icon: Icons.link_off_outlined,
      );
    }
    return AdminTableBox(
      columns: const [
        AdminColumn('حساب', flex: 2),
        AdminColumn('وضعیت', flex: 2),
        AdminColumn('دامنه‌ها', flex: 3),
        AdminColumn(
          'عملیات',
          flex: 1,
          alignment: AlignmentDirectional.center,
        ),
      ],
      rows: [
        for (var i = 0; i < _rows.length; i++)
          AdminRowData(
            mobile: [
              AdminMobileField('حساب', _accountLabel(_rows[i], i)),
              AdminMobileField(
                'وضعیت',
                IntegrationsStrings.statusLabel(_rows[i].status),
              ),
              AdminMobileField(
                'دامنه‌ها',
                _rows[i].scopes.isEmpty
                    ? 'بدون دامنه'
                    : _rows[i].scopes.join('، '),
              ),
            ],
            cells: [
              Text(
                _accountLabel(_rows[i], i),
                style: adminCellStyle(bold: true),
              ),
              Text(
                IntegrationsStrings.statusLabel(_rows[i].status),
                style: adminCellStyle(),
              ),
              Text(
                _rows[i].scopes.isEmpty
                    ? 'بدون دامنه'
                    : _rows[i].scopes.join('، '),
                style: adminCellStyle(),
              ),
              if (_rows[i].isActive)
                AdminRowActionIcon(
                  icon: Icons.sync_outlined,
                  tooltip: 'همگام‌سازی امن',
                  onTap: () => _sync(_rows[i]),
                )
              else
                const SizedBox.shrink(),
            ],
          ),
      ],
    );
  }
}

// ─── 4. Resource sharing ─────────────────────────────────────────────────────

Future<void> showCenterSharingDialog(BuildContext context) {
  final nav = CentersDialogNav();
  return showAdminDialog<void>(
    context,
    title: CentersStrings.cardSharing,
    subtitle: CentersStrings.cardSharingHelp,
    icon: Icons.handshake_outlined,
    width: 780,
    height: 660,
    onClose: nav.pop,
    body: _attachNav(nav, const _SharingDialogBody()),
    actions: [
      KitSecondaryButton(label: 'بستن', onPressed: nav.pop),
    ],
  );
}

class _SharingDialogBody extends ConsumerStatefulWidget {
  const _SharingDialogBody();

  @override
  ConsumerState<_SharingDialogBody> createState() => _SharingDialogBodyState();
}

class _SharingDialogBodyState extends ConsumerState<_SharingDialogBody> {
  bool _loading = true;
  String? _error;
  List<SharingAgreementData> _rows = const [];
  List<CenterModel> _centers = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!ref.read(canUseResourceSharingProvider) &&
        !ref.read(canManageResourceSharingProvider)) {
      setState(() {
        _loading = false;
        _error = 'مجوز مشاهده اشتراک منابع را ندارید.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows =
          await ref.read(resourceSharingRepositoryProvider).listAgreements(
                centerId: center.centerId,
                regionId: center.regionId,
              );
      var centers = <CenterModel>[];
      try {
        final res = await CloudService().getRegionCenters(
          regionId: center.regionId > 0 ? center.regionId : 34,
          centerId: center.centerId,
          regionContextId: center.regionId,
        );
        if (res['success'] == true && res['results'] is List) {
          centers = (res['results'] as List).whereType<CenterModel>().toList();
        }
      } catch (e) {
        // Soft failure: agreements still load; center-name lookup is optional.
        centers = const [];
        final msg = centersApiError(e, '');
        if (msg.isNotEmpty && mounted) {
          ToastService().showError(
            context,
            'بارگذاری نام مراکز برای قراردادها ناموفق بود: $msg',
          );
        }
      }
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _centers = centers;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = centersApiError(e, 'خطا در دریافت قراردادها');
      });
    }
  }

  String _centerName(int? id) {
    if (id == null || id <= 0) return 'مرکز';
    for (final c in _centers) {
      if (c.id == id && c.name.isNotEmpty) return c.name;
    }
    return 'مرکز #$id';
  }

  Future<void> _activate(SharingAgreementData row) async {
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      await ref.read(resourceSharingRepositoryProvider).activateAgreement(
            row.id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'قرارداد فعال شد');
      await _load();
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(
        context,
        centersApiError(e, 'فعال‌سازی ناموفق بود'),
      );
    }
  }

  Future<void> _openCreate() async {
    if (!ref.read(canManageResourceSharingProvider)) return;
    final formNav = CentersDialogNav();
    final formKey = GlobalKey<_CreateSharingFormState>();
    final busy = ValueNotifier(false);
    final center = p.Provider.of<CenterProvider>(context, listen: false);

    final ok = await showAdminDialog<bool>(
      context,
      title: 'ایجاد قرارداد اشتراک',
      subtitle: 'مرکز مهمان، ظرفیت و بازه اعتبار را مشخص کنید',
      icon: Icons.handshake_outlined,
      width: 620,
      height: 600,
      onClose: () {
        if (busy.value) return;
        formNav.pop(false);
      },
      body: _attachNav(
        formNav,
        _CreateSharingForm(
          key: formKey,
          centers: _centers,
          hostCenterId: center.centerId,
          busy: busy,
          onDone: () => formNav.pop(true),
        ),
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () {
            if (busy.value) return;
            formNav.pop(false);
          },
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ثبت قرارداد',
          icon: Icons.check_rounded,
          onPressed: () => formKey.currentState?.submit(),
        ),
      ],
    );
    busy.dispose();
    if (ok == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageResourceSharingProvider);
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AdminEmptyState(
            title: 'خطا',
            subtitle: _error!,
            icon: Icons.error_outline,
          ),
          const SizedBox(height: 12),
          AdminButton(
            label: 'تلاش دوباره',
            icon: Icons.refresh,
            onPressed: _load,
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canManage)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AdminButton(
              label: 'قرارداد جدید',
              icon: Icons.add_rounded,
              onPressed: _openCreate,
            ),
          ),
        if (canManage) const SizedBox(height: 12),
        Expanded(
          child: _rows.isEmpty
              ? const AdminEmptyState(
                  title: ResourceSharingStrings.emptyTitle,
                  subtitle: ResourceSharingStrings.emptySubtitle,
                  icon: Icons.handshake_outlined,
                )
              : AdminTableBox(
                  columns: const [
                    AdminColumn('مهمان', flex: 2),
                    AdminColumn('ظرفیت', flex: 2),
                    AdminColumn('وضعیت', flex: 1),
                    AdminColumn(
                      'عملیات',
                      flex: 1,
                      alignment: AlignmentDirectional.center,
                    ),
                  ],
                  rows: [
                    for (final r in _rows)
                      AdminRowData(
                        mobile: [
                          AdminMobileField(
                            'مهمان',
                            _centerName(r.guestCenterId),
                          ),
                          AdminMobileField(
                            'ظرفیت',
                            '${r.remainingUnits}/${r.capacityUnits}',
                          ),
                          AdminMobileField('وضعیت', r.status),
                        ],
                        cells: [
                          Text(
                            _centerName(r.guestCenterId),
                            style: adminCellStyle(bold: true),
                          ),
                          Text(
                            '${CommerceFormat.qty(r.remainingUnits)} / ${CommerceFormat.qty(r.capacityUnits)}',
                            style: adminCellStyle(),
                          ),
                          Text(r.status, style: adminCellStyle()),
                          if (!r.isActive && canManage)
                            AdminRowActionIcon(
                              icon: Icons.play_circle_outline,
                              tooltip: ResourceSharingStrings.activate,
                              onTap: () => _activate(r),
                            )
                          else
                            const SizedBox.shrink(),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _CreateSharingForm extends ConsumerStatefulWidget {
  const _CreateSharingForm({
    super.key,
    required this.centers,
    required this.hostCenterId,
    required this.busy,
    required this.onDone,
  });

  final List<CenterModel> centers;
  final int hostCenterId;
  final ValueNotifier<bool> busy;
  final VoidCallback onDone;

  @override
  ConsumerState<_CreateSharingForm> createState() => _CreateSharingFormState();
}

class _CreateSharingFormState extends ConsumerState<_CreateSharingForm> {
  final _capacityCtrl = TextEditingController(text: '10');
  final _rateCtrl = TextEditingController(text: '0');
  final _titleCtrl = TextEditingController();
  int? _guestId;
  DateTime? _from;
  DateTime? _to;
  bool _activate = false;

  @override
  void dispose() {
    _capacityCtrl.dispose();
    _rateCtrl.dispose();
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool from}) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => JalaliDateTimePickerDialog(
        initial: (from ? _from : _to) ?? DateTime.now(),
        includeTime: false,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (from) {
        _from = picked;
      } else {
        _to = picked;
      }
    });
  }

  Future<void> submit() async {
    if (widget.busy.value) return;
    final guestId = _guestId;
    final capacity = int.tryParse(_capacityCtrl.text.trim());
    if (guestId == null || capacity == null || _from == null || _to == null) {
      ToastService().showError(
        context,
        'مرکز مهمان، ظرفیت و بازه اعتبار لازم است',
      );
      return;
    }
    if (!_to!.isAfter(_from!)) {
      ToastService().showError(
        context,
        'پایان اعتبار باید بعد از شروع باشد',
      );
      return;
    }
    widget.busy.value = true;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      CenterModel? guest;
      for (final c in widget.centers) {
        if (c.id == guestId) {
          guest = c;
          break;
        }
      }
      final body = <String, dynamic>{
        'guest_center_id': guestId,
        'guest_region_id': guest?.regionId ?? center.regionId,
        'capacity_units': capacity,
        'valid_from':
            '${_from!.year.toString().padLeft(4, '0')}-${_from!.month.toString().padLeft(2, '0')}-${_from!.day.toString().padLeft(2, '0')}',
        'valid_to':
            '${_to!.year.toString().padLeft(4, '0')}-${_to!.month.toString().padLeft(2, '0')}-${_to!.day.toString().padLeft(2, '0')}',
        'settlement_rate':
            (num.tryParse(_rateCtrl.text.trim()) ?? 0).round(),
        'activate': _activate,
      };
      final title = _titleCtrl.text.trim();
      if (title.isNotEmpty) body['title'] = title;
      await ref.read(resourceSharingRepositoryProvider).createAgreement(
            centerId: center.centerId,
            regionId: center.regionId,
            body: body,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'قرارداد ثبت شد');
      widget.onDone();
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      ToastService().showError(
        context,
        centersApiError(e, 'ایجاد قرارداد ناموفق بود'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final guests = [
      for (final c in widget.centers)
        if (c.id != widget.hostCenterId) c,
    ];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitTextField(
            controller: _titleCtrl,
            label: 'عنوان قرارداد',
            icon: Icons.handshake_outlined,
            hint: 'اختیاری',
          ),
          const SizedBox(height: 14),
          const KitFieldLabel('مرکز مهمان', required: true),
          AdminDropdown<int?>(
            value: _guestId,
            items: [
              (null, 'انتخاب مرکز مهمان'),
              for (final c in guests)
                (c.id, c.name.isEmpty ? 'مرکز' : c.name),
            ],
            onChanged: (v) => setState(() => _guestId = v),
          ),
          const SizedBox(height: 14),
          CentersTwoCol(
            left: KitTextField(
              controller: _capacityCtrl,
              label: 'ظرفیت',
              icon: IconsaxPlusLinear.chart,
              ltr: true,
              keyboardType: TextInputType.number,
            ),
            right: KitTextField(
              controller: _rateCtrl,
              label: 'نرخ تسویه',
              icon: IconsaxPlusLinear.money,
              ltr: true,
              keyboardType: TextInputType.number,
            ),
          ),
          const SizedBox(height: 14),
          CentersTwoCol(
            left: _DateTapField(
              label: 'از تاریخ',
              value: _from,
              onTap: () => _pick(from: true),
            ),
            right: _DateTapField(
              label: 'تا تاریخ',
              value: _to,
              onTap: () => _pick(from: false),
            ),
          ),
          const SizedBox(height: 14),
          CentersSwitchCard(
            title: 'فعال‌سازی فوری',
            subtitle: 'پس از ثبت، قرارداد بلافاصله فعال شود',
            value: _activate,
            onChanged: (v) => setState(() => _activate = v),
          ),
        ],
      ),
    );
  }
}

class _DateTapField extends StatelessWidget {
  const _DateTapField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel(label, required: true),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          child: Container(
            height: DialogKit.inputHeight,
            decoration: BoxDecoration(
              color: context.cardBackground,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(color: context.outlineVariant),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  size: 20,
                  color: context.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    value == null ? 'انتخاب تاریخ' : CommerceFormat.date(value!),
                    style: adminCellStyle(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─── 5. AI settings ──────────────────────────────────────────────────────────

const _aiProviders = <String>[
  'openai',
  'anthropic',
  'azure-openai',
  'local',
  'fake',
  'custom',
];

Future<void> showCenterAiDialog(BuildContext context) {
  final nav = CentersDialogNav();
  final key = GlobalKey<_AiDialogBodyState>();
  final busy = ValueNotifier(false);

  return showAdminDialog<void>(
    context,
    title: CentersStrings.cardAi,
    subtitle: CentersStrings.cardAiHelp,
    icon: Icons.smart_toy_outlined,
    width: 620,
    height: 600,
    onClose: () {
      if (busy.value) return;
      nav.pop();
    },
    body: _attachNav(
      nav,
      _AiDialogBody(key: key, busy: busy),
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () {
          if (busy.value) return;
          nav.pop();
        },
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: AiGatewayStrings.saveConfig,
        icon: Icons.save_outlined,
        onPressed: () => key.currentState?.save(),
      ),
    ],
  ).whenComplete(busy.dispose);
}

class _AiDialogBody extends ConsumerStatefulWidget {
  const _AiDialogBody({super.key, required this.busy});

  final ValueNotifier<bool> busy;

  @override
  ConsumerState<_AiDialogBody> createState() => _AiDialogBodyState();
}

class _AiDialogBodyState extends ConsumerState<_AiDialogBody> {
  bool _loading = true;
  String? _error;
  final _customCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  bool _active = true;
  String _provider = 'openai';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    _refCtrl.dispose();
    super.dispose();
  }

  void _applyName(String name) {
    final n = name.trim().toLowerCase();
    if (_aiProviders.contains(n) && n != 'custom') {
      _provider = n;
      _customCtrl.text = '';
    } else if (n.isEmpty) {
      _provider = 'openai';
    } else {
      _provider = 'custom';
      _customCtrl.text = name.trim();
    }
  }

  Future<void> _load() async {
    if (!ref.read(canManageAiGatewayProvider)) {
      setState(() {
        _loading = false;
        _error = 'مجوز مدیریت پیکربندی هوش مصنوعی را ندارید.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final cfg = await ref.read(aiGatewayRepositoryProvider).getConfig(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _applyName(cfg.name);
        _refCtrl.text = cfg.credentialsFileRef;
        _active = cfg.isActive;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      // Not configured yet is OK — start with defaults.
      setState(() {
        _loading = false;
        _applyName('openai');
        _refCtrl.clear();
        _active = true;
        _error = null;
      });
      // Surface unexpected API validation if message is not the soft default.
      final msg = centersApiError(e, '');
      if (msg.isNotEmpty &&
          msg != AiGatewayStrings.notConfigured &&
          !msg.contains('پیکربندی')) {
        ToastService().showError(context, msg);
      }
    }
  }

  Future<void> save() async {
    if (widget.busy.value) return;
    final name = _provider == 'custom'
        ? _customCtrl.text.trim()
        : _provider.trim();
    if (name.isEmpty) {
      ToastService().showError(context, 'نام ارائه‌دهنده الزامی است');
      return;
    }
    widget.busy.value = true;
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final cfg = await ref.read(aiGatewayRepositoryProvider).updateConfig(
            name: name,
            credentialsFileRef: _refCtrl.text.trim(),
            isActive: _active,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _applyName(cfg.name);
        _refCtrl.text = cfg.credentialsFileRef;
        _active = cfg.isActive;
      });
      widget.busy.value = false;
      ToastService().showSuccess(context, 'پیکربندی ذخیره شد');
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      ToastService().showError(
        context,
        centersApiError(e, AiGatewayStrings.notConfigured),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return AdminEmptyState(
        title: 'خطا',
        subtitle: _error!,
        icon: Icons.lock_outline,
      );
    }
    return SingleChildScrollView(
      child: CentersStudioFormCard(
        title: AiGatewayStrings.configTitle,
        subtitle:
            'ارائه‌دهنده را انتخاب کنید. کلید API فعلاً لازم نیست؛ فقط نام و وضعیت ذخیره می‌شود.',
        icon: Icons.smart_toy_outlined,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const KitFieldLabel('ارائه‌دهنده', required: true),
            AdminDropdown<String>(
              value: _provider,
              items: [
                for (final p in _aiProviders) (p, p),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() => _provider = v);
              },
            ),
            if (_provider == 'custom') ...[
              const SizedBox(height: 14),
              KitTextField(
                controller: _customCtrl,
                label: 'نام ارائه‌دهنده سفارشی',
                icon: Icons.smart_toy_outlined,
                required: true,
                hint: 'مثلاً my-provider',
              ),
            ],
            const SizedBox(height: 14),
            KitTextField(
              controller: _refCtrl,
              label: AiGatewayStrings.credentialsRefHint,
              icon: Icons.folder_outlined,
              ltr: true,
              hint: 'اختیاری — فعلاً خالی بگذارید',
            ),
            const SizedBox(height: 16),
            CentersSwitchCard(
              title: 'فعال بودن درگاه',
              subtitle: _active
                  ? 'درگاه برای پیش‌نویس‌ها در دسترس است'
                  : 'درگاه خاموش است و تماسی برقرار نمی‌شود',
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── 6. Modules ──────────────────────────────────────────────────────────────

Future<bool?> showCenterModulesDialog(
  BuildContext context, {
  required List<CenterModuleRow> modules,
  required bool canManage,
}) {
  final nav = CentersDialogNav();
  final key = GlobalKey<_ModulesDialogBodyState>();
  final busy = ValueNotifier(false);

  return showAdminDialog<bool>(
    context,
    title: CentersStrings.cardModules,
    subtitle: CentersStrings.cardModulesHelp,
    icon: Icons.widgets_outlined,
    width: 620,
    height: 600,
    onClose: () {
      if (busy.value) return;
      nav.pop(false);
    },
    body: _attachNav(
      nav,
      _ModulesDialogBody(
        key: key,
        initial: modules,
        canManage: canManage,
        busy: busy,
        onSaved: () => nav.pop(true),
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () {
          if (busy.value) return;
          nav.pop(false);
        },
      ),
      if (canManage) ...[
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ذخیره ماژول‌ها',
          icon: Icons.extension_outlined,
          onPressed: () => key.currentState?.save(),
        ),
      ],
    ],
  ).whenComplete(busy.dispose);
}

class _ModulesDialogBody extends ConsumerStatefulWidget {
  const _ModulesDialogBody({
    super.key,
    required this.initial,
    required this.canManage,
    required this.busy,
    required this.onSaved,
  });

  final List<CenterModuleRow> initial;
  final bool canManage;
  final ValueNotifier<bool> busy;
  final VoidCallback onSaved;

  @override
  ConsumerState<_ModulesDialogBody> createState() => _ModulesDialogBodyState();
}

class _ModulesDialogBodyState extends ConsumerState<_ModulesDialogBody> {
  late List<CenterModuleRow> _modules;

  @override
  void initState() {
    super.initState();
    _modules = List.of(widget.initial);
  }

  Future<void> save() async {
    if (!widget.canManage || widget.busy.value) return;
    widget.busy.value = true;
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    try {
      final rows = await ref.read(centersRepositoryProvider).putModules(
            _modules,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() => _modules = rows);
      ToastService().showSuccess(context, 'ماژول‌ها ذخیره شد');
      widget.onSaved();
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      ToastService().showError(
        context,
        centersApiError(e, 'ذخیره ماژول‌ها ناموفق بود'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.canManage) {
      return const AdminEmptyState(
        title: 'مجوز مدیریت ماژول ندارید',
        subtitle: 'برای تغییر ماژول‌ها با مدیر سیستم هماهنگ کنید',
        icon: Icons.lock_outline,
      );
    }
    if (_modules.isEmpty) {
      return const AdminEmptyState(
        title: 'ماژولی تعریف نشده',
        subtitle: 'ماژول‌های مرکز از سرور بارگذاری نشده‌اند',
        icon: Icons.widgets_outlined,
      );
    }
    return SingleChildScrollView(
      child: CentersStudioFormCard(
        title: 'ماژول‌های مرکز',
        subtitle: 'ماژول‌های هسته‌ای همیشه روشن می‌مانند',
        icon: Icons.widgets_outlined,
        child: Column(
          children: [
            for (var i = 0; i < _modules.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              Builder(
                builder: (_) {
                  final m = _modules[i];
                  final on = m.isActive && m.isAvailable;
                  return CentersSwitchCard(
                    title: m.moduleName,
                    subtitle: m.isCore
                        ? 'هسته‌ای — غیرقابل خاموشی'
                        : (on ? 'فعال برای این مرکز' : 'غیرفعال'),
                    value: on,
                    enabled: !m.isCore,
                    onChanged: m.isCore
                        ? null
                        : (v) {
                            setState(() {
                              _modules = [
                                for (var j = 0; j < _modules.length; j++)
                                  if (j == i)
                                    CenterModuleRow(
                                      moduleName: m.moduleName,
                                      isActive: v,
                                      isAvailable: v,
                                      isCore: m.isCore,
                                    )
                                  else
                                    _modules[j],
                              ];
                            });
                          },
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Policies (kept from previous manage tabs) ───────────────────────────────

Future<bool?> showCenterPoliciesDialog(
  BuildContext context, {
  required CenterProfileData profile,
  required bool canManage,
}) {
  final nav = CentersDialogNav();
  final key = GlobalKey<_PoliciesDialogBodyState>();
  final busy = ValueNotifier(false);

  return showAdminDialog<bool>(
    context,
    title: CentersStrings.cardPolicies,
    subtitle: CentersStrings.cardPoliciesHelp,
    icon: Icons.policy_outlined,
    width: 780,
    height: 660,
    onClose: () {
      if (busy.value) return;
      nav.pop(false);
    },
    body: _attachNav(
      nav,
      _PoliciesDialogBody(
        key: key,
        profile: profile,
        canManage: canManage,
        busy: busy,
        onSaved: () => nav.pop(true),
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () {
          if (busy.value) return;
          nav.pop(false);
        },
      ),
      if (canManage) ...[
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: 'ذخیره سیاست و قالب‌ها',
          icon: Icons.save_outlined,
          onPressed: () => key.currentState?.save(),
        ),
      ],
    ],
  ).whenComplete(busy.dispose);
}

class _PoliciesDialogBody extends ConsumerStatefulWidget {
  const _PoliciesDialogBody({
    super.key,
    required this.profile,
    required this.canManage,
    required this.busy,
    required this.onSaved,
  });

  final CenterProfileData profile;
  final bool canManage;
  final ValueNotifier<bool> busy;
  final VoidCallback onSaved;

  @override
  ConsumerState<_PoliciesDialogBody> createState() =>
      _PoliciesDialogBodyState();
}

class _PoliciesDialogBodyState extends ConsumerState<_PoliciesDialogBody> {
  late final TextEditingController _bufferCtrl;
  late final TextEditingController _leadCtrl;
  late final TextEditingController _cancelBeforeCtrl;
  late final TextEditingController _cancelPenaltyPctCtrl;
  late final TextEditingController _cancelPenaltyAmtCtrl;
  late final TextEditingController _noShowPenaltyCtrl;
  late final TextEditingController _sms24Ctrl;
  late final TextEditingController _sms2Ctrl;
  late bool _walletCreditOnCancel;
  late Map<String, dynamic> _workingHours;
  int? _tpl24Id;
  int? _tpl2Id;
  bool _remindersLoading = false;

  @override
  void initState() {
    super.initState();
    final cp = widget.profile.cancelPolicy;
    final ns = widget.profile.noShowPolicy;
    _workingHours = Map<String, dynamic>.from(widget.profile.workingHours);
    _bufferCtrl = TextEditingController(
      text:
          '${_workingHours['inter_session_buffer_minutes'] ?? _workingHours['buffer_minutes'] ?? 10}',
    );
    _leadCtrl = TextEditingController(
      text: '${_workingHours['online_booking_lead_hours'] ?? 2}',
    );
    _cancelBeforeCtrl = TextEditingController(
      text: '${cp['cancel_before_hours'] ?? 24}',
    );
    _cancelPenaltyPctCtrl = TextEditingController(
      text: '${cp['cancel_penalty_percent'] ?? 0}',
    );
    _cancelPenaltyAmtCtrl = TextEditingController(
      text: '${cp['cancel_penalty_amount'] ?? 0}',
    );
    _noShowPenaltyCtrl = TextEditingController(
      text: '${ns['no_show_penalty_amount'] ?? cp['no_show_penalty_amount'] ?? 0}',
    );
    _walletCreditOnCancel = cp['wallet_credit_on_cancel'] != false;
    _sms24Ctrl = TextEditingController();
    _sms2Ctrl = TextEditingController();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _loadReminderTemplates());
  }

  @override
  void dispose() {
    _bufferCtrl.dispose();
    _leadCtrl.dispose();
    _cancelBeforeCtrl.dispose();
    _cancelPenaltyPctCtrl.dispose();
    _cancelPenaltyAmtCtrl.dispose();
    _noShowPenaltyCtrl.dispose();
    _sms24Ctrl.dispose();
    _sms2Ctrl.dispose();
    super.dispose();
  }

  Future<void> _loadReminderTemplates() async {
    if (_remindersLoading) return;
    setState(() => _remindersLoading = true);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final res = await ApiClient().dio.get(
        '/api/v1/messaging/templates/',
        queryParameters: {
          'center_id': center.centerId,
          'region_id': center.regionId,
        },
      );
      final raw = res.data;
      final list = raw is Map
          ? ((raw['data'] as List?) ?? (raw['results'] as List?) ?? const [])
          : (raw is List ? raw : const []);
      Map<String, dynamic>? findTpl(String event) {
        Map<String, dynamic>? platform;
        for (final item in list) {
          if (item is! Map) continue;
          final m = Map<String, dynamic>.from(item);
          if ((m['event_type'] as String?) != event) continue;
          final cid = (m['center_id'] as num?)?.toInt() ?? -1;
          if (cid == center.centerId) return m;
          if (cid <= 0) platform = m;
        }
        return platform;
      }

      final t24 = findTpl('session_reminder_24h');
      final t2 = findTpl('session_reminder_2h');
      if (!mounted) return;
      setState(() {
        _tpl24Id = (t24?['id'] as num?)?.toInt();
        _tpl2Id = (t2?['id'] as num?)?.toInt();
        _sms24Ctrl.text =
            (t24?['sms_body'] as String?)?.trim().isNotEmpty == true
                ? (t24!['sms_body'] as String)
                : (t24?['body'] as String?) ??
                    '{first_name} عزیز، جلسه شما فردا ساعت {start_at} است.';
        _sms2Ctrl.text =
            (t2?['sms_body'] as String?)?.trim().isNotEmpty == true
                ? (t2!['sms_body'] as String)
                : (t2?['body'] as String?) ??
                    '{first_name} عزیز، جلسه شما دو ساعت دیگر ({start_at}) آغاز می‌شود.';
        _remindersLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _remindersLoading = false);
      ToastService().showError(
        context,
        centersApiError(e, 'بارگذاری قالب یادآوری ناموفق بود'),
      );
    }
  }

  Future<void> _upsertReminderTemplate({
    required String eventType,
    required int? existingId,
    required String title,
    required String smsBody,
    required int centerId,
    required int regionId,
  }) async {
    final dio = ApiClient().dio;
    final body = {
      'title': title,
      'body': smsBody,
      'sms_body': smsBody,
      'channel_in_app': true,
      'channel_sms': true,
      'event_type': eventType,
      'module': 'service_sessions',
      'category': 'transactional',
      'is_active': true,
      'center_id': centerId,
      'region_id': regionId,
      'code': 'center.$centerId.$eventType',
    };
    if (existingId != null && existingId > 0) {
      final getRes = await dio.get(
        '/api/v1/messaging/templates/$existingId/',
        queryParameters: {'center_id': centerId, 'region_id': regionId},
      );
      final raw = getRes.data;
      final data = raw is Map
          ? (raw['data'] is Map
              ? Map<String, dynamic>.from(raw['data'] as Map)
              : Map<String, dynamic>.from(raw))
          : <String, dynamic>{};
      final tplCenter = (data['center_id'] as num?)?.toInt() ?? -1;
      if (tplCenter == centerId) {
        await dio.patch(
          '/api/v1/messaging/templates/$existingId/',
          data: {
            'title': title,
            'body': smsBody,
            'sms_body': smsBody,
            'channel_sms': true,
            'is_active': true,
          },
          queryParameters: {'center_id': centerId, 'region_id': regionId},
        );
        return;
      }
    }
    await dio.post(
      '/api/v1/messaging/templates/',
      data: body,
      queryParameters: {'center_id': centerId, 'region_id': regionId},
    );
  }

  Future<void> save() async {
    if (!widget.canManage || widget.busy.value) return;
    widget.busy.value = true;
    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final repo = ref.read(centersRepositoryProvider);
    final hours = Map<String, dynamic>.from(_workingHours);
    hours['inter_session_buffer_minutes'] =
        int.tryParse(_bufferCtrl.text.trim()) ?? 10;
    hours['buffer_minutes'] = hours['inter_session_buffer_minutes'];
    hours['online_booking_lead_hours'] =
        int.tryParse(_leadCtrl.text.trim()) ?? 2;
    final cancelPolicy = {
      'cancel_before_hours':
          int.tryParse(_cancelBeforeCtrl.text.trim()) ?? 24,
      'cancel_penalty_percent':
          num.tryParse(_cancelPenaltyPctCtrl.text.trim()) ?? 0,
      'cancel_penalty_amount':
          int.tryParse(_cancelPenaltyAmtCtrl.text.trim()) ?? 0,
      'wallet_credit_on_cancel': _walletCreditOnCancel,
      'currency': 'IRT',
    };
    final noShowPolicy = {
      'no_show_penalty_amount':
          int.tryParse(_noShowPenaltyCtrl.text.trim()) ?? 0,
      'currency': 'IRT',
    };
    try {
      await repo.patchMe(
        {
          'working_hours': hours,
          'cancel_policy': cancelPolicy,
          'no_show_policy': noShowPolicy,
          'penalty_policy': {
            ...cancelPolicy,
            ...noShowPolicy,
          },
        },
        centerId: center.centerId,
        regionId: center.regionId,
      );
      await _upsertReminderTemplate(
        eventType: 'session_reminder_24h',
        existingId: _tpl24Id,
        title: 'یادآوری جلسه (۲۴ ساعت)',
        smsBody: _sms24Ctrl.text.trim(),
        centerId: center.centerId,
        regionId: center.regionId,
      );
      await _upsertReminderTemplate(
        eventType: 'session_reminder_2h',
        existingId: _tpl2Id,
        title: 'یادآوری جلسه (۲ ساعت)',
        smsBody: _sms2Ctrl.text.trim(),
        centerId: center.centerId,
        regionId: center.regionId,
      );
      if (!mounted) return;
      ToastService().showSuccess(context, 'سیاست لغو و قالب‌ها ذخیره شد');
      widget.onSaved();
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      ToastService().showError(
        context,
        centersApiError(e, 'ذخیره سیاست ناموفق بود'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final can = widget.canManage;
    return SingleChildScrollView(
      child: Column(
        children: [
          CentersStudioFormCard(
            title: 'قوانین نوبت‌دهی',
            subtitle: 'بافر بین جلسات و مهلت رزرو آنلاین برای تقویم و پذیرش',
            icon: Icons.schedule_outlined,
            child: CentersTwoCol(
              left: KitTextField(
                controller: _bufferCtrl,
                label: 'بافر پیش‌فرض بین جلسات (دقیقه)',
                icon: IconsaxPlusLinear.timer_1,
                enabled: can,
                ltr: true,
                keyboardType: TextInputType.number,
                hint: 'مثلاً ۱۰',
              ),
              right: KitTextField(
                controller: _leadCtrl,
                label: 'مهلت رزرو آنلاین (ساعت)',
                icon: IconsaxPlusLinear.calendar,
                enabled: can,
                ltr: true,
                keyboardType: TextInputType.number,
                hint: 'مثلاً ۲',
              ),
            ),
          ),
          const SizedBox(height: 14),
          CentersStudioFormCard(
            title: 'سیاست لغو نوبت (<۲۴ ساعت)',
            subtitle:
                'قوانین لغو کمتر از ۲۴ ساعت، جریمه، و تبدیل مانده به اعتبار کیف پول',
            icon: Icons.policy_outlined,
            child: Column(
              children: [
                CentersTwoCol(
                  left: KitTextField(
                    controller: _cancelBeforeCtrl,
                    label: 'مهلت رایگان لغو (ساعت)',
                    icon: IconsaxPlusLinear.clock,
                    enabled: can,
                    ltr: true,
                    keyboardType: TextInputType.number,
                  ),
                  right: KitTextField(
                    controller: _cancelPenaltyPctCtrl,
                    label: 'جریمه درصدی (%)',
                    icon: IconsaxPlusLinear.percentage_circle,
                    enabled: can,
                    ltr: true,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(height: 12),
                CentersTwoCol(
                  left: KitTextField(
                    controller: _cancelPenaltyAmtCtrl,
                    label: 'جریمه ثابت (ریال)',
                    icon: IconsaxPlusLinear.money,
                    enabled: can,
                    ltr: true,
                    keyboardType: TextInputType.number,
                  ),
                  right: KitTextField(
                    controller: _noShowPenaltyCtrl,
                    label: 'جریمه عدم حضور (ریال)',
                    icon: IconsaxPlusLinear.money_forbidden,
                    enabled: can,
                    ltr: true,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(height: 8),
                CentersSwitchCard(
                  title: 'تبدیل مانده پرداخت به اعتبار کیف پول',
                  subtitle: 'پس از لغو مشمول جریمه، مانده به کیف پول واریز شود',
                  value: _walletCreditOnCancel,
                  enabled: can,
                  onChanged: can
                      ? (v) => setState(() => _walletCreditOnCancel = v)
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CentersStudioFormCard(
            title: 'قالب پیامک یادآوری (W1-07)',
            subtitle: 'یادآوری فارسی ۲۴ ساعت و ۲ ساعت قبل از جلسه',
            icon: Icons.sms_outlined,
            child: _remindersLoading
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : Column(
                    children: [
                      KitTextField(
                        controller: _sms24Ctrl,
                        label: 'یادآوری ۲۴ ساعت قبل',
                        icon: IconsaxPlusLinear.sms,
                        enabled: can,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 12),
                      KitTextField(
                        controller: _sms2Ctrl,
                        label: 'یادآوری ۲ ساعت قبل',
                        icon: IconsaxPlusLinear.sms,
                        enabled: can,
                        maxLines: 3,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ─── Service catalog (W1-03) ─────────────────────────────────────────────────

Future<void> showCenterServiceCatalogDialog(BuildContext context) {
  final nav = CentersDialogNav();
  return showAdminDialog<void>(
    context,
    title: CentersStrings.cardCatalog,
    subtitle: CentersStrings.cardCatalogHelp,
    icon: Icons.miscellaneous_services_outlined,
    width: 780,
    height: 660,
    onClose: nav.pop,
    body: _attachNav(nav, const _CatalogDialogBody()),
    actions: [
      KitSecondaryButton(label: 'بستن', onPressed: nav.pop),
    ],
  );
}

class _CatalogDialogBody extends ConsumerStatefulWidget {
  const _CatalogDialogBody();

  @override
  ConsumerState<_CatalogDialogBody> createState() => _CatalogDialogBodyState();
}

class _CatalogDialogBodyState extends ConsumerState<_CatalogDialogBody> {
  bool _loading = true;
  String? _error;
  List<ServiceData> _rows = const [];

  static const _poolLabels = <String, String>{
    'general_room': 'اتاق عمومی',
    'play_therapy': 'اتاق بازی‌درمانی',
    'neurofeedback': 'نوروفیدبک',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!ref.read(canViewServiceCatalogProvider)) {
      setState(() {
        _loading = false;
        _error = 'مجوز مشاهده کاتالوگ خدمات را ندارید.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows = await ref.read(serviceCatalogRepositoryProvider).listServices(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = centersApiError(e, 'خطا در دریافت کاتالوگ');
      });
    }
  }

  String _modeLabel(ServiceData s) {
    final modes = s.deliveryModes.toSet();
    final hasIn = modes.contains('in_person');
    final hasOn = modes.contains('online');
    if (hasIn && hasOn) return 'حضوری و آنلاین';
    if (hasIn) return 'حضوری';
    if (hasOn) return 'آنلاین';
    if (modes.contains('phone')) return 'تلفنی';
    return '—';
  }

  String _poolLabel(ServiceData s) {
    final code = s.requiredResourcePool;
    if (code.isEmpty) return 'بدون گروه منابع';
    return _poolLabels[code] ?? code;
  }

  String _depositLabel(ServiceData s) {
    final rule = s.depositRule;
    final mode = '${rule['mode'] ?? 'none'}';
    final value = rule['value'];
    if (mode == 'percent') return 'بیعانه $value٪';
    if (mode == 'fixed') {
      return 'بیعانه ${CommerceFormat.money((value as num?)?.toInt() ?? 0)}';
    }
    return 'بدون بیعانه';
  }

  Future<void> _openForm({ServiceData? existing}) async {
    if (!ref.read(canManageServiceCatalogProvider) && existing == null) return;
    final ok = await showServiceFormDialog(context, existing: existing);
    if (ok == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AdminEmptyState(
            title: 'خطا',
            subtitle: _error!,
            icon: Icons.error_outline,
          ),
          const SizedBox(height: 12),
          KitSecondaryButton(label: 'تلاش مجدد', onPressed: _load),
        ],
      );
    }
    final canManage = ref.watch(canManageServiceCatalogProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CentersStudioFormCard(
          title: 'تعرفه‌های پایه مرکز',
          subtitle:
              'این فهرست توسط بسته‌های اشتراک و تقویم برای مدت، قیمت و منبع استفاده می‌شود',
          icon: Icons.miscellaneous_services_outlined,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${CommerceFormat.qty(_rows.length)} خدمت در کاتالوگ',
                  style: AdminText.headerHelp,
                ),
              ),
              if (canManage)
                KitPrimaryButton(
                  label: 'خدمت جدید',
                  icon: Icons.add,
                  onPressed: () => _openForm(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _rows.isEmpty
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const AdminEmptyState(
                      title: 'خدمتی ثبت نشده',
                      subtitle: 'اولین خدمت پایه مرکز را اضافه کنید',
                      icon: Icons.miscellaneous_services_outlined,
                    ),
                    if (canManage) ...[
                      const SizedBox(height: 12),
                      KitPrimaryButton(
                        label: 'افزودن خدمت',
                        onPressed: () => _openForm(),
                      ),
                    ],
                  ],
                )
              : ListView.separated(
                  itemCount: _rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final s = _rows[i];
                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: canManage ? () => _openForm(existing: s) : null,
                        borderRadius:
                            BorderRadius.circular(AdminTokens.radiusSm),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                          decoration: BoxDecoration(
                            color: context.cardBackground,
                            borderRadius:
                                BorderRadius.circular(AdminTokens.radiusSm),
                            border: Border.all(color: context.outlineVariant),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.name,
                                      style: AdminText.ts(
                                        AdminText.cardTitle,
                                        FontWeight.w700,
                                        context.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${s.durationMinutes} دقیقه · '
                                      '${CommerceFormat.money(s.basePrice)} · '
                                      '${_modeLabel(s)} · '
                                      '${_poolLabel(s)} · '
                                      '${_depositLabel(s)}',
                                      style: AdminText.headerHelp,
                                    ),
                                  ],
                                ),
                              ),
                              if (!s.isActive)
                                Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: Text(
                                    'غیرفعال',
                                    style: AdminText.ts(
                                      11.5,
                                      FontWeight.w700,
                                      const Color(0xFFB54708),
                                    ),
                                  ),
                                ),
                              if (canManage)
                                Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                  color: context.outlineVariant,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ─── AI + Modules combined ───────────────────────────────────────────────────

Future<bool?> showCenterAiModulesDialog(
  BuildContext context, {
  required List<CenterModuleRow> modules,
  required bool canManageModules,
}) {
  final nav = CentersDialogNav();
  final modulesKey = GlobalKey<_ModulesDialogBodyState>();
  final aiKey = GlobalKey<_AiDialogBodyState>();
  final busy = ValueNotifier(false);
  var modulesDirtySaved = false;

  return showAdminDialog<bool>(
    context,
    title: CentersStrings.cardAiModules,
    subtitle: CentersStrings.cardAiModulesHelp,
    icon: Icons.smart_toy_outlined,
    width: 780,
    height: 660,
    onClose: () {
      if (busy.value) return;
      nav.pop(modulesDirtySaved);
    },
    body: _attachNav(
      nav,
      SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 320,
              child: _AiDialogBody(key: aiKey, busy: busy),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 360,
              child: _ModulesDialogBody(
                key: modulesKey,
                initial: modules,
                canManage: canManageModules,
                busy: busy,
                onSaved: () => modulesDirtySaved = true,
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () {
          if (busy.value) return;
          nav.pop(modulesDirtySaved);
        },
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ذخیره AI و ماژول‌ها',
        icon: Icons.save_outlined,
        onPressed: () async {
          if (busy.value) return;
          await aiKey.currentState?.save();
          if (canManageModules) {
            await modulesKey.currentState?.save();
          }
          busy.value = false;
          nav.pop(true);
        },
      ),
    ],
  ).whenComplete(busy.dispose);
}

// ─── Resources + role mapping wrappers ───────────────────────────────────────

Future<void> showCenterResourcesDialog(BuildContext context) {
  final nav = CentersDialogNav();
  return showAdminDialog<void>(
    context,
    title: CentersStrings.cardResources,
    subtitle: CentersStrings.cardResourcesHelp,
    icon: Icons.meeting_room_outlined,
    width: 780,
    height: 660,
    onClose: nav.pop,
    body: _attachNav(
      nav,
      const ResourcesManageView(embedded: true),
    ),
    actions: [
      KitSecondaryButton(label: 'بستن', onPressed: nav.pop),
    ],
  );
}

Future<bool?> showCenterRoleMappingManageDialog(
  BuildContext context, {
  required bool canManage,
}) {
  final nav = CentersDialogNav();
  final panelKey = GlobalKey<CenterRoleMappingPanelState>();
  final busy = ValueNotifier(false);

  return showAdminDialog<bool>(
    context,
    title: CentersStrings.roleMappingDialogTitle,
    subtitle: CentersStrings.roleMappingDialogSubtitle,
    icon: Icons.account_tree_outlined,
    width: 780,
    height: 660,
    onClose: () {
      if (busy.value) return;
      nav.pop(false);
    },
    body: _attachNav(
      nav,
      CenterRoleMappingPanel(
        key: panelKey,
        canManage: canManage,
      ),
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () {
          if (busy.value) return;
          nav.pop(false);
        },
      ),
      if (canManage) ...[
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: busy,
          label: CentersStrings.save,
          icon: Icons.save_outlined,
          onPressed: () async {
            busy.value = true;
            try {
              final ok = await panelKey.currentState?.save() ?? false;
              if (ok && context.mounted) nav.pop(true);
            } finally {
              busy.value = false;
            }
          },
        ),
      ],
    ],
  ).whenComplete(busy.dispose);
}
