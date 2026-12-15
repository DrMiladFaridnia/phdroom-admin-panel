// Admin · shop products / publications (menu URL /shop/products-admin/).
// GW5-06 · staff publications list for Ghadir institute scope.

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/api_list_payload.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class ShopProductsAdminView extends StatefulWidget {
  const ShopProductsAdminView({super.key});

  static const String menuUrl = '/shop/products-admin';

  @override
  State<ShopProductsAdminView> createState() => _ShopProductsAdminViewState();
}

class _ShopProductsAdminViewState extends State<ShopProductsAdminView> {
  bool _loading = true;
  String _error = '';
  List<Map<String, dynamic>> _rows = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final c = context.read<CenterProvider>();
      final res = await ApiClient().dio.get(
        '/api/v1/shop/staff/publications/',
        queryParameters: {
          'center_id': c.centerId,
          'region_id': c.regionId,
        },
      );
      final rows = apiListPayload(res.data);
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e is DioException
          ? (e.message ?? e.toString())
          : e.toString();
      setState(() {
        _error = msg;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: _loading,
      error: _error,
      empty: !_loading && _error.isEmpty && _rows.isEmpty,
      emptyTitle: 'محصولات فروشگاه',
      emptySubtitle: 'هنوز انتشاراتی برای این موسسه ثبت نشده است.',
      onRetry: _reload,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _rows.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final row = _rows[i];
          final title = (row['title'] ?? row['name'] ?? 'بدون عنوان').toString();
          final active = row['is_active'] == true;
          return ListTile(
            title: Text(title),
            subtitle: Text(
              active ? 'فعال' : 'غیرفعال',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            trailing: Text('#${row['id'] ?? ''}'),
          );
        },
      ),
    );
  }
}
