// Shared catalog shell: commercial matchmaking plans vs counseling-center SaaS.
// Taban (center_id=46) hides the commerce/center switch and uses one 3-tab workspace.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/core/utils/taban_nav.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_plan_modules_catalog_view.dart';
import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_plans_list_responsive_view.dart';
import 'package:smart_admin_app/app/admin/features/center_plans/pages/center_subscription_responsive_view.dart';

enum SubscriptionCatalogKind {
  commerce,
  centerPlans,
}

/// Which tab is focused inside the Taban subscriptions workspace.
enum CenterPlansWorkspaceTab {
  plans,
  current,
  modules,
}

class SubscriptionCatalogShell extends StatefulWidget {
  const SubscriptionCatalogShell({
    super.key,
    required this.commerce,
    required this.centerPlans,
    this.initial = SubscriptionCatalogKind.commerce,
    this.workspaceTab = CenterPlansWorkspaceTab.plans,
  });

  final Widget commerce;
  final Widget centerPlans;
  final SubscriptionCatalogKind initial;

  /// Used only when the active center is Taban (center_id=46).
  final CenterPlansWorkspaceTab workspaceTab;

  @override
  State<SubscriptionCatalogShell> createState() =>
      _SubscriptionCatalogShellState();
}

class _SubscriptionCatalogShellState extends State<SubscriptionCatalogShell> {
  late SubscriptionCatalogKind _kind = widget.initial;

  @override
  void didUpdateWidget(covariant SubscriptionCatalogShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initial != widget.initial) {
      _kind = widget.initial;
    }
  }

  bool get _isTaban {
    final c = p.Provider.of<CenterProvider>(context, listen: true);
    return isTabanCenter(c.centerId);
  }

  @override
  Widget build(BuildContext context) {
    if (_isTaban) {
      return _TabanSubscriptionsWorkspace(initialTab: widget.workspaceTab);
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: SubscriptionCatalogTypeBar(
              value: _kind,
              onChanged: (v) => setState(() => _kind = v),
            ),
          ),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey(_kind),
              child: _kind == SubscriptionCatalogKind.centerPlans
                  ? widget.centerPlans
                  : widget.commerce,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabanSubscriptionsWorkspace extends StatefulWidget {
  const _TabanSubscriptionsWorkspace({required this.initialTab});

  final CenterPlansWorkspaceTab initialTab;

  @override
  State<_TabanSubscriptionsWorkspace> createState() =>
      _TabanSubscriptionsWorkspaceState();
}

class _TabanSubscriptionsWorkspaceState
    extends State<_TabanSubscriptionsWorkspace> {
  late CenterPlansWorkspaceTab _tab = widget.initialTab;

  @override
  void didUpdateWidget(covariant _TabanSubscriptionsWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tab = widget.initialTab;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: _WorkspaceTabBar(
              value: _tab,
              onChanged: (v) => setState(() => _tab = v),
            ),
          ),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey(_tab),
              child: switch (_tab) {
                CenterPlansWorkspaceTab.plans =>
                  const CenterPlansListResponsiveView(),
                CenterPlansWorkspaceTab.current =>
                  const CenterSubscriptionResponsiveView(),
                CenterPlansWorkspaceTab.modules =>
                  const CenterPlanModulesCatalogView(),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceTabBar extends StatelessWidget {
  const _WorkspaceTabBar({
    required this.value,
    required this.onChanged,
  });

  final CenterPlansWorkspaceTab value;
  final ValueChanged<CenterPlansWorkspaceTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AdminTokens.headerBg,
          borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
          border: Border.all(color: AdminTokens.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ShellTab(
              label: 'پلن‌ها',
              selected: value == CenterPlansWorkspaceTab.plans,
              onTap: () => onChanged(CenterPlansWorkspaceTab.plans),
            ),
            _ShellTab(
              label: 'اشتراک فعلی مرکز',
              selected: value == CenterPlansWorkspaceTab.current,
              onTap: () => onChanged(CenterPlansWorkspaceTab.current),
            ),
            _ShellTab(
              label: 'ماژول‌ها',
              selected: value == CenterPlansWorkspaceTab.modules,
              onTap: () => onChanged(CenterPlansWorkspaceTab.modules),
            ),
          ],
        ),
      ),
    );
  }
}

class SubscriptionCatalogTypeBar extends StatelessWidget {
  const SubscriptionCatalogTypeBar({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final SubscriptionCatalogKind value;
  final ValueChanged<SubscriptionCatalogKind> onChanged;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AdminTokens.headerBg,
          borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
          border: Border.all(color: AdminTokens.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ShellTab(
              label: 'پلن‌های اشتراک',
              selected: value == SubscriptionCatalogKind.commerce,
              onTap: () => onChanged(SubscriptionCatalogKind.commerce),
            ),
            _ShellTab(
              label: 'پلن مراکز مشاوره',
              selected: value == SubscriptionCatalogKind.centerPlans,
              onTap: () => onChanged(SubscriptionCatalogKind.centerPlans),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShellTab extends StatelessWidget {
  const _ShellTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AdminTokens.bluePale : Colors.transparent,
      borderRadius: BorderRadius.circular(AdminTokens.radiusSm - 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AdminTokens.radiusSm - 2),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            label,
            style: AdminText.ts(
              AdminText.caption,
              FontWeight.w700,
              selected ? AdminTokens.blue : AdminTokens.muted,
            ),
          ),
        ),
      ),
    );
  }
}
