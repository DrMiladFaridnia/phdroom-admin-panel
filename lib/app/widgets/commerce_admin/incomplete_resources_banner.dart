import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class IncompleteResourceItem {
  const IncompleteResourceItem({
    required this.kind,
    required this.id,
    required this.title,
    required this.fixPath,
    this.status = 'نیازمند تکمیل منابع',
  });

  final String kind;
  final int id;
  final String title;
  final String fixPath;
  final String status;

  factory IncompleteResourceItem.fromJson(Map<String, dynamic> json) {
    return IncompleteResourceItem(
      kind: (json['kind'] as String?) ?? '',
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: (json['title'] as String?) ?? '',
      fixPath: (json['fix_path'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'نیازمند تکمیل منابع',
    );
  }
}

/// Amber banner listing incomplete in-person items with fix links.
class IncompleteResourcesBanner extends StatefulWidget {
  const IncompleteResourcesBanner({super.key, this.limit = 8});

  final int limit;

  @override
  State<IncompleteResourcesBanner> createState() =>
      _IncompleteResourcesBannerState();
}

class _IncompleteResourcesBannerState extends State<IncompleteResourcesBanner> {
  bool _loading = true;
  List<IncompleteResourceItem> _items = const [];
  String _statusLabel = 'نیازمند تکمیل منابع';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final scope = p.Provider.of<CenterProvider>(context, listen: false);
    if (scope.centerId <= 0) {
      setState(() {
        _loading = false;
        _items = const [];
      });
      return;
    }
    try {
      final res = await ApiClient().dio.get(
        '/api/v1/resources/incomplete-requirements/',
        queryParameters: {
          'center_id': scope.centerId,
          'region_id': scope.regionId,
        },
      );
      final raw = res.data;
      Map<String, dynamic> data = {};
      if (raw is Map && raw['data'] is Map) {
        data = Map<String, dynamic>.from(raw['data'] as Map);
      } else if (raw is Map) {
        data = Map<String, dynamic>.from(raw);
      }
      final enabled = data['enabled'] == true;
      final list = <IncompleteResourceItem>[];
      final rows = data['items'];
      if (enabled && rows is List) {
        for (final e in rows) {
          if (e is Map) {
            list.add(
              IncompleteResourceItem.fromJson(Map<String, dynamic>.from(e)),
            );
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _loading = false;
        _items = list;
        _statusLabel =
            (data['status_label'] as String?) ?? 'نیازمند تکمیل منابع';
      });
    } on DioException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _items = const [];
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _items = const [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _items.isEmpty) return const SizedBox.shrink();
    final visible = _items.take(widget.limit).toList();
    final more = _items.length - visible.length;
    final lines = <String>[
      for (final item in visible) '• ${item.title}',
      if (more > 0) 'و $more مورد دیگر…',
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitNotice(
            tone: KitNoticeTone.warning,
            title: '$_statusLabel — ${_items.length} مورد',
            message: lines.join('\n'),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final item in visible)
                TextButton(
                  onPressed: item.fixPath.isEmpty
                      ? null
                      : () => context.go(item.fixPath),
                  child: Text(
                    'تکمیل: ${item.title}',
                    style: const TextStyle(fontFamily: DialogKit.font),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
