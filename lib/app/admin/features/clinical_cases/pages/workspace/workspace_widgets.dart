// Shared visual pieces for the clinical-case workspace.
// Style matches the previous detail view: green gradients, pills, section shells.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

const clinicalCaseFixedReason = 'treatment';

const actionDeniedTooltip = 'مجوز این عملیات برای نقش شما فعال نیست';

/// Family key for tab providers. Center and region come from [CenterProvider].
class CaseWorkspaceKey {
  const CaseWorkspaceKey({
    required this.caseId,
    required this.centerId,
    required this.regionId,
    this.customerId,
  });

  final int caseId;
  final int centerId;
  final int regionId;
  final int? customerId;

  @override
  bool operator ==(Object other) =>
      other is CaseWorkspaceKey &&
      other.caseId == caseId &&
      other.centerId == centerId &&
      other.regionId == regionId &&
      other.customerId == customerId;

  @override
  int get hashCode => Object.hash(caseId, centerId, regionId, customerId);
}

CaseWorkspaceKey caseWorkspaceKey(
  BuildContext context, {
  required int caseId,
  int? customerId,
}) {
  final center = p.Provider.of<CenterProvider>(context, listen: false);
  return CaseWorkspaceKey(
    caseId: caseId,
    centerId: center.centerId,
    regionId: center.regionId,
    customerId: customerId,
  );
}

(int, int) caseWorkspaceScope(BuildContext context) {
  final center = p.Provider.of<CenterProvider>(context, listen: false);
  return (center.centerId, center.regionId);
}

const allowedCaseTransitions = <String, List<String>>{
  'open': ['on_hold', 'closed', 'transferred'],
  'on_hold': ['open', 'closed', 'transferred'],
  'transferred': ['open', 'closed'],
  'closed': <String>[],
};

List<String> transitionsForStatus(String status) {
  return allowedCaseTransitions[status] ?? const <String>[];
}

String clinicalCaseStatusFa(String status) {
  switch (status) {
    case 'open':
      return 'باز';
    case 'closed':
      return 'بسته';
    case 'on_hold':
      return 'معلق';
    case 'transferred':
      return 'منتقل‌شده';
    default:
      return status;
  }
}

String clinicalCaseRiskFa(String raw) {
  switch (raw) {
    case 'low':
      return 'خطر کم';
    case 'high':
      return 'خطر بالا';
    case 'crisis':
      return 'بحرانی';
    case 'medium':
    default:
      return 'خطر متوسط';
  }
}

String clinicalCasePriorityFa(String raw) {
  switch (raw) {
    case 'low':
      return 'اولویت کم';
    case 'high':
      return 'اولویت بالا';
    case 'urgent':
      return 'فوری';
    case 'normal':
    default:
      return 'اولویت عادی';
  }
}

Color clinicalCaseRiskColor(String raw) {
  switch (raw) {
    case 'low':
      return const Color(0xFF1B7A4E);
    case 'high':
      return const Color(0xFFB45309);
    case 'crisis':
      return const Color(0xFFB91C1C);
    default:
      return const Color(0xFF2563EB);
  }
}

