import 'package:client_subscriptions/client_subscriptions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/client_plan_card.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/client_subscriptions_ui.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/plan_wizard_dialog.dart';
import 'package:smart_admin_app/app/admin/features/client_subscriptions/pages/subscriber_dialogs.dart';

class ClientPlansListView extends ConsumerStatefulWidget {
  const ClientPlansListView({super.key});

  @override
  ConsumerState<ClientPlansListView> createState() =>
      _ClientPlansListViewState();
}

class _ClientPlansListViewState extends ConsumerState<ClientPlansListView> {
  static const _all = '';

  bool _loading = true;
  bool _refreshing = false;
  String _error = '';
  List<ClientPlanData> _rows = const [];
  Map<int, String> _serviceNames = const {};
  final _searchCtrl = TextEditingController();
  String _type = _all;
  String _status = _all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool soft = false}) async {
    if (!ref.read(canViewClientPlansProvider)) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = '';
        _rows = const [];
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      if (!soft || _rows.isEmpty) {
        _loading = true;
      } else {
        _refreshing = true;
      }
      _error = '';
    });
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      final repo = ref.read(clientSubscriptionsRepositoryProvider);
      final rows = await repo.listPlans(
        centerId: scope.$1,
        regionId: scope.$2,
      );
      var names = _serviceNames;
      try {
        final services = await ref.read(serviceCatalogRepositoryProvider).listServices(
              centerId: scope.$1,
              regionId: scope.$2,
            );
        names = {for (final service in services) service.id: service.name};
      } catch (_) {
        names = _serviceNames;
      }
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _serviceNames = names;
        _loading = false;
        _refreshing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        _error = describeClientSubError(e);
      });
    }
  }

  List<ClientPlanData> get _filtered {
    final q = _searchCtrl.text.trim();
    return _rows.where((row) {
      if (_type.isNotEmpty && row.planType != _type) return false;
      if (_status.isNotEmpty && row.status != _status) return false;
      if (q.isEmpty) return true;
      final services = clientPlanServicesSummary(row, _serviceNames);
      return row.title.contains(q) ||
          row.code.contains(q) ||
          services.contains(q);
    }).toList();
  }

  Future<void> _openWizard({ClientPlanData? plan, bool duplicate = false}) async {
    if (!ref.read(canManageClientPlansProvider)) return;
    final ok = await showClientPlanWizardDialog(
      context,
      initial: plan,
      duplicate: duplicate,
    );
    if (ok == true) await _load(soft: true);
  }

  Future<void> _toggleStatus(ClientPlanData plan, bool active) async {
    if (!ref.read(canManageClientPlansProvider)) return;
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      await ref.read(clientSubscriptionsRepositoryProvider).updatePlan(
            plan.id,
            centerId: scope.$1,
            regionId: scope.$2,
            body: {'status': active ? 'active' : 'draft'},
          );
      if (!mounted) return;
      ToastService().showSuccess(context, active ? 'پلن فعال شد' : 'پلن پیش‌نویس شد');
      await _load(soft: true);
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(context, describeClientSubError(e));
    }
  }

  Future<void> _archive(ClientPlanData plan) async {
    final ok = await showAdminConfirm(
      context,
      title: 'بایگانی پلن',
      message: 'پلن «${plan.title}» از فروش خارج می‌شود و اشتراک‌های جاری حفظ می‌مانند.',
      confirmLabel: 'بایگانی',
      danger: true,
      icon: Icons.archive_outlined,
    );
    if (!ok.confirmed || !mounted) return;
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      await ref.read(clientSubscriptionsRepositoryProvider).updatePlan(
            plan.id,
            centerId: scope.$1,
            regionId: scope.$2,
            body: {'status': 'archived'},
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'پلن بایگانی شد');
      await _load(soft: true);
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(context, describeClientSubError(e));
    }
  }

  Future<void> _delete(ClientPlanData plan) async {
    final ok = await showAdminConfirm(
      context,
      title: 'حذف پلن',
      message: 'پلن «${plan.title}» از فهرست برداشته می‌شود. پلن فعال را ابتدا بایگانی کنید.',
      confirmLabel: 'حذف',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok.confirmed || !mounted) return;
    try {
      final scope = readClientSubScope(context);
      if (scope == null) return;
      await ref.read(clientSubscriptionsRepositoryProvider).deletePlan(
            plan.id,
            centerId: scope.$1,
            regionId: scope.$2,
          );
      if (!mounted) return;
      ToastService().showSuccess(context, 'پلن حذف شد');
      await _load(soft: true);
    } catch (e) {
      if (!mounted) return;
      ToastService().showError(context, describeClientSubError(e));
    }
  }

  Future<void> _subscribers(ClientPlanData plan) async {
    final changed = await showPlanSubscribersDialog(context, plan: plan);
    if (changed == true) await _load(soft: true);
  }

  Future<void> _organizations(ClientPlanData plan) async {
    await showPlanContractsDialog(context, plan: plan);
  }

  @override
  Widget build(BuildContext context) {
    final canView = ref.watch(canViewClientPlansProvider);
    if (!canView) {
      return const Scaffold(
        body: Center(child: Text(ClientSubscriptionsStrings.noViewSubtitle)),
      );
    }
    final canManage = ref.watch(canManageClientPlansProvider);
    final active = _rows.where((row) => row.isActive).length;
    final subscribers = _rows.fold<int>(
      0,
      (sum, row) => sum + row.subscriberCount,
    );

    return AdminPage(
      loading: _loading,
      error: _error,
      onRetry: _load,
      empty: false,
      kpis: [
        AdminKpiData(
          label: 'پلن‌ها',
          value: CommerceFormat.qty(_rows.length),
          icon: Icons.card_membership_outlined,
          tone: KpiTone.blue,
        ),
        AdminKpiData(
          label: 'فعال',
          value: CommerceFormat.qty(active),
          icon: Icons.verified_outlined,
          tone: KpiTone.green,
        ),
        AdminKpiData(
          label: 'مشترک جاری',
          value: CommerceFormat.qty(subscribers),
          icon: Icons.people_outline,
          tone: KpiTone.purple,
        ),
      ],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _type,
              items: const [
                (_all, 'همه نوع‌ها'),
                ('individual', 'عادی'),
                ('family', 'خانواده'),
                ('corporate', 'سازمانی'),
              ],
              onChanged: (v) => setState(() => _type = v ?? _all),
            ),
          ),
          SizedBox(
            width: 150,
            child: AdminDropdown<String>(
              value: _status,
              items: const [
                (_all, 'همه وضعیت‌ها'),
                ('draft', 'پیش‌نویس'),
                ('active', 'فعال'),
                ('archived', 'بایگانی'),
              ],
              onChanged: (v) => setState(() => _status = v ?? _all),
            ),
          ),
          Expanded(
            child: AdminSearchField(
              controller: _searchCtrl,
              hint: 'جستجوی عنوان، کد یا خدمت…',
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (_refreshing)
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 4),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          AdminButton(
            label: 'بازنشانی',
            icon: Icons.refresh_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: () {
              _type = _all;
              _status = _all;
              if (_searchCtrl.text.isNotEmpty) _searchCtrl.clear();
              _load(soft: true);
            },
          ),
          if (canManage)
            AdminButton(
              label: ClientSubscriptionsStrings.newPlan,
              icon: Icons.add_rounded,
              onPressed: () => _openWizard(),
            ),
        ],
      ),
      child: _cards(canManage),
    );
  }

  Widget _cards(bool canManage) {
    final rows = _filtered;
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          _rows.isEmpty
              ? ClientSubscriptionsStrings.emptyPlansSubtitle
              : 'نتیجه‌ای با این فیلتر یافت نشد.',
          style: adminCellStyle(),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 980;
        final mid = constraints.maxWidth >= 640;
        final cross = wide ? 3 : (mid ? 2 : 1);
        return GridView.builder(
          padding: const EdgeInsets.only(bottom: 8),
          itemCount: rows.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cross,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            mainAxisExtent: kClientPlanCardExtent,
          ),
          itemBuilder: (context, i) {
            final plan = rows[i];
            return ClientPlanHoverCard(
              plan: plan,
              serviceNames: _serviceNames,
              onToggleActive: canManage
                  ? (active) => _toggleStatus(plan, active)
                  : null,
              onSubscribers: () => _subscribers(plan),
              onOrganizations: plan.isCorporate ? () => _organizations(plan) : null,
              onEdit: canManage ? () => _openWizard(plan: plan) : null,
              onCopy: canManage
                  ? () => _openWizard(plan: plan, duplicate: true)
                  : null,
              onArchive: canManage ? () => _archive(plan) : null,
              onDelete: canManage ? () => _delete(plan) : null,
            );
          },
        );
      },
    );
  }
}
