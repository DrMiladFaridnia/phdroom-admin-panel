// lib/app/pages/matchmaking/widgets/case_detail_table.dart
//
// جدول یکپارچهٔ جزئیات پرونده — بازطراحی مدرن برای مشخصات، فرم‌ها و ارزیابی‌ها.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/case_detail_design.dart';

const String _font = 'Vazirmatn';

// ============================================================
// ۱) جدول چندستونهٔ عمومی
// ============================================================

class CaseDetailColumn {
  const CaseDetailColumn({
    required this.title,
    this.flex = 1,
    this.alignment = AlignmentDirectional.centerStart,
  });

  final String title;
  final int flex;
  final AlignmentGeometry alignment;
}

class CaseDetailCell {
  const CaseDetailCell(
    this.child, {
    this.flex = 1,
    this.alignment = AlignmentDirectional.centerStart,
  });

  final Widget child;
  final int flex;
  final AlignmentGeometry alignment;
}

class CaseDetailTable extends StatelessWidget {
  const CaseDetailTable({
    super.key,
    required this.columns,
    required this.rows,
    this.showHeader = true,
    this.minWidth = 0,
  });

  final List<CaseDetailColumn> columns;
  final List<List<CaseDetailCell>> rows;
  final bool showHeader;
  final double minWidth;

  static const double _headerHeight = 48;
  static const double _rowVerticalPadding = 15;
  static const double _horizontalPadding = 16;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      decoration: BoxDecoration(
        color: p.cardBackground,
        borderRadius: BorderRadius.circular(CaseDetailTokens.rMd),
        border: Border.all(color: p.divider.withValues(alpha: 0.9)),
        boxShadow: CaseDetailTokens.softShadow(p.cardShadow),
      ),
      clipBehavior: Clip.antiAlias,
      child: minWidth > 0
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: _buildContent(context, minWidth),
            )
          : _buildContent(context, double.infinity),
    );
  }

  Widget _buildContent(BuildContext context, double width) {
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: width),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showHeader) _buildHeaderRow(context),
          for (var i = 0; i < rows.length; i++)
            _buildDataRow(context, rows[i], index: i, isLast: i == rows.length - 1),
        ],
      ),
    );
  }

  Widget _buildHeaderRow(BuildContext context) {
    final p = context.palette;
    return Container(
      height: _headerHeight,
      padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [
            Color.lerp(p.surfaceContainerLow, p.primaryContainer, 0.18)!,
            p.surfaceContainerLow,
          ],
        ),
        border: Border(bottom: BorderSide(color: p.divider)),
      ),
      child: Row(
        children: _buildCells(
          context,
          columns
              .map(
                (c) => CaseDetailCell(
                  Text(
                    c.title,
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: p.onSurface,
                      letterSpacing: -0.1,
                    ),
                  ),
                  flex: c.flex,
                  alignment: c.alignment,
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _buildDataRow(
    BuildContext context,
    List<CaseDetailCell> row, {
    required int index,
    required bool isLast,
  }) {
    final p = context.palette;
    final zebra = index.isOdd
        ? p.surfaceContainerLow.withValues(alpha: 0.45)
        : p.cardBackground;

    return Material(
      color: zebra,
      child: InkWell(
        onTap: null,
        hoverColor: p.primary500.withValues(alpha: 0.04),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: _horizontalPadding,
            vertical: _rowVerticalPadding,
          ),
          decoration: BoxDecoration(
            border: isLast
                ? null
                : Border(
                    bottom: BorderSide(
                      color: p.divider.withValues(alpha: 0.75),
                    ),
                  ),
          ),
          child: Row(children: _buildCells(context, row)),
        ),
      ),
    );
  }

  List<Widget> _buildCells(BuildContext context, List<CaseDetailCell> cells) {
    return [
      for (var i = 0; i < cells.length; i++) ...[
        if (i > 0) const SizedBox(width: 12),
        Expanded(
          flex: cells[i].flex,
          child: Align(
            alignment: cells[i].alignment,
            child: cells[i].child,
          ),
        ),
      ],
    ];
  }
}

// ============================================================
// ۲) ردیف label/value
// ============================================================

class CaseDetailFieldRow {
  const CaseDetailFieldRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onEdit,
    this.onApprove,
    this.onReject,
    this.showAction = true,
    this.labelFlex = 2,
    this.valueFlex = 3,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onEdit;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final bool showAction;
  final int labelFlex;
  final int valueFlex;

  bool get hasApproval => onApprove != null && onReject != null;

  List<CaseDetailCell> toCells(BuildContext context) {
    final p = context.palette;
    return [
      CaseDetailCell(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: p.primary500.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 16, color: p.primary500),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.right,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: _font,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: p.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        flex: labelFlex,
      ),
      CaseDetailCell(
        GestureDetector(
          onTap: onEdit,
          behavior: HitTestBehavior.opaque,
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: p.surfaceContainerLow.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.divider.withValues(alpha: 0.8)),
                  ),
                  child: Text(
                    value,
                    textAlign: TextAlign.right,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: _font,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: p.onSurface,
                      height: 1.45,
                    ),
                  ),
                ),
              ),
              if (showAction) ...[
                const SizedBox(width: 8),
                if (hasApproval) ...[
                  _ApprovalChip(
                    icon: Icons.check_circle_rounded,
                    label: 'تأیید',
                    color: p.success,
                    onTap: onApprove!,
                  ),
                  const SizedBox(width: 6),
                  _ApprovalChip(
                    icon: Icons.cancel_rounded,
                    label: 'رد',
                    color: p.error,
                    onTap: onReject!,
                  ),
                ] else
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          p.primary500,
                          Color.lerp(p.primary500, Colors.black, 0.12)!,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: CaseDetailTokens.glowShadow(p.primary500),
                    ),
                    child: const Icon(
                      Icons.edit_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
              ],
            ],
          ),
        ),
        flex: valueFlex,
      ),
    ];
  }
}

class CaseDetailFieldTable extends StatelessWidget {
  const CaseDetailFieldTable({
    super.key,
    required this.rows,
    this.showHeader = false,
    this.headerLabel = 'عنوان',
    this.headerValue = 'مقدار',
    this.minWidth = 0,
  });

  final List<CaseDetailFieldRow> rows;
  final bool showHeader;
  final String headerLabel;
  final String headerValue;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return CaseDetailTable(
      columns: [
        CaseDetailColumn(title: headerLabel, flex: rows.first.labelFlex),
        CaseDetailColumn(title: headerValue, flex: rows.first.valueFlex),
      ],
      rows: [for (final r in rows) r.toCells(context)],
      showHeader: showHeader,
      minWidth: minWidth,
    );
  }
}

class _ApprovalChip extends StatelessWidget {
  const _ApprovalChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: _font,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
