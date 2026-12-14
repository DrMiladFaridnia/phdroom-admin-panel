import 'package:ai_gateway/ai_gateway.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/api_error.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';

class AiGatewayConfigView extends ConsumerStatefulWidget {
  const AiGatewayConfigView({super.key});

  @override
  ConsumerState<AiGatewayConfigView> createState() =>
      _AiGatewayConfigViewState();
}

class _AiGatewayConfigViewState extends ConsumerState<AiGatewayConfigView> {
  bool _loading = true;
  bool _saving = false;
  String? _error;
  AiConfigData? _config;
  final _nameCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  bool _active = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _refCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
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
        _config = cfg;
        _nameCtrl.text = cfg.name;
        _refCtrl.text = cfg.credentialsFileRef;
        _active = cfg.isActive;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      setState(() {
        _loading = false;
        _error = msg.isNotEmpty ? msg : AiGatewayStrings.notConfigured;
      });
    }
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ToastService().showError(context, 'نام ارائه‌دهنده الزامی است');
      return;
    }
    setState(() => _saving = true);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final cfg = await ref.read(aiGatewayRepositoryProvider).updateConfig(
            name: _nameCtrl.text.trim(),
            credentialsFileRef: _refCtrl.text.trim(),
            isActive: _active,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _config = cfg;
        _nameCtrl.text = cfg.name;
        _refCtrl.text = cfg.credentialsFileRef;
        _active = cfg.isActive;
        _saving = false;
      });
      ToastService().showSuccess(context, 'پیکربندی ذخیره شد');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      final msg = e is DioException
          ? e.friendlyMessage.trim()
          : e.toString().trim();
      ToastService().showError(
        context,
        msg.isNotEmpty ? msg : AiGatewayStrings.notConfigured,
      );
    }
  }

  String? _periodNote(String key) {
    final direct = DateTime.tryParse(key);
    if (direct != null) return CommerceFormat.date(direct);
    final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(key.trim());
    if (match == null) return null;
    final parsed = DateTime.tryParse('${match.group(1)}-${match.group(2)}-01');
    return CommerceFormat.date(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final canManage = ref.watch(canManageAiGatewayProvider);
    if (!canManage) {
      return const Scaffold(
        body: AdminEmptyState(
          title: 'دسترسی محدود',
          subtitle: 'مجوز مدیریت پیکربندی هوش مصنوعی را ندارید.',
          icon: Icons.lock_outline,
        ),
      );
    }
    final usage = _config?.usage;
    final ready = _config?.providerReady ?? false;
    final creds = _config?.credentialsConfigured ?? false;
    final baseReady = _config?.baseUrlConfigured ?? false;
    final waiting = _config?.waitingForOperator ?? false;
    final pending = !ready || waiting;

    return AdminPage(
      loading: _loading,
      error: _error ?? '',
      onRetry: _load,
      kpis: [
        AdminKpiData(
          label: 'وضعیت اتصال',
          value: ready ? 'آماده' : 'منتظر',
          icon: Icons.cloud_done_outlined,
          tone: ready ? KpiTone.green : KpiTone.orange,
          note: pending ? AiGatewayStrings.waitingForOperator : null,
        ),
        AdminKpiData(
          label: 'فعال',
          value: _active ? 'فعال' : 'غیرفعال',
          icon: Icons.power_settings_new,
          tone: _active ? KpiTone.blue : KpiTone.red,
        ),
        AdminKpiData(
          label: 'مرجع اعتبار',
          value: creds ? 'ثبت‌شده' : 'خالی',
          note: 'فقط مسیر فایل',
          icon: Icons.key_outlined,
          tone: KpiTone.purple,
        ),
        if (usage != null)
          AdminKpiData(
            label: 'تماس‌ها',
            value: CommerceFormat.qty(usage.callCount),
            note: _periodNote(usage.periodKey),
            icon: Icons.bar_chart_outlined,
            tone: KpiTone.teal,
          )
        else
          AdminKpiData(
            label: 'نشانی سرویس',
            value: baseReady ? 'آماده' : 'ناقص',
            icon: Icons.link_outlined,
            tone: baseReady ? KpiTone.teal : KpiTone.orange,
          ),
      ],
      filter: AdminFilterBar(
        children: [
          AdminButton(
            label: _saving ? 'در حال ذخیره' : AiGatewayStrings.saveConfig,
            icon: Icons.save_outlined,
            onPressed: _saving ? null : _save,
          ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _load,
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (pending && !_loading) ...[
              const AdminEmptyState(
                title: AiGatewayStrings.waitingForOperator,
                subtitle:
                    'ارائه‌دهنده هنوز آماده نیست. فقط مسیر فایل اعتبار را ثبت کنید؛ خود کلید در این صفحه وارد یا نمایش داده نمی‌شود.',
                icon: Icons.hourglass_top_rounded,
              ),
              const SizedBox(height: 16),
            ],
            _ConfigCard(
              waiting: waiting,
              baseReady: baseReady,
              creds: creds,
              nameCtrl: _nameCtrl,
              refCtrl: _refCtrl,
              active: _active,
              onActive: (v) => setState(() => _active = v),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfigCard extends StatelessWidget {
  const _ConfigCard({
    required this.waiting,
    required this.baseReady,
    required this.creds,
    required this.nameCtrl,
    required this.refCtrl,
    required this.active,
    required this.onActive,
  });

  final bool waiting;
  final bool baseReady;
  final bool creds;
  final TextEditingController nameCtrl;
  final TextEditingController refCtrl;
  final bool active;
  final ValueChanged<bool> onActive;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      decoration: AdminTokens.surface(context, softFill: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AiGatewayStrings.configTitle, style: AdminText.header),
          const SizedBox(height: 4),
          Text(
            'فقط مرجع فایل اعتبار ذخیره می‌شود. خود کلید در این صفحه وارد یا نمایش داده نمی‌شود.',
            style: AdminText.headerHelp,
          ),
          const SizedBox(height: 18),
          KitTextField(
            controller: nameCtrl,
            label: 'نام ارائه‌دهنده',
            icon: Icons.smart_toy_outlined,
            required: true,
            hint: 'نام سرویس هوش مصنوعی',
          ),
          const SizedBox(height: 14),
          KitTextField(
            controller: refCtrl,
            label: AiGatewayStrings.credentialsRefHint,
            icon: Icons.folder_outlined,
            ltr: true,
            hint: '/run/secrets/provider.ref',
          ),
          const SizedBox(height: 16),
          _SwitchRow(
            title: 'فعال بودن درگاه',
            subtitle: active
                ? 'درگاه برای پیش‌نویس‌ها در دسترس است'
                : 'درگاه خاموش است و تماسی برقرار نمی‌شود',
            value: active,
            onChanged: onActive,
          ),
          const SizedBox(height: 12),
          _StatusRow(
            label: 'مرجع فایل',
            value: creds ? 'ثبت‌شده' : 'ثبت نشده',
          ),
          const SizedBox(height: 8),
          _StatusRow(
            label: 'نشانی سرویس',
            value: baseReady ? 'پیکربندی‌شده' : 'ناقص',
          ),
          if (waiting) ...[
            const SizedBox(height: 14),
            Text(
              AiGatewayStrings.waitingForOperator,
              style: adminCellStyle(color: AdminTokens.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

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
          KitToggle(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: adminCellStyle(color: AdminTokens.muted)),
        ),
        Text(value, style: adminCellStyle(bold: true)),
      ],
    );
  }
}
