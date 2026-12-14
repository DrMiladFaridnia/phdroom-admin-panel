// دیالوگ جزییات کاندیدای سابقهٔ جستجو — فقط از اسنپ‌شات SmartMatch.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

Future<void> showSearchHistoryCandidateDetails(
  BuildContext context,
  SmartMatch match,
) {
  return showAdminDialog<void>(
    context,
    title: match.candidate.fullName.isEmpty
        ? 'جزییات گزینه'
        : match.candidate.fullName,
    icon: Icons.person_search_outlined,
    width: 720,
    height: 640,
    body: _DetailsBody(match: match),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class _DetailsBody extends StatelessWidget {
  const _DetailsBody({required this.match});

  final SmartMatch match;

  bool get _hasBasics =>
      match.candidate.fullName.isNotEmpty ||
      match.candidate.education.label.isNotEmpty ||
      match.profileRows.isNotEmpty;

  bool get _hasScores => match.scores.combined > 0;

  bool get _hasPriorities =>
      match.girlPriorityRows.isNotEmpty || match.boyPriorityRows.isNotEmpty;

  bool get _hasPsych => match.psychSummary.total > 0;

  bool get _hasRedlines => match.redlines.reasons.isNotEmpty;

  bool get _hasReport => match.reportText.trim().isNotEmpty;

  bool get _empty =>
      !_hasBasics &&
      !_hasScores &&
      !_hasPriorities &&
      !_hasPsych &&
      !_hasRedlines &&
      !_hasReport;

  @override
  Widget build(BuildContext context) {
    if (_empty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('جزییات بیشتری برای این گزینه ثبت نشده است.'),
        ),
      );
    }

    final c = match.candidate;
    final isFemale = (c.gender ?? '').toLowerCase().startsWith('f');
    final priorityRows =
        isFemale ? match.girlPriorityRows : match.boyPriorityRows;
    final valueKey = isFemale ? 'girl_value' : 'boy_value';
    final heightValue = () {
      for (final row in match.profileRows) {
        if ((row['label'] ?? '').toString() == 'قد') {
          return isFemale
              ? '${row['woman_value'] ?? ''}'
              : '${row['man_value'] ?? ''}';
        }
      }
      return c.height?.toString() ?? '';
    }();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (c.fullName.isNotEmpty)
          Text(
            c.fullName,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        if (_hasBasics) ...[
          const SizedBox(height: 16),
          const Text('مشخصات', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (c.education.label.isNotEmpty) Text(c.education.label),
          if (heightValue.isNotEmpty) Text(heightValue),
          for (final row in match.profileRows)
            Text(
              '${row['label']}: ${isFemale ? row['woman_value'] : row['man_value']}',
            ),
        ],
        if (_hasPriorities) ...[
          const SizedBox(height: 16),
          const Text(
            'اولویت‌های این فرد',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final row in priorityRows)
            Text('${row['title'] ?? ''} — ${row[valueKey] ?? ''}'),
        ],
        if (_hasScores) ...[
          const SizedBox(height: 16),
          const Text(
            'امتیاز تطابق',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text('${match.scores.combined}'),
        ],
        if (_hasPsych) ...[
          const SizedBox(height: 16),
          const Text(
            'سازگاری روان‌شناختی',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'کل: ${match.psychSummary.total} — بالا: ${match.psychSummary.high}',
          ),
        ],
        if (_hasRedlines) ...[
          const SizedBox(height: 16),
          const Text(
            'خط قرمزها',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final r in match.redlines.reasons) Text('• $r'),
        ],
        if (_hasReport) ...[
          const SizedBox(height: 16),
          const Text(
            'گزارش تطابق',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(match.reportText),
        ],
      ],
    );
  }
}
