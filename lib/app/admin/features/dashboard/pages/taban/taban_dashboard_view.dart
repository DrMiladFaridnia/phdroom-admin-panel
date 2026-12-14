import 'package:access_actions/access_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_dashboard_api.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_providers.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/section_clinical.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/section_finance.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/section_ops.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/taban_theme.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/dash_card.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/empty_hint.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/taban/section_header.dart';

class TabanDashboardView extends ConsumerWidget {
  const TabanDashboardView({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final center = p.Provider.of<CenterProvider>(context);
    final canOps = ref.canAction(TabanActions.operations);
    final canClinical = ref.canAction(TabanActions.clinical);
    final canFinance = ref.canAction(TabanActions.finance);
    final canTarget = ref.canAction(TabanActions.targetEdit);
    final canBook = ref.canAction(TabanActions.booking);
    final now = DateTime.now();
    final opsScope = TabanScope(
      centerId: center.centerId,
      regionId: center.regionId,
      period: tabanIsoDate(now),
    );
    final monthScope = TabanScope(
      centerId: center.centerId,
      regionId: center.regionId,
      period: tabanIsoMonth(now),
    );

    final body = ListView(
      padding: const EdgeInsets.all(TabanTheme.pagePad),
      clipBehavior: Clip.none,
      children: [
        if (center.centerId <= 0)
          const DashCard(child: EmptyHint(text: 'مرکز جاری را انتخاب کنید'))
        else ...[
          if (canOps)
            SectionOps(scope: opsScope, canBook: canBook)
          else
            const _LockedOps(),
          if (canClinical) ...[
            const SizedBox(height: TabanTheme.sectionGap),
            SectionClinical(scope: monthScope),
          ],
          if (canFinance) ...[
            const SizedBox(height: TabanTheme.sectionGap),
            SectionFinance(scope: monthScope, canEditTarget: canTarget),
          ],
        ],
      ],
    );

    final page = TabanBackdrop(child: body);
    if (embedded) return page;
    return SafeArea(child: page);
  }
}

class _LockedOps extends StatelessWidget {
  const _LockedOps();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          index: '01',
          title: 'عملیات امروز',
          subtitle: 'نبض مرکز، اتاق‌ها و جریان نوبت‌ها',
          tone: TabanSectionTone.live,
        ),
        SizedBox(height: 16),
        Tooltip(
          message: 'مجوز مشاهده عملیات امروز را ندارید',
          child: DashCard(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    color: TabanTheme.deep,
                    size: 28,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'عملیات امروز برای شما بسته است',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: TabanTheme.font,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: TabanTheme.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
