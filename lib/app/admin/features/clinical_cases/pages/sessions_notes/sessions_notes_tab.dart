import 'dart:convert';

import 'package:clinical_cases/clinical_cases.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:service_sessions/service_sessions.dart';

import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/workspace/workspace_widgets.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/sessions_notes/sessions_notes_dialogs.dart';
import 'package:smart_admin_app/app/admin/features/clinical_cases/pages/sessions_notes/sessions_notes_providers.dart';

class SessionsNotesTab extends ConsumerWidget {
  const SessionsNotesTab({
    super.key,
    required this.caseId,
    required this.clientId,
  });

  final int caseId;
  final int clientId;

  Future<void> _refreshIf(
    BuildContext context,
    WidgetRef ref,
    bool? ok,
    String message,
  ) async {
    if (ok != true || !context.mounted) return;
    ToastService().showSuccess(context, message);
    ref.invalidate(sessionsNotesProvider);
  }

  Future<void> _book(BuildContext context, WidgetRef ref) async {
    final ok = await showBookSessionDialog(
      context,
      caseId: caseId,
      clientId: clientId,
    );
    if (!context.mounted) return;
    await _refreshIf(context, ref, ok, 'جلسه رزرو شد');
  }

  Future<void> _reschedule(
    BuildContext context,
    WidgetRef ref,
    ServiceSessionData session,
  ) async {
    final ok = await showRescheduleSessionDialog(
      context,
      caseId: caseId,
      session: session,
    );
    if (!context.mounted) return;
    await _refreshIf(context, ref, ok, 'جلسه جابه‌جا شد');
  }

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    ServiceSessionData session,
  ) async {
    final message = await showCancelSessionDialog(context, session: session);
    if (!context.mounted || message == null || message.trim().isEmpty) return;
    ToastService().showSuccess(context, message);
    ref.invalidate(sessionsNotesProvider);
  }

  Future<void> _attendance(
    BuildContext context,
    WidgetRef ref,
    ServiceSessionData session,
  ) async {
    final ok = await showAttendanceDialog(context, session: session);
    if (!context.mounted) return;
    await _refreshIf(context, ref, ok, ServiceSessionsStrings.attendanceSaved);
  }

  Future<void> _note(
    BuildContext context,
    WidgetRef ref, {
    required List<ServiceSessionData> sessions,
    ClinicalNoteData? draft,
  }) async {
    final result = await showClinicalNoteDialog(
      context,
      caseId: caseId,
      sessions: sessions,
      draft: draft,
    );
    if (!context.mounted || result == null) return;
    await _refreshIf(
      context,
      ref,
      true,
      result == 'draft'
          ? ClinicalCasesStrings.noteDraftSaved
          : ClinicalCasesStrings.noteFinalized,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canViewSessions = ref.watch(canViewServiceSessionsProvider);
    final canViewNotes = ref.watch(canViewClinicalNotesProvider);
    if (!canViewSessions && !canViewNotes) {
      return tabEmpty(
        icon: Icons.lock_outline_rounded,
        title: 'دسترسی ندارید',
        subtitle: 'مجوز مشاهده جلسات یا یادداشت‌ها برای شما فعال نیست.',
      );
    }

    final canManage = ref.watch(canManageServiceSessionsProvider);
    final canDocument = ref.watch(canDocumentServiceSessionsProvider);
    final canWrite = ref.watch(canWriteClinicalNotesProvider);
    final key = caseWorkspaceKey(context, caseId: caseId);
    final async = ref.watch(sessionsNotesProvider(key));

    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => tabEmpty(
        icon: Icons.event_busy_outlined,
        title: 'بارگذاری ناموفق بود',
        subtitle: 'دوباره این زبانه را باز کنید.',
      ),
      data: (snap) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (canViewSessions) ...[
            sectionShell(
              context,
              title: 'جلسه‌های پیش‌رو',
              subtitle: 'نوبت‌های آیندهٔ این پرونده',
              trailing: gatedActionButton(
                allowed: canManage,
                label: 'رزرو جلسه',
                icon: Icons.event_available_outlined,
                kind: AdminButtonKind.primary,
                onPressed: () => _book(context, ref),
              ),
              child: _sessionList(
                context,
                ref,
                rows: snap.upcoming,
                failed: snap.sessionsFailed,
                emptyTitle: 'جلسهٔ آینده‌ای نیست',
                emptySubtitle: 'با رزرو جلسه، نوبت بعدی این پرونده را ثبت کنید.',
                canManage: canManage,
                canDocument: canDocument,
              ),
            ),
            const SizedBox(height: 14),
            sectionShell(
              context,
              title: 'جلسه‌های گذشته',
              subtitle: 'نوبت‌های برگزارشده یا لغوشده',
              child: _sessionList(
                context,
                ref,
                rows: snap.past,
                failed: snap.sessionsFailed,
                emptyTitle: 'سابقهٔ جلسه‌ای نیست',
                emptySubtitle: 'جلسه‌های برگزارشده اینجا دیده می‌شوند.',
                canManage: canManage,
                canDocument: canDocument,
              ),
            ),
          ],
          if (canViewNotes) ...[
            if (canViewSessions) const SizedBox(height: 14),
            sectionShell(
              context,
              title: 'یادداشت‌ها',
              subtitle: 'یادداشت جلسه، پیشرفت، ارزیابی و نظارت',
              trailing: gatedActionButton(
                allowed: canWrite,
                label: 'افزودن یادداشت',
                icon: Icons.note_add_outlined,
                kind: AdminButtonKind.primary,
                onPressed: () => _note(
                  context,
                  ref,
                  sessions: snap.sessions,
                ),
              ),
              child: _notesList(
                context,
                ref,
                notes: snap.notes,
                sessions: snap.sessions,
                failed: snap.notesFailed,
                canWrite: canWrite,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sessionList(
    BuildContext context,
    WidgetRef ref, {
    required List<ServiceSessionData> rows,
    required bool failed,
    required String emptyTitle,
    required String emptySubtitle,
    required bool canManage,
    required bool canDocument,
  }) {
    if (failed && rows.isEmpty) {
      return tabEmpty(
        icon: Icons.cloud_off_outlined,
        title: 'بارگذاری جلسات ناموفق بود',
        subtitle: 'اتصال را بررسی کنید و زبانه را دوباره باز کنید.',
      );
    }
    if (rows.isEmpty) {
      return tabEmpty(
        icon: Icons.event_outlined,
        title: emptyTitle,
        subtitle: emptySubtitle,
      );
    }
    return Column(
      children: [
        for (final session in rows)
          _sessionCard(
            context,
            ref,
            session,
            canManage: canManage,
            canDocument: canDocument,
          ),
      ],
    );
  }

  Widget _sessionCard(
    BuildContext context,
    WidgetRef ref,
    ServiceSessionData session, {
    required bool canManage,
    required bool canDocument,
  }) {
    final counselor = session.providerName.trim().isEmpty
        ? 'مشاور'
        : session.providerName.trim();
    final room = session.resourceName.trim().isEmpty
        ? '—'
        : session.resourceName.trim();
    final coverage = session.coverageLabel.trim().isNotEmpty
        ? session.coverageLabel.trim()
        : session.packageLabel.trim();
    final canMove = canManage && !session.isLocked && !session.isCancelled;
    final canCancel =
        canManage && (session.isScheduled || session.isInProgress);
    final canAttend =
        (canManage || canDocument) && !session.isLocked && !session.isCancelled;
    final (badgeBg, badgeFg) = _statusColors(session.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminTokens.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _sessionWhen(session),
                  style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
                ),
              ),
              _badge(
                ServiceSessionsStrings.statusLabel(session.status),
                badgeBg,
                badgeFg,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$counselor · ${ServiceSessionsStrings.modeLabel(session.mode)} · اتاق: $room',
            style: AdminText.ts(12.5, FontWeight.w600, AdminTokens.ink),
          ),
          if (coverage.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              coverage,
              style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
            ),
          ],
          if (session.attendance != 'unknown' && session.attendance.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'حضور: ${ServiceSessionsStrings.attendanceLabel(session.attendance)}',
                style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
              ),
            ),
          if (canMove || canCancel || canAttend) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                if (canMove)
                  _action(
                    'جابجایی',
                    () => _reschedule(context, ref, session),
                  ),
                if (canCancel)
                  _action(
                    'لغو',
                    () => _cancel(context, ref, session),
                    color: AdminTokens.red,
                  ),
                if (canAttend)
                  _action(
                    'ثبت حضور/غیبت',
                    () => _attendance(context, ref, session),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _notesList(
    BuildContext context,
    WidgetRef ref, {
    required List<ClinicalNoteData> notes,
    required List<ServiceSessionData> sessions,
    required bool failed,
    required bool canWrite,
  }) {
    if (failed && notes.isEmpty) {
      return tabEmpty(
        icon: Icons.cloud_off_outlined,
        title: 'بارگذاری یادداشت‌ها ناموفق بود',
        subtitle: 'اتصال را بررسی کنید و زبانه را دوباره باز کنید.',
      );
    }
    if (notes.isEmpty) {
      return tabEmpty(
        icon: Icons.edit_note_outlined,
        title: 'یادداشتی ثبت نشده',
        subtitle: 'یادداشت جلسه، پیشرفت یا ارزیابی را اضافه کنید.',
      );
    }
    return Column(
      children: [
        for (final note in notes)
          _noteCard(
            context,
            ref,
            note,
            sessions: sessions,
            canWrite: canWrite,
          ),
      ],
    );
  }

  Widget _noteCard(
    BuildContext context,
    WidgetRef ref,
    ClinicalNoteData note, {
    required List<ServiceSessionData> sessions,
    required bool canWrite,
  }) {
    final title = note.title.trim().isEmpty ? _noteTypeFa(note) : note.title.trim();
    final author = note.authorName.trim().isEmpty ? 'نویسنده' : note.authorName.trim();
    final linked = _linkedSession(note, sessions);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBFA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminTokens.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AdminText.ts(13.5, FontWeight.w800, AdminTokens.ink),
                ),
              ),
              if (note.confidential)
                _badge('محرمانه', AdminTokens.purplePale, AdminTokens.purple),
              if (note.isDraft) ...[
                const SizedBox(width: 6),
                _badge('پیش‌نویس', AdminTokens.orangePale, AdminTokens.orange),
              ] else if (note.isFinalized) ...[
                const SizedBox(width: 6),
                _badge('نهایی', AdminTokens.greenPale, AdminTokens.green),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$author · ${formBuilderJalaliDate(note.createdAt)} · ${_noteTypeFa(note)}',
            style: AdminText.ts(11.5, FontWeight.w600, AdminTokens.muted),
          ),
          if (linked != null) ...[
            const SizedBox(height: 4),
            Text(
              'پیوند جلسه: ${formBuilderJalaliDate(linked.startAt)}',
              style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            _noteBody(note.body),
            style: AdminText.ts(13, FontWeight.w500, AdminTokens.ink),
          ),
          if (canWrite && note.isDraft)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _action(
                'ویرایش پیش‌نویس',
                () => _note(
                  context,
                  ref,
                  sessions: sessions,
                  draft: note,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _sessionWhen(ServiceSessionData session) {
  final start = formBuilderJalaliDate(session.startAt);
  final end = DateTime.tryParse(session.endAt)?.toLocal();
  if (end == null) return start;
  final hh = end.hour.toString().padLeft(2, '0');
  final mm = end.minute.toString().padLeft(2, '0');
  return '$start تا $hh:$mm';
}

(Color, Color) _statusColors(String status) {
  switch (status) {
    case 'cancelled':
    case 'no_show':
      return (AdminTokens.redPale, AdminTokens.red);
    case 'in_progress':
      return (AdminTokens.orangePale, AdminTokens.orange);
    case 'documented':
    case 'locked':
    case 'completed':
      return (AdminTokens.greenPale, AdminTokens.green);
    default:
      return (AdminTokens.skyPale, AdminTokens.sky);
  }
}

Widget _badge(String label, Color background, Color foreground) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: AdminText.ts(10.5, FontWeight.w800, foreground),
    ),
  );
}

Widget _action(String label, VoidCallback onTap, {Color? color}) {
  return TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 8),
    ),
    child: Text(
      label,
      style: AdminText.ts(12, FontWeight.w800, color ?? AdminTokens.green),
    ),
  );
}

