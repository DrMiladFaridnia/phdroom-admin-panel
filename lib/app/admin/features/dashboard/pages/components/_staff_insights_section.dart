// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_staff_insights_section.dart
//
// پایین تصویر ۲: «جمع‌بندی سریع» (کارت‌های هشدار/info).
//
// جمع‌بندی از /dashboard/insights/ میاد (QuickInsightsPayload).
// هر دو با فیلتر سراسری کار می‌کنن (نه per-chart).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/dashboard_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_format.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_widget_states.dart';

class StaffInsightsSection extends StatelessWidget {
  const StaffInsightsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final insightsDef = _findBySource(provider, 'insights');

    if (insightsDef == null) {
      return const SizedBox.shrink();
    }

    return _InsightsCard(def: insightsDef);
  }

  DashboardWidgetDef? _findBySource(DashboardProvider p, String source) {
    for (final w in p.context?.widgets ?? const <DashboardWidgetDef>[]) {
      if (w.source == source) return w;
    }
    return null;
  }
}

// ============================================================
// جمع‌بندی سریع
// ============================================================

class _InsightsCard extends StatelessWidget {
  const _InsightsCard({required this.def});

  final DashboardWidgetDef def;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final slot = provider.slot(def.key);

    return Container(
      padding: const EdgeInsetsDirectional.all(20),
      decoration: BoxDecoration(
        color: AdminTokens.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AdminTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AdminTokens.purplePale,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 18,
                  color: AdminTokens.purple,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  def.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(15, FontWeight.w800, AdminTokens.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildBody(provider, slot),
        ],
      ),
    );
  }

  Widget _buildBody(DashboardProvider provider, WidgetSlot slot) {
    if (slot.isLoading) return const WidgetLoadingState();
    if (slot.hasError) {
      return WidgetErrorState(
        message: slot.error,
        onRetry: () => provider.retry(def.key),
      );
    }
    final payload = slot.as<QuickInsightsPayload>();
    if (payload == null || payload.items.isEmpty) {
      return WidgetEmptyState(
        title: def.title);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < payload.items.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _InsightTile(item: payload.items[i]),
        ],
      ],
    );
  }
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({required this.item});

  final QuickInsightItem item;

  @override
  Widget build(BuildContext context) {
    final isWarning = item.tone == 'warning';
    final bg = isWarning ? const Color(0xFFFFF3E0) : const Color(0xFFE8F4FD);
    final accent = isWarning
        ? const Color(0xFFF97316)
        : const Color(0xFF1976D2);
    final icon = isWarning
        ? Icons.warning_amber_rounded
        : Icons.info_outline_rounded;

    return Container(
      padding: const EdgeInsetsDirectional.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.periodLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminText.ts(11.5, FontWeight.w700, accent),
                ),
              ),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.15),
                ),
                child: Icon(icon, size: 15, color: accent),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            faNumber(item.value),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AdminText.ts(
              24,
              FontWeight.w800,
              isWarning ? const Color(0xFFCC4A00) : const Color(0xFF1565C0),
            ),
          ),
          if (item.detail.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              item.detail,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AdminText.ts(11.5, FontWeight.w500, AdminTokens.ink),
            ),
          ],
        ],
      ),
    );
  }
}
