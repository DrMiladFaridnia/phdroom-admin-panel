import 'package:flutter/material.dart';
import 'package:resources/resources.dart';

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/fa_number_field.dart';

/// One required resource-group row for create/edit dialogs.
class RequiredResourceRow {
  RequiredResourceRow({this.poolId, TextEditingController? qtyCtrl})
      : qtyCtrl = qtyCtrl ??
            TextEditingController(text: NumberHelper.toPersian(1));

  int? poolId;
  final TextEditingController qtyCtrl;

  void dispose() => qtyCtrl.dispose();

  Map<String, dynamic>? toJson() {
    final pid = poolId;
    if (pid == null || pid <= 0) return null;
    final english = qtyCtrl.text.trim().replaceAllMapped(
      RegExp(r'[۰-۹]'),
      (m) => '${'۰۱۲۳۴۵۶۷۸۹'.indexOf(m[0]!)}',
    );
    final digits = english.replaceAll(RegExp(r'[^0-9]'), '');
    final qty = int.tryParse(digits) ?? 1;
    return {
      'resource_group_id': pid,
      'resource_pool_id': pid,
      'quantity': qty < 1 ? 1 : qty,
    };
  }
}

/// dialog_kit section: group picker + quantity + concurrency caption.
class RequiredResourcesSection extends StatelessWidget {
  const RequiredResourcesSection({
    super.key,
    required this.pools,
    required this.rows,
    required this.onChanged,
    this.required = true,
    this.onlineExemptHint = true,
    this.errorText,
  });

  final List<ResourcePoolData> pools;
  final List<RequiredResourceRow> rows;
  final VoidCallback onChanged;
  final bool required;
  final bool onlineExemptHint;
  final String? errorText;

  String _concurrencyLabel(ResourcePoolData? pool) {
    if (pool == null) return '';
    final cap = pool.concurrentCapacity ?? pool.capacityOverride;
    if (cap == null) return 'هم‌زمانی: بر اساس اعضا';
    return 'هم‌زمانی: ${NumberHelper.toPersian(cap)}';
  }

  @override
  Widget build(BuildContext context) {
    bool poolNameOk(String raw) {
      final t = raw.trim();
      if (t.isEmpty) return false;
      var q = 0;
      for (final cu in t.codeUnits) {
        if (cu == 0x3F || cu == 0xFFFD) q++;
      }
      return !(q >= 3 && q * 2 >= t.length);
    }

    final poolItems = <(int?, String)>[
      (null, 'انتخاب گروه منابع'),
      for (final pool in pools)
        if (poolNameOk(pool.name)) (pool.id, pool.name.trim()),
    ];
    final poolById = {for (final p in pools) p.id: p};

    return KitSectionCard(
      icon: Icons.meeting_room_outlined,
      title: 'منابع موردنیاز',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (errorText != null && errorText!.isNotEmpty) ...[
              KitNotice(
                tone: KitNoticeTone.danger,
                title: errorText!,
              ),
              const SizedBox(height: 10),
            ],
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AdminDropdown<int?>(
                          value: rows[i].poolId,
                          items: poolItems,
                          onChanged: (v) {
                            rows[i].poolId = v;
                            onChanged();
                          },
                        ),
                        if (rows[i].poolId != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _concurrencyLabel(poolById[rows[i].poolId]),
                            style: const TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 12,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FaNumberField(
                      controller: rows[i].qtyCtrl,
                      label: 'تعداد',
                      icon: Icons.numbers_outlined,
                      maxValue: 99,
                    ),
                  ),
                  IconButton(
                    tooltip: 'حذف',
                    onPressed: () {
                      rows[i].dispose();
                      rows.removeAt(i);
                      onChanged();
                    },
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  rows.add(RequiredResourceRow());
                  onChanged();
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text(
                  'افزودن گروه منابع',
                  style: TextStyle(fontFamily: DialogKit.font),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              required
                  ? (onlineExemptHint
                      ? 'برای آیتم حضوری/ترکیبی حداقل یک گروه الزامی است. آنلاین معاف است.'
                      : 'حداقل یک گروه منابع الزامی است.')
                  : 'گروه‌های منابع اختیاری است.',
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                color: Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
