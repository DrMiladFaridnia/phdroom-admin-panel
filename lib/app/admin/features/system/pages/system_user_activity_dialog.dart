// lib/app/pages/system/widgets/system_user_activity_dialog.dart

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/system_core_service.dart';
import 'package:smart_admin_app/app/models/system_core_models.dart';
import 'package:smart_admin_app/app/admin/features/system/pages/system_activity_detail_dialog.dart';

/// دیالوگ نمایش فعالیت‌های یک کاربر در یک بازه زمانی مشخص
class SystemUserActivityDialog extends StatefulWidget {
  final UserAuditSummaryModel user;
  final String? loginTime;
  final String? logoutTime;

  const SystemUserActivityDialog({
    super.key,
    required this.user,
    this.loginTime,
    this.logoutTime,
  });

  @override
  State<SystemUserActivityDialog> createState() =>
      _SystemUserActivityDialogState();
}

class _SystemUserActivityDialogState extends State<SystemUserActivityDialog> {
  final SystemCoreService _service = SystemCoreService();
  bool _isLoading = true;
  String? _error;
  List<AuditLogModel> _activities = [];
  Map<String, dynamic>? _sessionInfo;

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    // برای Session آنلاین، logout_time ارسال نمی‌شود
    final effectiveLogout = widget.user.status == 'online'
        ? null
        : (widget.logoutTime ?? widget.user.lastLogout);

    final result = await _service.getUserActivityDetail(
      userId: widget.user.userId,
      loginTime: widget.loginTime ?? widget.user.firstLogin,
      logoutTime: effectiveLogout,
    );

    if (!mounted) return;

