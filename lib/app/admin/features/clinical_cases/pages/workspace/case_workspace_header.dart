import 'package:clinical_cases/clinical_cases.dart';
import 'package:consent/consent.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/case_workspace_actions.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/documents_consent/documents_consent_tab.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';

class CaseWorkspaceHeader extends ConsumerWidget {
  const CaseWorkspaceHeader({
    super.key,
    required this.row,
    required this.clientName,
    required this.parties,
    required this.selectedPartyId,
    required this.embedded,
    required this.partiesKey,
    required this.onSelectParty,
    required this.onUpdated,
    required this.onReload,
    required this.partyName,
  });

  final ClinicalCaseData row;
  final String clientName;
  final List<CasePartyData> parties;
  final int? selectedPartyId;
  final bool embedded;
  final GlobalKey partiesKey;
  final ValueChanged<CasePartyData> onSelectParty;
  final ValueChanged<ClinicalCaseData> onUpdated;
  final Future<void> Function() onReload;
  final String Function(CasePartyData party) partyName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canManage = ref.watch(canManageClinicalCasesProvider);
    final canAssign = ref.watch(canAssignCounselorProvider);
    final canConsent = ref.watch(canManageConsentProvider);
    final phone = row.clientPhone.trim().isEmpty ? '—' : row.clientPhone.trim();
    final counselor = row.counselorName.trim();
    final ageLabel = row.clientAge == null ? 'سن: —' : 'سن: ${row.clientAge}';
    final riskLabel = row.riskLabel.trim().isEmpty
        ? clinicalCaseRiskFa(row.riskLevel)
        : row.riskLabel.trim();
    final priorityLabel = row.priorityLabel.trim().isEmpty
        ? clinicalCasePriorityFa(row.priority)
        : row.priorityLabel.trim();
    final trimmedName = clientName.trim().isEmpty ? 'مراجع' : clientName.trim();
    final initial = String.fromCharCode(trimmedName.runes.first);

    return Container(
      key: partiesKey,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AdminTokens.radiusXl),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color.alphaBlend(
              AdminTokens.green.withValues(alpha: 0.08),
              Colors.white,
            ),
            Colors.white,
          ],
        ),
        border: Border.all(
          color: Color.alphaBlend(
            AdminTokens.green.withValues(alpha: 0.14),
            AdminTokens.border,
          ),
        ),
        boxShadow: AdminTokens.softShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [Color(0xFF18A879), Color(0xFF0E7A5C)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AdminTokens.green.withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Text(
                  initial,
                  style: AdminText.ts(22, FontWeight.w900, Colors.white),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trimmedName,
                      style: AdminText.ts(18, FontWeight.w900, AdminTokens.ink),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        workspaceMetaChip(Icons.cake_outlined, ageLabel),
                        workspaceMetaChip(Icons.phone_outlined, phone),
                        if (counselor.isEmpty)
                          canAssign
                              ? workspaceMetaChip(
                                  Icons.psychology_outlined,
                                  'تعیین مشاور',
                                  onTap: () => showAssignCounselorDialog(
                                    context,
                                    ref,
                                    row: row,
                                    onUpdated: onUpdated,
                                  ),
                                )
                              : Tooltip(
                                  message: actionDeniedTooltip,
                                  child: workspaceMetaChip(
                                    Icons.psychology_outlined,
                                    'مشاور: —',
                                  ),
                                )
                        else
                          workspaceMetaChip(
                            Icons.psychology_outlined,
                            'مشاور: $counselor',
                            onTap: canAssign
                                ? () => showAssignCounselorDialog(
                                      context,
                                      ref,
                                      row: row,
                                      onUpdated: onUpdated,
                                    )
                                : null,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        workspacePill(
                          'وضعیت: ${clinicalCaseStatusFa(row.status)}',
                          AdminTokens.green,
                        ),
                        workspacePill(
                          '$riskLabel · $priorityLabel',
                          clinicalCaseRiskColor(row.riskLevel),
                          onTap: canManage
                              ? () => showEditRiskDialog(
                                    context,
                                    ref,
                                    row: row,
                                    onUpdated: onUpdated,
                                  )
                              : null,
                        ),
                        if (!row.consentOk)
                          _consentChip(
                            context,
                            ref,
                            allowed: canConsent,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              CaseWorkspaceMenuButton(
                row: row,
                clientName: clientName,
                embedded: embedded,
                onUpdated: onUpdated,
                onReload: onReload,
              ),
            ],
          ),
          if (parties.length > 1) ...[
            const SizedBox(height: 14),
            Text(
              'اعضای خانواده / زوج',
              style: AdminText.ts(13, FontWeight.w800, AdminTokens.ink),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final party in parties)
                  FilterChip(
                    selected: selectedPartyId == party.id,
                    label: Text(
                      '${partyName(party)}'
                      '${party.roleLabel.isNotEmpty ? ' · ${party.roleLabel}' : ''}',
                    ),
                    onSelected: (_) => onSelectParty(party),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _consentChip(
    BuildContext context,
    WidgetRef ref, {
    required bool allowed,
  }) {
    const color = Color(0xFFB45309);
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'نیاز به امضا',
            style: AdminText.ts(12, FontWeight.w600, color),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.edit_outlined, size: 13, color: color),
        ],
      ),
    );
    if (!allowed) {
      return Tooltip(message: actionDeniedTooltip, child: Opacity(opacity: 0.55, child: chip));
    }
    return InkWell(
      onTap: () async {
        final signed = await showClinicalConsentSignDialog(
          context,
          ref,
          customerId: row.customerId,
          caseId: row.id,
        );
        if (signed) await onReload();
      },
      borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
      child: chip,
    );
  }
}
