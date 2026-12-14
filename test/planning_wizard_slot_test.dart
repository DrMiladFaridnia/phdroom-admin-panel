// تست انتخاب اسلات شبکه و ردیف‌های تداخل ویزارد «رزرو دستی چند جلسه».

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/planning_models.dart';
import 'package:smart_admin_app/app/admin/features/calendar_scheduling/pages/planning_wizard_dialog.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final weekStart = DateTime(2026, 12, 5); // شنبه

  group('planning slot selection logic', () {
    test('toggle only selects free cells', () {
      final free = PlanningGridCell(
        start: DateTime(2026, 12, 5, 9),
        end: DateTime(2026, 12, 5, 9, 50),
        kind: PlanningCellKind.free,
      );
      final busy = PlanningGridCell(
        start: DateTime(2026, 12, 5, 10),
        end: DateTime(2026, 12, 5, 10, 50),
        kind: PlanningCellKind.busy,
      );

      var selected = <String>{};
      selected = planningToggleSlot(selected: selected, cell: free);
      expect(selected, {planningSlotKey(free.start)});

      selected = planningToggleSlot(selected: selected, cell: busy);
      expect(selected, {planningSlotKey(free.start)});

      selected = planningToggleSlot(
        selected: selected,
        cell: free.copyWith(selected: true),
      );
      expect(selected, isEmpty);
    });

    test('weekly expand and conflict annotation with suggested slot', () {
      final bases = [DateTime(2026, 12, 5, 9)];
      final rows = planningExpandWeekly(
        baseStarts: bases,
        durationMinutes: 50,
        sessionCount: 2,
      );
      expect(rows.length, 2);
      expect(rows[1].start, DateTime(2026, 12, 12, 9));

      final leave = [
        PlanningTimeRange(
          start: DateTime(2026, 12, 12, 8),
          end: DateTime(2026, 12, 12, 12),
        ),
      ];
      final annotated = planningAnnotateConflicts(
        rows: rows,
        leaveRanges: leave,
        busyRanges: const [],
        roomBusyRanges: const [],
        freeSlotStarts: [
          DateTime(2026, 12, 5, 9),
          DateTime(2026, 12, 12, 14),
          DateTime(2026, 12, 19, 9),
        ],
        bufferMinutes: 10,
      );
      expect(annotated[0].hasConflict, isFalse);
      expect(annotated[1].hasConflict, isTrue);
      expect(annotated[1].conflicts, contains(PlanningConflictKind.leave));
      expect(annotated[1].suggestedStart, DateTime(2026, 12, 12, 14));
      expect(
        planningConflictLabel(PlanningConflictKind.leave),
        'مرخصی / مسدودسازی',
      );
    });

    test('grid marks free / busy / leave', () {
      final cells = planningBuildGrid(
        weekStart: weekStart,
        freeKeys: {planningSlotKey(DateTime(2026, 12, 5, 9))},
        busyRanges: [
          PlanningTimeRange(
            start: DateTime(2026, 12, 5, 10),
            end: DateTime(2026, 12, 5, 11),
          ),
        ],
        leaveRanges: [
          PlanningTimeRange(
            start: DateTime(2026, 12, 6, 9),
            end: DateTime(2026, 12, 6, 12),
          ),
        ],
        shifts: const [],
        providerId: 1,
        selectedKeys: {planningSlotKey(DateTime(2026, 12, 5, 9))},
        durationMinutes: 50,
      );
      final nine = cells.firstWhere(
        (c) => c.start == DateTime(2026, 12, 5, 9),
      );
      expect(nine.kind, PlanningCellKind.free);
      expect(nine.selected, isTrue);
      final ten = cells.firstWhere(
        (c) => c.start == DateTime(2026, 12, 5, 10),
      );
      expect(ten.kind, PlanningCellKind.busy);
      final leave = cells.firstWhere(
        (c) => c.start == DateTime(2026, 12, 6, 9),
      );
      expect(leave.kind, PlanningCellKind.leave);
    });
  });

  group('planning slot grid widget', () {
    testWidgets('tapping free cell toggles selection', (tester) async {
      tester.view.physicalSize = const Size(1536, 1024);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final freeStart = DateTime(2026, 12, 5, 9);
      final cells = [
        PlanningGridCell(
          start: freeStart,
          end: freeStart.add(const Duration(minutes: 50)),
          kind: PlanningCellKind.free,
        ),
        PlanningGridCell(
          start: DateTime(2026, 12, 5, 10),
          end: DateTime(2026, 12, 5, 10, 50),
          kind: PlanningCellKind.busy,
        ),
      ];
      final selected = <String>{};

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: DialogKit.font),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (ctx, setLocal) {
                final painted = [
                  for (final c in cells)
                    c.copyWith(
                      selected: selected.contains(planningSlotKey(c.start)),
                    ),
                ];
                return PlanningSlotGrid(
                  weekStart: weekStart,
                  cells: painted,
                  onToggle: (cell) {
                    setLocal(() {
                      final next = planningToggleSlot(
                        selected: selected,
                        cell: cell,
                      );
                      selected
                        ..clear()
                        ..addAll(next);
                    });
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PlanningSlotCell), findsWidgets);
      final freeCell = find.byWidgetPredicate(
        (w) =>
            w is PlanningSlotCell &&
            w.cell.kind == PlanningCellKind.free &&
            !w.cell.selected,
      );
      expect(freeCell, findsOneWidget);
      await tester.tap(freeCell);
      await tester.pumpAndSettle();
      expect(selected, {planningSlotKey(freeStart)});

      final selectedCell = find.byWidgetPredicate(
        (w) => w is PlanningSlotCell && w.cell.selected,
      );
      expect(selectedCell, findsOneWidget);
      await tester.tap(selectedCell);
      await tester.pumpAndSettle();
      expect(selected, isEmpty);
    });
  });

  group('planning conflict rows widget', () {
    testWidgets('shows Persian conflict and suggested next free', (tester) async {
      tester.view.physicalSize = const Size(1536, 1024);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var applied = false;
      final rows = [
        PlanningOccurrence(
          index: 0,
          start: DateTime(2026, 12, 5, 9),
          end: DateTime(2026, 12, 5, 9, 50),
        ),
        PlanningOccurrence(
          index: 1,
          start: DateTime(2026, 12, 12, 9),
          end: DateTime(2026, 12, 12, 9, 50),
          conflicts: const [PlanningConflictKind.leave],
          suggestedStart: DateTime(2026, 12, 12, 14),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: AdminTokens.font),
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlanningConflictList(
                rows: rows,
                onApplySuggested: (_) => applied = true,
                onRemove: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('مرخصی'), findsOneWidget);
      expect(find.textContaining('پیشنهاد'), findsOneWidget);
      await tester.tap(find.textContaining('پیشنهاد'));
      await tester.pumpAndSettle();
      expect(applied, isTrue);
    });

    testWidgets('shows create failure text for failed rows', (tester) async {
      tester.view.physicalSize = const Size(1536, 1024);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PlanningConflictList(
              rows: [
                PlanningOccurrence(
                  index: 0,
                  start: DateTime(2026, 12, 5, 9),
                  end: DateTime(2026, 12, 5, 9, 50),
                ),
              ],
              results: [
                PlanningCreateResult(
                  index: 0,
                  start: DateTime(2026, 12, 5, 9),
                  error: 'ثبت جلسه ناموفق بود',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('ثبت جلسه ناموفق بود'), findsOneWidget);
    });
  });
}