    if (result['success']) {
      final activities =
          (result['activities'] as List?)
              ?.map((e) => AuditLogModel.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          [];

      setState(() {
        _activities = activities;
        _sessionInfo = result['session'] as Map<String, dynamic>?;
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = result['error']?.toString() ?? 'خطا در دریافت فعالیت‌ها';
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

  /// آیکون عملیات
  Widget _buildActionIcon(String action) {
    IconData icon;
    Color color;
    if (action.contains('ایجاد')) {
      icon = Icons.add_circle_outline;
      color = Colors.green;
    } else if (action.contains('ویرایش')) {
      icon = Icons.edit_outlined;
      color = Colors.orange;
    } else if (action.contains('حذف')) {
      icon = Icons.delete_outline;
      color = Colors.red;
    } else if (action.contains('تأیید')) {
      icon = Icons.check_circle_outline;
      color = Colors.blue;
    } else if (action.contains('رد')) {
      icon = Icons.cancel_outlined;
      color = Colors.red;
    } else if (action.contains('ورود')) {
      icon = Icons.login_rounded;
      color = Colors.teal;
    } else if (action.contains('خروج')) {
      icon = Icons.logout_rounded;
      color = Colors.brown;
    } else if (action.contains('مشاهده')) {
      icon = Icons.visibility_outlined;
      color = Colors.indigo;
    } else {
      icon = Icons.circle_outlined;
      color = Colors.grey;
    }

    return Icon(icon, size: 18, color: color);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final textTheme = theme.textTheme;

    final displayName = widget.user.fullName.isNotEmpty
        ? widget.user.fullName
        : widget.user.username;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: isDark ? Colors.grey[900] : Colors.white,
      child: Container(
        width: 880,
        constraints: const BoxConstraints(maxWidth: 880, maxHeight: 620),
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
                      Icons.history_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'فعالیت‌های $displayName',
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                        Text(
                          'لیست فعالیت‌های کاربر در این بازه زمانی',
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
            const SizedBox(height: 14),

            // ===== Summary Info =====
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.primary.withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: colorScheme.primary.withOpacity(0.15),
                ),
              ),
              child: Wrap(
                spacing: 20,
                runSpacing: 6,
                alignment: WrapAlignment.start,
                children: [
                  _buildSummaryChip(
                    context,
                    'ورود',
                    _formatDateTime(widget.user.firstLogin),
                    Icons.login_rounded,
                    Colors.teal,
                  ),
                  _buildSummaryChip(
                    context,
                    'خروج',
                    widget.user.status == 'online'
                        ? 'آنلاین'
                        : _formatDateTime(widget.user.lastLogout),
                    Icons.logout_rounded,
                    widget.user.status == 'online'
                        ? Colors.green
                        : Colors.brown,
                  ),
                  _buildSummaryChip(
                    context,
                    'تعداد فعالیت',
                    '${_activities.length.toString().toPersianNumber}',
                    Icons.list_alt_rounded,
                    colorScheme.primary,
                  ),
                  if (_sessionInfo != null && _sessionInfo!['duration'] != null)
                    _buildSummaryChip(
                      context,
                      'مدت',
                      _formatDuration(_sessionInfo!['duration']),
                      Icons.timer_rounded,
                      Colors.orange,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ===== Activities Table with Scroll =====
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
                            onPressed: _loadActivities,
                            child: const Text('تلاش مجدد'),
                          ),
                        ],
                      ),
                    )
                  : _activities.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inbox_rounded,
                            size: 48,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'فعالیتی در این بازه ثبت نشده است',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 14,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: colorScheme.outline.withOpacity(0.2),
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.vertical,
                          physics: const BouncingScrollPhysics(),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                child: SizedBox(
                                  width: constraints.maxWidth > 700
                                      ? constraints.maxWidth
                                      : 700,
                                  child: Theme(
                                    data: theme.copyWith(
                                      dividerColor: colorScheme.outline,
                                      dividerTheme: DividerThemeData(
                                        color: colorScheme.outline,
                                      ),
                                    ),
                                    child: DataTable(
                                      headingTextStyle: textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: colorScheme.primary,
                                          ),
                                      dataTextStyle: textTheme.bodySmall,
                                      headingRowColor: WidgetStateProperty.all(
                                        colorScheme.primaryContainer
                                            .withOpacity(0.4),
                                      ),
                                      showBottomBorder: true,
                                      columnSpacing: 14,
                                      horizontalMargin: 8,
                                      columns: const [
                                        DataColumn(
                                          label: Text('#'),
                                          numeric: true,
                                        ),
                                        DataColumn(label: Text('فعالیت')),
                                        DataColumn(label: Text('ماژول')),
                                        DataColumn(label: Text('عملیات')),
                                        DataColumn(label: Text('زمان')),
                                      ],
                                      rows: _activities.asMap().entries.map((
                                        entry,
                                      ) {
                                        final index = entry.key;
                                        final activity = entry.value;

                                        return DataRow(
                                          onSelectChanged: (_) =>
                                              _showActivityDetail(
                                                context,
                                                activity.id,
                                              ),
                                          cells: [
                                            DataCell(
                                              SizedBox(
                                                width: 40,
                                                child: Text(
                                                  (index + 1)
                                                      .toString()
                                                      .toPersianNumber,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 200,
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    _buildActionIcon(
                                                      activity.actionDisplay,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Flexible(
                                                      child: Text(
                                                        activity
                                                                .entityTitle
                                                                .isNotEmpty
                                                            ? activity
                                                                  .entityTitle
                                                            : activity.module,
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          color: colorScheme
                                                              .primary,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          decoration:
                                                              TextDecoration
                                                                  .underline,
                                                          decorationColor:
                                                              colorScheme
                                                                  .primary
                                                                  .withOpacity(
                                                                    0.3,
                                                                  ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 120,
                                                child: Text(
                                                  _getModuleDisplay(
                                                    activity.module,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: _getActionColor(
                                                    activity.actionDisplay,
                                                  ).withOpacity(0.1),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  activity.actionDisplay,
                                                  style: TextStyle(
                                                    color: _getActionColor(
                                                      activity.actionDisplay,
                                                    ),
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              SizedBox(
                                                width: 140,
                                                child: Text(
                                                  _formatDateTime(
                                                    activity.createdAt,
                                                  ),
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
            ),

            const SizedBox(height: 14),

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

  Widget _buildSummaryChip(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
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
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(String? durationStr) {
    if (durationStr == null) return '—';
    try {
      final parts = durationStr.split(':');
      if (parts.length == 3) {
        final hours = int.tryParse(parts[0]) ?? 0;
        final minutes = int.tryParse(parts[1]) ?? 0;
        final seconds = int.tryParse(parts[2].split('.').first) ?? 0;

        if (hours > 0) {
          return '${hours.toString().toPersianNumber} ساعت ${minutes.toString().toPersianNumber} دقیقه';
        } else if (minutes > 0) {
          return '${minutes.toString().toPersianNumber} دقیقه ${seconds.toString().toPersianNumber} ثانیه';
        } else {
          return '${seconds.toString().toPersianNumber} ثانیه';
        }
      }
      return durationStr;
    } catch (_) {
      return durationStr;
    }
  }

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
    };
    return map[module.toLowerCase()] ?? module;
  }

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

  void _showActivityDetail(BuildContext context, int auditId) {
    showDialog(
      context: context,
      builder: (_) => SystemActivityDetailDialog(auditId: auditId),
    );
  }
}
