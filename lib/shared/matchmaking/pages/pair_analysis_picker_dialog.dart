// lib/app/pages/matchmaking/widgets/pair_analysis_picker_dialog.dart
//
// DIALOG (SHARED SHELL: showAdminDialog → KitModal / Mobile Sheet) —
// 📌 دیالوگ انتخاب «نفر دوم» برای تحلیل دو نفره
// ------------------------------------------------------------
// کاربر با جستجو، نفر دوم (جنس مخالف) را پیدا و انتخاب می‌کند،
// سپس با دکمه «ادامه تحلیل» انتخاب بازگردانده می‌شود.
// ساختار یکسان با psychiatric_result_dialog: kitInputDecoration + AdminPrimaryButton.

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/matchmaking/models/smart_match_model.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/matchmaking/services/smart_match_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';

Future<AdminCandidateOption?> showPairAnalysisPickerDialog(
  BuildContext context, {
  required String gender,
  String title = 'تحلیل دو نفره',
}) {
  final formKey = GlobalKey<_PairAnalysisPickerBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<AdminCandidateOption>(
    context,
    title: title,
    subtitle: 'انتخاب نفر دوم (جنس مخالف) برای مقایسه با پرونده',
    icon: Icons.people_alt_outlined,
    width: 520,
    height: 640,
    body: _PairAnalysisPickerBody(
      key: formKey,
      busy: busy,
      gender: gender,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ادامه تحلیل',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _PairAnalysisPickerBody extends StatefulWidget {
  const _PairAnalysisPickerBody({
    super.key,
    required this.busy,
    required this.gender,
  });

  /// وضعیت loading دکمهٔ اصلی (مالکِ تابع نمایش).
  final ValueNotifier<bool> busy;

  /// جنسیت نفر دوم (opposite of the case customer)
  final String gender;

  @override
  State<_PairAnalysisPickerBody> createState() =>
      _PairAnalysisPickerBodyState();
}

class _PairAnalysisPickerBodyState extends State<_PairAnalysisPickerBody> {
  final SmartMatchService _service = SmartMatchService();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  List<AdminCandidateOption> _customers = [];
  AdminCandidateOption? _selected;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCustomers('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      _loadCustomers(value.trim());
    });
  }

  Future<void> _loadCustomers(String query) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final result = await _service.getAvailableCustomers(
      query: query,
      gender: widget.gender,
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      if (result['success'] == true) {
        _customers =
            (result['data'] as List<AdminCandidateOption>?) ?? const [];
      } else {
        _error = result['error'] as String? ?? 'خطا در دریافت لیست متقاضیان';
        _customers = [];
      }
    });
  }

  Future<void> submit() async {
    final selected = _selected;
    if (selected == null) {
      ToastService().showErrorGlobal('لطفاً یک نفر را انتخاب کنید');
      return;
    }
    Navigator.of(context, rootNavigator: true).pop(selected);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ===== راهنما =====
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: context.warning.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: context.warning,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'نفر دوم را برای مقایسه با متقاضی این پرونده انتخاب کنید. '
                  'فقط کسانی نشان داده می‌شوند که فرم را پر کرده‌اند و اطلاعات‌شان برای تحلیل آماده است.',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 11.5,
                    height: 1.6,
                    color: context.warning,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ===== جستجو =====
        Text(
          'جستجوی نفر دوم:',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _searchController,
          textAlign: TextAlign.right,
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 14,
            color: context.onSurface,
          ),
          onChanged: _onSearchChanged,
          decoration: kitInputDecoration(context, hintText: 'جستجو...'),
        ),
        const SizedBox(height: 12),

        // ===== نتیجه جستجو / نفر انتخاب شده =====
        Expanded(
          child: _selected != null
              ? _buildSelected()
              : _buildSearchResults(),
        ),
      ],
    );
  }

  // ============================================================
  // 📌 نتایج جستجو
  // ============================================================

  Widget _buildSearchResults() {
    if (_isLoading && _customers.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return _buildEmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'خطا در دریافت لیست',
        message: _error!,
      );
    }

    if (_customers.isEmpty) {
      return _buildEmptyState(
        icon: Icons.search_off_rounded,
        title: 'نتیجه‌ای یافت نشد',
        message: 'مشتری فعالی از جنس مخالف با این مشخصات پیدا نشد.',
      );
    }

    return ListView.separated(
      itemCount: _customers.length,
      separatorBuilder: (context, index) => const SizedBox(height: 6),
      itemBuilder: (context, index) => _buildCustomerTile(_customers[index]),
    );
  }

  Widget _buildCustomerTile(AdminCandidateOption customer) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        setState(() => _selected = customer);
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.surfaceContainer,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: context.outlineVariant),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: context.primary500.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.person_rounded, color: context.primary500),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer.fullName,
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: context.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (customer.code != null && customer.code!.isNotEmpty)
                        'کد: ${customer.code}',
                      if (customer.city != null && customer.city!.isNotEmpty)
                        'شهر: ${customer.city}',
                    ].join(' • '),
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 11,
                      color: context.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.add_circle_outline_rounded, color: context.primary500),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 📌 نفر دوم انتخاب شده
  // ============================================================

  Widget _buildSelected() {
    final customer = _selected!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'نفر دوم انتخاب شده:',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.onSurface,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () => setState(() => _selected = null),
              icon: const Icon(Icons.edit_rounded, size: 16),
              label: const Text('تغییر'),
              style: TextButton.styleFrom(
                foregroundColor: context.primary500,
                textStyle: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.success.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: context.success.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.person_rounded, color: context.success),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.fullName,
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: context.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (customer.code != null && customer.code!.isNotEmpty)
                          'کد: ${customer.code}',
                        if (customer.city != null && customer.city!.isNotEmpty)
                          'شهر: ${customer.city}',
                      ].join(' • '),
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(
{
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 48, color: context.onSurfaceVariant.withValues(alpha: 0.4)),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12,
              color: context.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
