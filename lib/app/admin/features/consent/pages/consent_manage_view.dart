// Admin · consent templates / client history / sign & revoke.
// Admin UI Kit (mobile + desktop) — single menu; dialogs for forms.

import 'package:consent/consent.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class ConsentManageView extends ConsumerStatefulWidget {
  const ConsentManageView({super.key});

  @override
  ConsumerState<ConsentManageView> createState() => _ConsentManageViewState();
}

class _ConsentManageViewState extends ConsumerState<ConsentManageView> {
  int _tab = 0;
  bool _loading = true;
  String? _error;

  List<ConsentTemplateData> _templates = const [];
  List<ConsentRecordData> _records = const [];

  final _customerIdCtrl = TextEditingController();
  bool _recordsLoading = false;

  static const _tabs = [
    (0, 'قالب‌ها'),
    (1, 'سوابق مراجع'),
    (2, 'امضا / ابطال'),
  ];

  static const _codeLabels = <String, String>{
    'treatment': 'درمان',
    'online_session': 'جلسه آنلاین',
    'recording': 'ضبط',
    'share_with_partner': 'اشتراک با شریک',
    'referral': 'ارجاع',
    'privacy': 'حریم خصوصی',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadTemplates());
  }

  @override
  void dispose() {
    _customerIdCtrl.dispose();
    super.dispose();
  }

  String _codeFa(String code) => _codeLabels[code] ?? code;

  Future<void> _loadTemplates() async {
    final canTemplates = ref.read(canManageConsentTemplatesProvider);
    final canRecords = ref.read(canViewConsentRecordsProvider);
    final canManage = ref.read(canManageConsentProvider);
    if (!canTemplates && !canRecords && !canManage) {
      setState(() {
        _loading = false;
        _error = null;
      });
      return;
    }
    if (!canTemplates) {
      setState(() {
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows = await ref.read(consentRepositoryProvider).listTemplates(
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _templates = rows;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت قالب‌های رضایت';
      });
    }
  }

  Future<void> _loadClientRecords() async {
    if (!ref.read(canViewConsentRecordsProvider)) return;
    final id = int.tryParse(_customerIdCtrl.text.trim());
    if (id == null || id <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('شناسه مراجع را وارد کنید')),
      );
      return;
    }
    setState(() => _recordsLoading = true);
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final rows = await ref.read(consentRepositoryProvider).listClientRecords(
            id,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _records = rows;
        _recordsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _recordsLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('دریافت سوابق ناموفق بود')),
      );
    }
  }

  Future<void> _templateDialog({ConsentTemplateData? existing}) async {
    if (!ref.read(canManageConsentTemplatesProvider)) return;
    var code = existing?.code ?? 'referral';
    final titleCtrl = TextEditingController(text: existing?.titleFa ?? '');
    final bodyCtrl = TextEditingController(text: existing?.body ?? '');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(
            existing == null
                ? 'افزودن قالب'
                : 'نسخه جدید قالب (v${existing.version + 1})',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (existing == null)
                  DropdownButtonFormField<String>(
                    value: code,
                    decoration: const InputDecoration(labelText: 'کد'),
                    items: [
                      for (final e in _codeLabels.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setLocal(() => code = v);
                    },
                  )
                else
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${_codeFa(existing.code)} · نسخه فعلی ${existing.version}',
                      style: AdminText.body,
                    ),
                  ),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'عنوان'),
                ),
                TextField(
                  controller: bodyCtrl,
                  decoration: const InputDecoration(labelText: 'متن'),
                  maxLines: 6,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(existing == null ? 'ایجاد' : 'انتشار نسخه'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;

    final center = p.Provider.of<CenterProvider>(context, listen: false);
    final repo = ref.read(consentRepositoryProvider);
    try {
      if (existing == null) {
        await repo.createTemplate(
          {
            'code': code,
            'title_fa': titleCtrl.text.trim(),
            'body': bodyCtrl.text.trim(),
          },
          centerId: center.centerId,
          regionId: center.regionId,
        );
      } else {
        await repo.publishNewVersion(
          existing.id,
          {
            'title_fa': titleCtrl.text.trim(),
            'body': bodyCtrl.text.trim(),
          },
          centerId: center.centerId,
          regionId: center.regionId,
        );
      }
      await _loadTemplates();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ذخیره قالب ناموفق بود')),
      );
    }
  }

  Future<void> _showBodyDialog(String title, String body) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(child: Text(body, style: AdminText.body)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('بستن'),
          ),
        ],
      ),
    );
  }

  Future<void> _signDialog() async {
    if (!ref.read(canManageConsentProvider)) return;
    final customerCtrl = TextEditingController();
    final subjectCtrl = TextEditingController();
    final otpCtrl = TextEditingController();
    var subjectType = 'customer';
    ConsentTemplateData? selected;
    final active = _templates.where((t) => t.isActive).toList();
    if (active.isNotEmpty) selected = active.first;

    final step1 = await showDialog<Map<String, dynamic>?>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('درخواست امضا (OTP)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: customerCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'شناسه مشتری امضاکننده',
                  ),
                ),
                DropdownButtonFormField<String>(
                  value: subjectType,
                  decoration: const InputDecoration(labelText: 'نوع موضوع'),
                  items: const [
                    DropdownMenuItem(
                      value: 'customer',
                      child: Text('خود مراجع'),
                    ),
                    DropdownMenuItem(
                      value: 'managed_person',
                      child: Text('فرد تحت سرپرستی'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setLocal(() => subjectType = v);
                  },
                ),
                TextField(
                  controller: subjectCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: subjectType == 'customer'
                        ? 'شناسه موضوع (= مشتری)'
                        : 'شناسه ManagedPerson',
                  ),
                ),
                DropdownButtonFormField<int>(
                  value: selected?.id,
                  decoration: const InputDecoration(labelText: 'قالب فعال'),
                  items: [
                    for (final t in active)
                      DropdownMenuItem(
                        value: t.id,
                        child: Text(
                          '${_codeFa(t.code)} v${t.version} — ${t.titleFa}',
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    setLocal(() {
                      selected = active.where((t) => t.id == v).firstOrNull;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () {
                final cid = int.tryParse(customerCtrl.text.trim());
                final sid = int.tryParse(subjectCtrl.text.trim());
                if (cid == null || sid == null || selected == null) return;
                Navigator.pop(ctx, {
                  'signer_customer_id': cid,
                  'subject_type': subjectType,
                  'subject_id': sid,
                  'template_id': selected!.id,
                });
              },
              child: const Text('ارسال کد'),
            ),
          ],
        ),
      ),
    );
    if (step1 == null || !mounted) return;

    try {
      final pending = await ref.read(consentRepositoryProvider).requestSign({
        ...step1,
        'scope': {'destinations': ['*']},
        'device_meta': {'via': 'admin_kit'},
      });
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('تأیید کد'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('کد به ****${pending.phoneTail} ارسال شد'),
              TextField(
                controller: otpCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'کد OTP'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ثبت رضایت'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      await ref.read(consentRepositoryProvider).confirmSign({
        'sign_token': pending.signToken,
        'otp': otpCtrl.text.trim(),
        'signer_customer_id': step1['signer_customer_id'],
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(ConsentStrings.signed)),
      );
      if (_customerIdCtrl.text.trim().isNotEmpty) {
        await _loadClientRecords();
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('امضا ناموفق بود')),
      );
    }
  }

  Future<void> _revokeDialog(ConsentRecordData record) async {
    if (!ref.read(canManageConsentProvider)) return;
    if (record.isRevoked) return;
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(ConsentStrings.revoke),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(labelText: 'دلیل ابطال'),
          maxLines: 2,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(ConsentStrings.revoke),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(consentRepositoryProvider).revoke(
            record.id,
            reason: reasonCtrl.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(ConsentStrings.revoked)),
      );
      await _loadClientRecords();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ابطال ناموفق بود')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canTemplates = ref.watch(canManageConsentTemplatesProvider);
    final canRecords = ref.watch(canViewConsentRecordsProvider);
    final canManage = ref.watch(canManageConsentProvider);
    if (!canTemplates && !canRecords && !canManage) {
      return const Scaffold(
        body: Center(child: Text(ConsentStrings.noPermission)),
      );
    }

    return AdminPage(
      loading: _loading && _tab == 0,
      error: _error ?? '',
      onRetry: _loadTemplates,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'قالب‌ها',
          value: '${_templates.length}',
          icon: Icons.description_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: '${_templates.where((t) => t.isActive).length}',
          icon: Icons.check_circle_outline,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'سوابق بارگذاری‌شده',
          value: '${_records.length}',
          icon: Icons.history,
          tone: KpiTone.orange,
        ),
      ],
      filter: Wrap(
        spacing: 8,
        children: [
          for (final entry in _tabs)
            ChoiceChip(
              label: Text(entry.$2),
              selected: _tab == entry.$1,
              onSelected: (_) => setState(() => _tab = entry.$1),
            ),
        ],
      ),
      child: SingleChildScrollView(
        child: switch (_tab) {
          0 => _templatesTab(canTemplates),
          1 => _recordsTab(canRecords, canManage),
          _ => _signTab(canManage),
        },
      ),
    );
  }

  Widget _templatesTab(bool canManage) {
    if (!canManage) {
      return const Text(ConsentStrings.noPermission);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => _templateDialog(),
            icon: const Icon(Icons.add),
            label: const Text('افزودن قالب'),
          ),
        ),
        if (_templates.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(ConsentStrings.empty),
          ),
        for (final t in _templates)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_codeFa(t.code)} · ${t.titleFa}',
                        style: AdminText.bodyBold,
                      ),
                      Text(
                        'نسخه ${t.version} · ${t.isActive ? 'فعال' : 'غیرفعال'}',
                        style: AdminText.body,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'متن',
                  onPressed: () => _showBodyDialog(t.titleFa, t.body),
                  icon: const Icon(Icons.article_outlined),
                ),
                if (t.isActive)
                  IconButton(
                    tooltip: 'نسخه جدید',
                    onPressed: () => _templateDialog(existing: t),
                    icon: const Icon(Icons.library_add_outlined),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _recordsTab(bool canView, bool canManage) {
    if (!canView) {
      return const Text(ConsentStrings.noPermission);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _customerIdCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'شناسه مراجع (customer_id)',
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _recordsLoading ? null : _loadClientRecords,
              child: const Text('بارگذاری'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_recordsLoading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_records.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(ConsentStrings.empty),
          )
        else
          for (final r in _records)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_codeFa(r.templateCode)} · v${r.templateVersion}',
                          style: AdminText.bodyBold,
                        ),
                        Text(
                          '${r.templateTitleFa} · ${r.isRevoked ? 'ابطال‌شده' : 'فعال'}',
                          style: AdminText.body,
                        ),
                        Text(r.signedAt, style: AdminText.body),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'متن امضاشده',
                    onPressed: () => _showBodyDialog(
                      'نسخه امضا ${r.templateVersion}',
                      r.signedBody,
                    ),
                    icon: const Icon(Icons.article_outlined),
                  ),
                  if (canManage && !r.isRevoked)
                    IconButton(
                      tooltip: ConsentStrings.revoke,
                      onPressed: () => _revokeDialog(r),
                      icon: const Icon(Icons.block_outlined),
                    ),
                ],
              ),
            ),
      ],
    );
  }

  Widget _signTab(bool canSign) {
    if (!canSign) {
      return const Text(ConsentStrings.noPermission);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'امضای رضایت با OTP برای مراجع (یا ولی) از همین پنل.',
          style: AdminText.body,
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: _templates.where((t) => t.isActive).isEmpty
                ? null
                : _signDialog,
            icon: const Icon(Icons.verified_user_outlined),
            label: const Text(ConsentStrings.signTitle),
          ),
        ),
        if (_templates.where((t) => t.isActive).isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text('ابتدا در تب قالب‌ها، قالب فعال بسازید.'),
          ),
      ],
    );
  }
}