IconData clinicalTimelineIcon(String eventType) {
  switch (eventType) {
    case 'opened':
    case 'case_opened':
    case 'intake':
    case 'form_linked':
      return Icons.folder_open_outlined;
    case 'status_change':
    case 'status_transition':
    case 'transition':
    case 'case_transition':
      return Icons.swap_horiz_rounded;
    case 'counselor_change':
    case 'counselor_assigned':
      return Icons.psychology_alt_outlined;
    case 'note':
    case 'note_added':
    case 'note_created':
    case 'note_finalized':
    case 'note_addendum':
      return Icons.notes_outlined;
    case 'document':
    case 'document_attached':
    case 'document_uploaded':
      return Icons.attach_file_outlined;
    case 'consent':
      return Icons.verified_user_outlined;
    case 'assessment':
    case 'assessment_taken':
    case 'assessment_completed':
      return Icons.assessment_outlined;
    case 'assessment_assigned':
      return Icons.assignment_outlined;
    case 'care_plan':
    case 'care_plan_change':
      return Icons.medical_services_outlined;
    case 'session':
    case 'session_booked':
      return Icons.event_available_outlined;
    case 'session_held':
      return Icons.event_rounded;
    case 'session_canceled':
      return Icons.event_busy_outlined;
    case 'session_no_show':
      return Icons.person_off_outlined;
    case 'referral':
      return Icons.send_outlined;
    case 'invoice':
      return Icons.receipt_long_outlined;
    case 'payment':
      return Icons.payments_outlined;
    case 'subscription':
      return Icons.card_membership_outlined;
    case 'party':
    case 'member':
    case 'member_added':
    case 'member_revoked':
    case 'party_added':
    case 'party_updated':
    case 'party_removed':
      return Icons.people_outline;
    case 'supervision':
      return Icons.supervisor_account_outlined;
    default:
      return Icons.timeline_outlined;
  }
}

Widget workspacePill(String label, Color color, {VoidCallback? onTap}) {
  final child = Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Text(
      label,
      style: AdminText.ts(12, FontWeight.w600, color),
    ),
  );
  if (onTap == null) return child;
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
    child: child,
  );
}

Widget workspaceMetaChip(IconData icon, String label, {VoidCallback? onTap}) {
  final row = Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: AdminTokens.muted),
      const SizedBox(width: 4),
      Text(
        label,
        style: AdminText.ts(
          12,
          FontWeight.w600,
          onTap == null ? AdminTokens.muted : AdminTokens.green,
        ),
      ),
    ],
  );
  if (onTap == null) return row;
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: row,
    ),
  );
}

Widget tabEmpty({
  required IconData icon,
  required String title,
  required String subtitle,
}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
    decoration: BoxDecoration(
      color: const Color(0xFFF7FBFA),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AdminTokens.border.withValues(alpha: 0.8)),
    ),
    child: Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: AdminTokens.greenPale,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AdminTokens.green, size: 30),
        ),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AdminText.ts(15, FontWeight.w800, AdminTokens.ink),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: AdminText.ts(12.5, FontWeight.w500, AdminTokens.muted),
        ),
      ],
    ),
  );
}

Widget sectionShell(
  BuildContext context, {
  required String title,
  String? subtitle,
  Widget? trailing,
  required Widget child,
}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: AdminTokens.surface(context, radius: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AdminText.ts(14.5, FontWeight.w800, AdminTokens.ink),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: AdminText.ts(12, FontWeight.w500, AdminTokens.muted),
                    ),
                  ],
                ],
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}

/// Hides or disables an admin action. Never navigates away when permission is missing.
Widget gatedActionButton({
  required bool allowed,
  required String label,
  required VoidCallback onPressed,
  IconData icon = Icons.open_in_new,
  AdminButtonKind kind = AdminButtonKind.ghost,
  bool hideWhenDenied = false,
}) {
  if (!allowed && hideWhenDenied) return const SizedBox.shrink();
  final button = AdminButton(
    label: label,
    kind: kind,
    icon: icon,
    onPressed: allowed ? onPressed : () {},
  );
  if (allowed) return button;
  return Tooltip(
    message: actionDeniedTooltip,
    child: Opacity(
      opacity: 0.45,
      child: AbsorbPointer(child: button),
    ),
  );
}

class WorkspaceTab extends StatelessWidget {
  const WorkspaceTab({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AdminTokens.green : Colors.white,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: AdminTokens.animFast,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AdminTokens.green : AdminTokens.border,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AdminTokens.green.withValues(alpha: 0.22),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : AdminTokens.muted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: AdminText.ts(
                  12.5,
                  FontWeight.w800,
                  selected ? Colors.white : AdminTokens.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