String _noteTypeFa(ClinicalNoteData note) {
  if (note.noteTypeLabel.trim().isNotEmpty) return note.noteTypeLabel.trim();
  switch (note.noteType) {
    case 'session':
      return 'جلسه';
    case 'progress':
      return 'پیشرفت';
    case 'assessment':
      return 'ارزیابی';
    case 'supervision':
      return 'نظارت';
    default:
      return 'عمومی';
  }
}

ServiceSessionData? _linkedSession(
  ClinicalNoteData note,
  List<ServiceSessionData> sessions,
) {
  final id = note.serviceSessionId;
  if (id == null || id <= 0) return null;
  for (final session in sessions) {
    if (session.id == id) return session;
  }
  return null;
}

String _noteBody(String body) {
  final raw = body.trim();
  if (raw.isEmpty) return '—';
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map && decoded['soap'] is Map) {
      final soap = Map<String, dynamic>.from(decoded['soap'] as Map);
      final parts = <String>[];
      void add(String key, String label) {
        final text = '${soap[key] ?? ''}'.trim();
        if (text.isNotEmpty) parts.add('$label: $text');
      }

      add('s', 'گفته‌های مراجع');
      add('o', 'مشاهدات جلسه');
      add('a', 'ارزیابی بالینی');
      add('p', 'برنامه مداخله');
      if (parts.isNotEmpty) return parts.join('\n');
    }
  } catch (_) {}
  return raw;
}
