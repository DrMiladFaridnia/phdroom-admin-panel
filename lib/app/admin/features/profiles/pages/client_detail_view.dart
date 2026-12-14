// Admin · client detail — sensitive fields gated by ActionChecker.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:profiles/profiles.dart';
import 'package:provider/provider.dart' as p;

import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class ClientDetailView extends ConsumerStatefulWidget {
  const ClientDetailView({super.key, required this.clientId});

  final int clientId;

  @override
  ConsumerState<ClientDetailView> createState() => _ClientDetailViewState();
}

class _ClientDetailViewState extends ConsumerState<ClientDetailView> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _data = const {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final center = p.Provider.of<CenterProvider>(context, listen: false);
      final data = await ref.read(profilesRepositoryProvider).getClient(
            widget.clientId,
            centerId: center.centerId,
            regionId: center.regionId,
          );
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت جزئیات مراجع';
      });
    }
  }

  String _str(dynamic v) {
    if (v == null) return '';
    final s = v.toString().trim();
    if (s.isEmpty || s == 'null') return '';
    return s;
  }

  String _channelFa(String raw) {
    switch (raw) {
      case 'phone':
      case 'sms':
        return 'تلفن / پیامک';
      case 'email':
        return 'رایانامه';
      case 'app':
      case 'in_app':
        return 'درون‌برنامه‌ای';
      default:
        return raw.isEmpty ? '—' : raw;
    }
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(label, style: adminCellStyle(color: AdminTokens.muted)),
          ),
          Expanded(
            child: Text(value.isEmpty ? '—' : value, style: adminCellStyle()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(canViewClientsProvider)) {
      return const Scaffold(
        body: Center(child: Text('مجوز مشاهدهٔ مراجعان را ندارید.')),
      );
    }

    final sensitive = _data['sensitive'];
    final Map<String, dynamic>? sens =
        sensitive is Map ? Map<String, dynamic>.from(sensitive) : null;
    final name = _str(_data['full_name']);
    final title = name.isEmpty ? 'مراجع بدون نام' : name;

    return Scaffold(
      body: AdminPage(
        loading: _loading,
        error: _error ?? '',
        onRetry: _load,
        empty: false,
        filter: AdminFilterBar(
          children: [
            AdminButton(
              label: 'بازگشت',
              icon: Icons.arrow_back_rounded,
              kind: AdminButtonKind.ghost,
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/profiles/clients');
                }
              },
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: AdminText.ts(
                  AdminText.sectionTitle,
                  FontWeight.w800,
                  AdminTokens.ink,
                ),
              ),
              const SizedBox(height: 16),
              _row(
                'کانال تماس ترجیحی',
                _channelFa(_str(_data['preferred_contact_channel'])),
              ),
              _row('زبان', _str(_data['language'])),
              _row('منبع ارجاع', _str(_data['referral_source'])),
              const Divider(height: 32),
              Text(
                'اطلاعات حساس',
                style: AdminText.ts(
                  AdminText.sectionTitle,
                  FontWeight.w700,
                  AdminTokens.ink,
                ),
              ),
              const SizedBox(height: 8),
              if (sens == null)
                Text(
                  'برای مشاهدهٔ فیلدهای حساس مجوز ویژه لازم است.',
                  style: adminCellStyle(color: AdminTokens.muted),
                )
              else ...[
                _row(
                  'نام تماس اضطراری',
                  _str(sens['emergency_contact_name']),
                ),
                _row(
                  'موبایل اضطراری',
                  _str(sens['emergency_contact_phone']),
                ),
                _row(
                  'نیازهای دسترس‌پذیری',
                  _str(sens['accessibility_needs']),
                ),
              ],
              const Divider(height: 32),
              Text(
                'پرونده دیجیتال دانشجو',
                style: AdminText.ts(
                  AdminText.sectionTitle,
                  FontWeight.w700,
                  AdminTokens.ink,
                ),
              ),
              const SizedBox(height: 8),
              if (_data['student_dossier'] is! Map)
                Text(
                  'پرونده‌ای برای این دانشجو ثبت نشده است.',
                  style: adminCellStyle(color: AdminTokens.muted),
                )
              else ...[
                _row(
                  'وضعیت',
                  _str((_data['student_dossier'] as Map)['status']),
                ),
                _row(
                  'سطح نمایش',
                  _str((_data['student_dossier'] as Map)['visibility_level']),
                ),
                _row(
                  'بخش‌های تکمیل‌شده',
                  '${_str((_data['student_dossier'] as Map)['completed_sections'])}'
                  ' / '
                  '${_str((_data['student_dossier'] as Map)['total_sections'])}',
                ),
                _row(
                  'خلاصه',
                  _str((_data['student_dossier'] as Map)['summary']),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
