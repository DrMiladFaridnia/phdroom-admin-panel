// lib/app/pages/system/widgets/system_activity_detail_dialog.dart

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/system_core_service.dart';
import 'package:smart_admin_app/app/models/system_core_models.dart';

/// دیالوگ نمایش جزئیات کامل یک فعالیت
class SystemActivityDetailDialog extends StatefulWidget {
  final int auditId;

  const SystemActivityDetailDialog({super.key, required this.auditId});

  @override
  State<SystemActivityDetailDialog> createState() =>
      _SystemActivityDetailDialogState();
}

class _SystemActivityDetailDialogState
    extends State<SystemActivityDetailDialog> {
  final SystemCoreService _service = SystemCoreService();
  bool _isLoading = true;
  String? _error;
  String _description = '';
  AuditLogModel? _audit;

  // 🔥 Base URL برای تصاویر - از تنظیمات برنامه بگیرید
  String get _baseUrl => 'http://your-api-base-url.com/media/';

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final result = await _service.getActivityDetail(widget.auditId);

    if (!mounted) return;

    if (result['success']) {
      setState(() {
        _description = result['description']?.toString() ?? '';
        final auditData = result['audit'];
        if (auditData is Map) {
          _audit = AuditLogModel.fromJson(Map<String, dynamic>.from(auditData));
        }
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = result['error']?.toString() ?? 'خطا در دریافت جزئیات';
        _isLoading = false;
      });
      ToastService().showErrorGlobal(_error!);
    }
  }

  /// تبدیل تاریخ ISO به شمسی با اعداد فارسی
  String _formatDateTime(String? isoTimestamp) {
    if (isoTimestamp == null || isoTimestamp.isEmpty) return '—';
    try {
      final dt = DateTime.parse(isoTimestamp).toLocal();
      final jalali = dt.toJalali();
      final date =
          '${jalali.year}/${jalali.month.toString().padLeft(2, '0')}/${jalali.day.toString().padLeft(2, '0')}';
      final time =
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      return '$date - $time'.toPersianNumber;
    } catch (e) {
      return isoTimestamp;
    }
  }

  /// 🔥 تشخیص مقدار تصویر (گسترده)
  bool _isImageValue(dynamic value) {
    if (value == null) return false;
    final str = value.toString().trim();
    if (str.isEmpty) return false;

    final lower = str.toLowerCase();

    // لیست پسوندهای تصویر
    const imageExtensions = [
      '.jpg',
      '.jpeg',
      '.png',
      '.gif',
      '.webp',
      '.bmp',
      '.svg',
      '.ico',
      '.tiff',
      '.tif',
      '.avif',
      '.heic',
      '.heif',
    ];

    // بررسی پسوند
    for (final ext in imageExtensions) {
      if (lower.contains(ext)) return true;
    }

    // بررسی کلمات کلیدی
    const imageKeywords = [
      'image',
      'photo',
      'picture',
      'avatar',
      'logo',
      'thumbnail',
      'upload',
      'media/',
      'uploads/',
      'images/',
      'img/',
      'picture/',
      'center/logo/',
      'center/photo/',
      'file/',
      'storage/',
    ];
    for (final keyword in imageKeywords) {
      if (lower.contains(keyword)) return true;
    }

    // بررسی base64 تصویر
    if (str.startsWith('data:image/')) return true;

    // بررسی اینکه با http/https شروع میشه و شبیه تصویر هست
    if ((str.startsWith('http://') || str.startsWith('https://')) &&
        str.length > 20 &&
        (lower.contains('/') || lower.contains('.'))) {
      return true;
    }

    return false;
  }

  /// 🔥 ساخت URL کامل تصویر
  String _getFullImageUrl(String path) {
    if (path.isEmpty) return path;
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    if (path.startsWith('/')) {
      return '$_baseUrl${path.substring(1)}';
    }
    return '$_baseUrl$path';
  }

  /// دریافت نام ماژول به فارسی
  String _getModuleDisplay(String module) {
    final map = {
      'user': 'مدیریت کاربران',
      'role': 'مدیریت نقش‌ها',
      'permission': 'مدیریت دسترسی‌ها',
      'center': 'مدیریت مراکز',
      'region': 'مدیریت موسسه‌ها',
      'blog': 'وبلاگ',
      'comment': 'نظرات',
      'system': 'سیستم',
      'workflow': 'گردش کار',
      'kpi': 'شاخص‌های عملکرد',
      'score': 'امتیازات',
      'notification': 'اعلان‌ها',
      'scheduler': 'زمانبندی',
      'audit': 'گزارش‌ها',
      'dashboard': 'داشبورد',
      'access_control': 'مدیریت دسترسی',
      'cloud': 'ابر',
    };
    return map[module.toLowerCase()] ?? module;
  }

  /// دریافت رنگ عملیات
  Color _getActionColor(String action) {
    if (action.contains('ایجاد')) return Colors.green;
    if (action.contains('ویرایش')) return Colors.orange;
    if (action.contains('حذف')) return Colors.red;
    if (action.contains('تأیید')) return Colors.blue;
    if (action.contains('رد')) return Colors.red;
    if (action.contains('ورود')) return Colors.teal;
    if (action.contains('خروج')) return Colors.brown;
    if (action.contains('مشاهده')) return Colors.indigo;
    return Colors.grey;
  }

  /// دریافت آیکون عملیات
  IconData _getActionIcon(String action) {
    if (action.contains('ایجاد')) return Icons.add_circle_outline;
    if (action.contains('ویرایش')) return Icons.edit_outlined;
    if (action.contains('حذف')) return Icons.delete_outline;
    if (action.contains('تأیید')) return Icons.check_circle_outline;
    if (action.contains('رد')) return Icons.cancel_outlined;
    if (action.contains('ورود')) return Icons.login_rounded;
    if (action.contains('خروج')) return Icons.logout_rounded;
    if (action.contains('مشاهده')) return Icons.visibility_outlined;
    return Icons.circle_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: isDark ? Colors.grey[900] : Colors.white,
      child: Container(
        width: 860,
        constraints: const BoxConstraints(maxWidth: 860, maxHeight: 640),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ===== Header =====
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colorScheme.primary,
                    colorScheme.primary.withOpacity(0.7),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.compare_arrows_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'مقایسه تغییرات',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                        Text(
                          'مشاهده جزئیات قبل و بعد از تغییر',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withOpacity(0.8),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ===== Content =====
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 48,
                            color: colorScheme.error,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 14,
                              color: colorScheme.error,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _loadDetail,
                            child: const Text('تلاش مجدد'),
                          ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ===== توضیحات =====
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: colorScheme.primary.withOpacity(0.2),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _getActionIcon(_audit?.actionDisplay ?? ''),
                                  size: 20,
                                  color: _getActionColor(
                                    _audit?.actionDisplay ?? '',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _description,
                                    style: TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurface,
                                      height: 1.6,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // ===== اطلاعات پایه =====
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: colorScheme.outline.withOpacity(0.15),
                              ),
                            ),
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              alignment: WrapAlignment.start,
                              children: [
                                _buildInfoChip(
                                  context,
                                  'ماژول',
                                  _getModuleDisplay(_audit?.module ?? '—'),
                                  Icons.apps_rounded,
                                  colorScheme.primary,
                                ),
                                _buildInfoChip(
                                  context,
                                  'موجودیت',
                                  _audit?.entityType ?? '—',
                                  Icons.category_rounded,
                                  colorScheme.primary,
                                ),
                                _buildInfoChip(
                                  context,
                                  'عنوان',
                                  _audit?.entityTitle.isNotEmpty == true
                                      ? _audit!.entityTitle
                                      : '—',
                                  Icons.title_rounded,
                                  colorScheme.primary,
                                ),
                                _buildInfoChip(
                                  context,
                                  'عملیات',
                                  _audit?.actionDisplay ?? '—',
                                  _getActionIcon(_audit?.actionDisplay ?? ''),
                                  _getActionColor(_audit?.actionDisplay ?? ''),
                                ),
                                _buildInfoChip(
                                  context,
                                  'کاربر',
                                  _audit?.userName ?? 'سیستم',
                                  Icons.person_rounded,
                                  colorScheme.primary,
                                ),
                                _buildInfoChip(
                                  context,
                                  'زمان',
                                  _formatDateTime(_audit?.createdAt),
                                  Icons.schedule_rounded,
                                  colorScheme.primary,
                                ),
                                _buildInfoChip(
                                  context,
                                  'وضعیت',
                                  _audit?.statusDisplay ?? '—',
                                  Icons.check_circle_outline_rounded,
                                  _audit?.statusDisplay.contains('موفق') == true
                                      ? Colors.green
                                      : Colors.red,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // ===== مقایسه تغییرات =====
                          if (_hasChanges())
                            _buildComparisonSection(context, colorScheme),
                        ],
                      ),
                    ),
            ),

            const SizedBox(height: 16),

            // ===== Actions =====
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('بستن'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool _hasChanges() {
    if (_audit == null) return false;
    final before = _audit!.beforeData;
    final after = _audit!.afterData;
    return (before != null && before.isNotEmpty) ||
        (after != null && after.isNotEmpty);
  }

  Widget _buildInfoChip(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonSection(
    BuildContext context,
    ColorScheme colorScheme,
  ) {
    final before = _audit!.beforeData ?? {};
    final after = _audit!.afterData ?? {};

    // همه کلیدهای موجود در قبل و بعد
    final allKeys = {...before.keys, ...after.keys}.toList()..sort();

    // فیلدهایی که تغییر کرده‌اند
    final changedKeys = allKeys.where((key) {
      final b = before[key];
      final a = after[key];
      return _formatRawValue(b) != _formatRawValue(a);
    }).toList();

    // فیلدهایی که فقط در قبل هستند (حذف شده)
    final onlyBeforeKeys = before.keys
        .where((key) => !after.containsKey(key))
        .toList();

    // فیلدهایی که فقط در بعد هستند (اضافه شده)
    final onlyAfterKeys = after.keys
        .where((key) => !before.containsKey(key))
        .toList();

    if (changedKeys.isEmpty &&
        onlyBeforeKeys.isEmpty &&
        onlyAfterKeys.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ===== عنوان بخش مقایسه =====
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Colors.red.withOpacity(0.12),
                Colors.green.withOpacity(0.12),
              ],
            ),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colorScheme.outline.withOpacity(0.15)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.compare_arrows_rounded,
                    size: 18,
                    color: Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'مقایسه تغییرات',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  _buildChangeCountChip(
                    'تغییر',
                    changedKeys.length,
                    Colors.orange,
                  ),
                  const SizedBox(width: 6),
                  _buildChangeCountChip(
                    'حذف',
                    onlyBeforeKeys.length,
                    Colors.red,
                  ),
                  const SizedBox(width: 6),
                  _buildChangeCountChip(
                    'افزودن',
                    onlyAfterKeys.length,
                    Colors.green,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // ===== جدول مقایسه =====
        LayoutBuilder(
          builder: (context, constraints) {
            return Container(
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(
                  color: colorScheme.outline.withOpacity(0.15),
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: SizedBox(
                    width: constraints.maxWidth > 750
                        ? constraints.maxWidth
                        : 750,
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        dividerColor: colorScheme.outline.withOpacity(0.2),
                      ),
                      child: DataTable(
                        headingTextStyle: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        dataTextStyle: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                        ),
                        headingRowColor: WidgetStateProperty.all(
                          colorScheme.surfaceContainerLowest,
                        ),
                        showBottomBorder: true,
                        columnSpacing: 16,
                        horizontalMargin: 12,
                        columns: const [
                          DataColumn(
                            label: SizedBox(width: 140, child: Text('فیلد')),
                          ),
                          DataColumn(
                            label: SizedBox(
                              width: 220,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.arrow_back_rounded,
                                    size: 16,
                                    color: Colors.red,
                                  ),
                                  SizedBox(width: 4),
                                  Text('قبل از تغییر'),
                                ],
                              ),
                            ),
                          ),
                          DataColumn(
                            label: SizedBox(
                              width: 220,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                    color: Colors.green,
                                  ),
                                  SizedBox(width: 4),
                                  Text('بعد از تغییر'),
                                ],
                              ),
                            ),
                          ),
                        ],
                        rows: [
                          // ===== فیلدهای تغییر کرده =====
                          ...changedKeys.map((key) {
                            final beforeValue = before[key];
                            final afterValue = after[key];

                            final isImageBefore = _isImageValue(beforeValue);
                            final isImageAfter = _isImageValue(afterValue);

                            return DataRow(
                              color: WidgetStateProperty.all(
                                Colors.orange.withOpacity(0.05),
                              ),
                              cells: [
                                DataCell(
                                  Text(
                                    _formatFieldName(key),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  _buildValueWidget(
                                    context,
                                    beforeValue,
                                    isImageBefore,
                                    key: key,
                                    isBefore: true,
                                  ),
                                ),
                                DataCell(
                                  _buildValueWidget(
                                    context,
                                    afterValue,
                                    isImageAfter,
                                    key: key,
                                    isBefore: false,
                                    compareWith: beforeValue,
                                  ),
                                ),
                              ],
                            );
                          }),

                          // ===== فیلدهای فقط قبل =====
                          ...onlyBeforeKeys.map((key) {
                            final value = before[key];
                            final isImage = _isImageValue(value);

                            return DataRow(
                              color: WidgetStateProperty.all(
                                Colors.red.withOpacity(0.03),
                              ),
                              cells: [
                                DataCell(
                                  Text(
                                    _formatFieldName(key),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: Colors.red.withOpacity(0.3),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.remove_circle_outline,
                                          size: 14,
                                          color: Colors.red,
                                        ),
                                        const SizedBox(width: 4),
                                        _buildValueWidget(
                                          context,
                                          value,
                                          isImage,
                                          key: key,
                                          isBefore: true,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      '—',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),

                          // ===== فیلدهای فقط بعد =====
                          ...onlyAfterKeys.map((key) {
                            final value = after[key];
                            final isImage = _isImageValue(value);

                            return DataRow(
                              color: WidgetStateProperty.all(
                                Colors.green.withOpacity(0.03),
                              ),
                              cells: [
                                DataCell(
                                  Text(
                                    _formatFieldName(key),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      '—',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: Colors.green.withOpacity(0.3),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.add_circle_outline,
                                          size: 14,
                                          color: Colors.green,
                                        ),
                                        const SizedBox(width: 4),
                                        _buildValueWidget(
                                          context,
                                          value,
                                          isImage,
                                          key: key,
                                          isBefore: false,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  /// 🔥 ویجت نمایش مقدار
  Widget _buildValueWidget(
    BuildContext context,
    dynamic value,
    bool isImage, {
    required String key,
    required bool isBefore,
    dynamic compareWith,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    if (value == null) {
      return const Text(
        '—',
        style: TextStyle(fontSize: 12, color: Colors.grey),
      );
    }

    final strValue = value.toString();

    // 🔥 اگر تصویر است
    if (isImage) {
      final fullUrl = _getFullImageUrl(strValue);
      return GestureDetector(
        onTap: () => _showImagePreview(context, fullUrl),
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: colorScheme.primary.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: CachedNetworkImage(
              imageUrl: fullUrl,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                color: colorScheme.surfaceContainerHighest,
                child: const Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                color: colorScheme.errorContainer,
                child: Icon(
                  Icons.image_not_supported_rounded,
                  color: colorScheme.error,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
      );
    }

    // 🔥 اگر مقدار طولانی است (بیش از 80 کاراکتر یا JSON)
    final isLong =
        strValue.length > 80 ||
        strValue.contains('{') ||
        strValue.contains('[');

    if (isLong && compareWith != null) {
      return GestureDetector(
        onTap: () => _showTextComparisonDialog(
          context,
          compareWith.toString(),
          strValue,
          _formatFieldName(key),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: isBefore
                ? Colors.red.withOpacity(0.05)
                : Colors.green.withOpacity(0.05),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: isBefore
                  ? Colors.red.withOpacity(0.2)
                  : Colors.green.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Expanded(
                child: Text(
                  _truncateText(strValue, 60),
                  style: TextStyle(
                    fontSize: 12,
                    color: isBefore
                        ? Colors.red.shade700
                        : Colors.green.shade700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.open_in_new_rounded,
                size: 14,
                color: isBefore ? Colors.red.shade400 : Colors.green.shade400,
              ),
            ],
          ),
        ),
      );
    }

    // 🔥 نمایش متن ساده
    return Text(
      strValue,
      style: TextStyle(
        fontSize: 12,
        color: isBefore ? Colors.red.shade700 : Colors.green.shade700,
      ),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    );
  }

  /// 🔥 کوتاه کردن متن
  String _truncateText(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    // اگر JSON است، سعی می‌کنیم خوانا تر کنیم
    if (text.contains('{') || text.contains('[')) {
      // فقط کلیدهای اصلی رو نشون بدیم
      try {
        final map = Map<String, dynamic>.from(text as Map);
        final keys = map.keys.take(3).join('، ');
        if (map.keys.length > 3) {
          return '{ $keys و ${map.keys.length - 3} فیلد دیگر }';
        }
        return '{ $keys }';
      } catch (_) {
        return text.substring(0, maxLength) + '...';
      }
    }
    return text.substring(0, maxLength) + '...';
  }

  /// 🔥 نمایش پیش‌نمایش تصویر بزرگ
  void _showImagePreview(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: Colors.black.withOpacity(0.85),
          child: Stack(
            alignment: Alignment.center,
            children: [
              InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                  placeholder: (context, url) => Container(
                    color: Colors.grey[900],
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: Colors.grey[900],
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.broken_image_rounded,
                            color: Colors.white,
                            size: 48,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'خطا در بارگذاری تصویر',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 20,
                right: 20,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 30,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'برای بزرگنمایی دو انگشت خود را باز کنید',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 🔥 نمایش دیالوگ مقایسه متن
  void _showTextComparisonDialog(
    BuildContext context,
    String before,
    String after,
    String fieldName,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: isDark ? Colors.grey[900] : Colors.white,
        child: Container(
          width: 700,
          constraints: const BoxConstraints(maxWidth: 700, maxHeight: 500),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colorScheme.primary,
                      colorScheme.primary.withOpacity(0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.text_fields_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'مقایسه متن: $fieldName',
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                          Text(
                            'مشاهده تفاوت‌های متن قبل و بعد',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              color: Colors.white.withOpacity(0.8),
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // محتوای مقایسه
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // متن قبل
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.red.withOpacity(0.2),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.arrow_back_rounded,
                                  size: 16,
                                  color: Colors.red,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'قبل از تغییر',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.red.shade700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _buildHighlightedText(
                              before,
                              after,
                              isBefore: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // متن بعد
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.green.withOpacity(0.2),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 16,
                                  color: Colors.green,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'بعد از تغییر',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.green.shade700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _buildHighlightedText(
                              after,
                              before,
                              isBefore: false,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('بستن'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 🔥 نمایش متن با هایلایت تفاوت‌ها
  Widget _buildHighlightedText(
    String text,
    String compareText, {
    required bool isBefore,
  }) {
    if (text.isEmpty) {
      return const Text(
        '—',
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13,
          color: Colors.grey,
        ),
      );
    }

    // اگر متن JSON است، سعی می‌کنیم زیباتر نمایش بدیم
    if ((text.startsWith('{') && text.endsWith('}')) ||
        (text.startsWith('[') && text.endsWith(']'))) {
      try {
        // تلاش برای پارس JSON
        final data = Map<String, dynamic>.from(text as Map);
        final compareData = compareText.isNotEmpty
            ? Map<String, dynamic>.from(compareText as Map)
            : <String, dynamic>{};

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: data.entries.map((entry) {
            final key = entry.key;
            final value = entry.value;
            final compareValue = compareData[key];
            final isChanged = value != compareValue;

            return Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$_formatFieldName(key): ',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: isChanged
                            ? (isBefore
                                  ? Colors.red.withOpacity(0.15)
                                  : Colors.green.withOpacity(0.15))
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(3),
                        border: isChanged
                            ? Border.all(
                                color: isBefore
                                    ? Colors.red.withOpacity(0.4)
                                    : Colors.green.withOpacity(0.4),
                                width: 1,
                              )
                            : null,
                      ),
                      child: Text(
                        value?.toString() ?? '—',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                          fontWeight: isChanged
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: isChanged
                              ? (isBefore
                                    ? Colors.red.shade800
                                    : Colors.green.shade800)
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      } catch (_) {
        // اگر JSON نبود، به صورت عادی نمایش بده
      }
    }

    // نمایش عادی متن
    return Text(
      text,
      style: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 13,
        height: 1.6,
      ),
    );
  }

  Widget _buildChangeCountChip(String label, int count, Color color) {
    if (count == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        '$label: ${count.toString().toPersianNumber}',
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  /// 🔥 مقدار خام برای مقایسه
  String _formatRawValue(dynamic value) {
    if (value == null) return 'null';
    if (value is bool) return value ? 'true' : 'false';
    if (value is num) return value.toString();
    if (value is Map) {
      try {
        return value.toString();
      } catch (_) {
        return 'Map';
      }
    }
    if (value is List) {
      return value.join(', ');
    }
    return value.toString();
  }

  String _formatFieldName(String key) {
    final map = {
      'id': 'شناسه',
      'code': 'کد',
      'name': 'نام',
      'title': 'عنوان',
      'logo': 'لوگو',
      'domain': 'دامنه',
      'address': 'آدرس',
      'status': 'وضعیت',
      'is_active': 'فعال',
      'created_at': 'زمان ایجاد',
      'updated_at': 'زمان ویرایش',
      'description': 'توضیحات',
      'module': 'ماژول',
      'action': 'عملیات',
      'center_id': 'مرکز',
      'region_id': 'موسسه',
      'set_center': 'تنظیم مرکز',
      'expired_at': 'زمان انقضا',
      'creator_id': 'ایجادکننده',
      'manager_id': 'مدیر',
      'primary_color': 'رنگ اصلی',
      'username': 'نام کاربری',
      'full_name': 'نام کامل',
      'email': 'ایمیل',
      'phone': 'تلفن',
      'phone_number': 'شماره موبایل',
      'national_id': 'کد ملی',
      'is_superuser': 'مدیر کل',
      'is_staff': 'کارمند',
      'last_login': 'آخرین ورود',
      'date_joined': 'تاریخ عضویت',
      'priority': 'اولویت',
      'score': 'امتیاز',
      'type': 'نوع',
      'role': 'نقش',
      'permission': 'دسترسی',
      'center': 'مرکز',
      'region': 'موسسه',
      'parent': 'والد',
      'children': 'زیرمجموعه',
      'count': 'تعداد',
      'value': 'مقدار',
      'data': 'داده',
      'config': 'تنظیمات',
      'settings': 'تنظیمات',
      'meta': 'فراداده',
      'metadata': 'فراداده',
      'extra': 'اطلاعات اضافی',
      'attributes': 'ویژگی‌ها',
      'properties': 'خصوصیات',
      'fields': 'فیلدها',
      'avatar': 'آواتار',
      'picture': 'تصویر',
      'photo': 'عکس',
      'thumbnail': 'تصویر کوچک',
    };
    return map[key] ?? key;
  }
}
