// lib/app/pages/system/widgets/score_templates_dialog.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/app/core/color_generator.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/app/providers/system_core_provider.dart';
import 'package:smart_admin_app/app/models/system_core_models.dart';
import 'package:smart_admin_app/app/admin/features/system/pages/score_template_form_dialog.dart';
import 'package:smart_admin_app/app/admin/features/system/pages/score_rules_dialog.dart';
import 'package:smart_admin_app/app/admin/features/system/pages/score_rule_form_dialog.dart';

// 📌 آیکون‌های چرخشی برای تمپلیت‌ها
const List<IconData> _templateIcons = [
  Icons.star_rounded,
  Icons.star_border_rounded,
  Icons.emoji_events_rounded,
  Icons.workspace_premium_rounded,
  Icons.military_tech_rounded,
  Icons.auto_awesome_rounded,
  Icons.diamond_rounded,
  Icons.celebration_rounded,
  Icons.grade_rounded,
];

class ScoreTemplatesDialog extends StatefulWidget {
  const ScoreTemplatesDialog({super.key});

  @override
  State<ScoreTemplatesDialog> createState() => _ScoreTemplatesDialogState();
}

class _ScoreTemplatesDialogState extends State<ScoreTemplatesDialog> {
  bool _isLoading = true;
  bool _isEmpty = false;
  List<ScoreTemplateModel> _templates = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    setState(() {
      _isLoading = true;
      _isEmpty = false;
      _error = null;
    });

    try {
      final provider = Provider.of<SystemCoreProvider>(context, listen: false);
      await provider.loadScoreTemplates();

      if (mounted) {
        // ✅ دریافت مستقیم از provider
        final templates = provider.scoreTemplates;

        // ✅ چاپ برای دیباگ
        print('📋 تعداد تمپلیت‌های دریافتی: ${templates.length}');
        for (var t in templates) {
          print('📋 تمپلیت: ${t.title}');
        }

        setState(() {
          _templates = List.from(templates); // ✅ استفاده از List.from
          _isEmpty = _templates.isEmpty;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ خطا در بارگذاری تمپلیت‌ها: $e');
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _refreshTemplates() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final provider = Provider.of<SystemCoreProvider>(context, listen: false);
      await provider.loadScoreTemplates();

      if (mounted) {
        setState(() {
          _templates = List.from(provider.scoreTemplates);
          _isEmpty = _templates.isEmpty;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _openCreateTemplate() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ScoreTemplateFormDialog(
        onSuccess: () {
          _refreshTemplates();
        },
      ),
    );
  }

  void _openEditTemplate(ScoreTemplateModel template) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ScoreTemplateFormDialog(
        template: template,
        onSuccess: () {
          _refreshTemplates();
        },
      ),
    );
  }

  Future<void> _deleteTemplate(ScoreTemplateModel template) async {
    final confirmed = await DialogService().confirmDelete(
      context: context,
      title: 'حذف قالب',
      message: 'آیا از حذف این قالب مطمئن هستید؟',
      itemName: template.title,
    );

    if (!confirmed || !mounted) return;

    setState(() => _isLoading = true);

    try {
      final provider = Provider.of<SystemCoreProvider>(context, listen: false);
      final success = await provider.deleteScoreTemplate(template.id);

      if (success && mounted) {
        ToastService().showSuccessGlobal('قالب با موفقیت حذف شد');
        await _refreshTemplates();
      } else if (mounted) {
        ToastService().showErrorGlobal(
          provider.scoreTemplateError ?? 'خطا در حذف قالب',
        );
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        ToastService().showErrorGlobal('خطا در حذف قالب: ${e.toString()}');
        setState(() => _isLoading = false);
      }
    }
  }

  void _openRulesDialog(ScoreTemplateModel template) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ScoreRulesDialog(
        templateId: template.id,
        templateTitle: template.title,
        onSuccess: _refreshTemplates,
      ),
    );
  }

  void _openCreateRuleDialog(ScoreTemplateModel template) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ScoreRuleFormDialog(
        templateId: template.id,
        templateTitle: template.title,
        onSuccess: () {
          _refreshTemplates();
        },
      ),
    );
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
        width: 780,
        constraints: const BoxConstraints(maxWidth: 780, maxHeight: 580),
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
                      Icons.emoji_events_rounded,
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
                          'لیست قالب‌های امتیازی',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                        Text(
                          'مدیریت قالب‌ها و قوانین امتیازدهی',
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
                  ElevatedButton.icon(
                    onPressed: _openCreateTemplate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: colorScheme.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'افزودن تمپلیت',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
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
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text(
                            'در حال بارگذاری...',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    )
                  : _error != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 64,
                            color: colorScheme.error,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'خطا در بارگذاری',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.error,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadTemplates,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('تلاش مجدد'),
                          ),
                        ],
                      ),
                    )
                  : _isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inbox_rounded,
                            size: 64,
                            color: colorScheme.onSurfaceVariant.withOpacity(
                              0.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'هیچ قالبی یافت نشد',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'برای شروع یک قالب جدید ایجاد کنید',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              color: colorScheme.onSurfaceVariant.withOpacity(
                                0.7,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _openCreateTemplate,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text('افزودن اولین قالب'),
                          ),
                        ],
                      ),
                    )
                  : ScrollConfiguration(
                      behavior: ScrollConfiguration.of(
                        context,
                      ).copyWith(scrollbars: false),
                      child: ListView(
                        padding: EdgeInsets.zero,
                        physics: const BouncingScrollPhysics(),
                        children: _templates.asMap().entries.map((entry) {
                          final index = entry.key;
                          final template = entry.value;
                          final iconData =
                              _templateIcons[index % _templateIcons.length];
                          final color = ColorGenerator.getColorByIndex(index);
                          final darkColor =
                              ColorGenerator.getDarkContrastByIndex(index);

                          return _buildTemplateCard(
                            template: template,
                            index: index,
                            iconData: iconData,
                            color: color,
                            darkColor: darkColor,
                          );
                        }).toList(),
                      ),
                    ),
            ),

            const SizedBox(height: 16),

            // ===== Footer =====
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

  Widget _buildTemplateCard({
    required ScoreTemplateModel template,
    required int index,
    required IconData iconData,
    required Color color,
    required Color darkColor,
  }) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final isInactive = !template.isActive;
    final opacity = isInactive ? 0.6 : 1.0;
    final colorOpacity = isInactive ? 0.15 : 0.3;
    final darkColorOpacity = isInactive ? 0.4 : 0.7;

    return Opacity(
      opacity: opacity,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(colorOpacity),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withOpacity(isInactive ? 0.2 : 0.5),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(isInactive ? 0.05 : 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ===== Header: Icon + Title + Status =====
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: darkColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(iconData, color: darkColor, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          template.title,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: darkColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${template.rulesCount.toString().toPersianNumber} قانون',
                          style: textTheme.bodySmall?.copyWith(
                            color: darkColor.withOpacity(darkColorOpacity),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Status Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: template.isActive
                          ? Colors.green.withOpacity(0.1)
                          : Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          template.isActive
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          size: 14,
                          color: template.isActive ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          template.isActive ? 'فعال' : 'غیرفعال',
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: template.isActive
                                ? Colors.green
                                : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // ===== Info Row =====
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: context.primary500.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.rule_rounded,
                          size: 14,
                          color: context.primary500,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${template.rulesCount.toString().toPersianNumber} قانون',
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: context.primary500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // دکمه افزودن قانون
                  _buildActionButton(
                    onPressed: () => _openCreateRuleDialog(template),
                    label: 'افزودن قانون',
                    icon: Icons.add_rounded,
                    color: context.primary500,
                    isFirst: true,
                    isLast: false,
                  ),
                  const SizedBox(width: 4),
                  // دکمه مشاهده قوانین
                  _buildActionButton(
                    onPressed: () => _openRulesDialog(template),
                    label: 'مشاهده قوانین',
                    icon: Icons.visibility_rounded,
                    color: context.viewColor ?? Colors.indigo,
                    isFirst: false,
                    isLast: false,
                  ),
                  const SizedBox(width: 4),
                  // دکمه ویرایش
                  _buildActionButton(
                    onPressed: () => _openEditTemplate(template),
                    label: 'ویرایش',
                    icon: Icons.edit_rounded,
                    color: context.viewColor ?? Colors.indigo,
                    isFirst: false,
                    isLast: false,
                  ),
                  const SizedBox(width: 4),
                  // دکمه حذف
                  _buildActionButton(
                    onPressed: () => _deleteTemplate(template),
                    label: 'حذف',
                    icon: Icons.delete_rounded,
                    color: Colors.red,
                    isFirst: false,
                    isLast: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required VoidCallback onPressed,
    required String label,
    required IconData icon,
    required Color color,
    required bool isFirst,
    required bool isLast,
  }) {
    return _ActionButton(
      onPressed: onPressed,
      label: label,
      icon: icon,
      color: color,
      isFirst: isFirst,
      isLast: isLast,
      fontSize: 11,
    );
  }
}

// ============================================================
// 📌 دکمه عملیات
// ============================================================
class _ActionButton extends StatefulWidget {
  const _ActionButton({
    required this.onPressed,
    required this.label,
    required this.icon,
    required this.color,
    this.isDeleting = false,
    this.fontSize = 13,
    this.isFirst = false,
    this.isLast = false,
  });

  final VoidCallback? onPressed;
  final String label;
  final IconData icon;
  final Color color;
  final bool isDeleting;
  final double fontSize;
  final bool isFirst;
  final bool isLast;

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool isHovering = false;

  @override
  Widget build(BuildContext context) {
    BorderRadius getBorderRadius() {
      if (widget.isFirst && widget.isLast) {
        return BorderRadius.circular(8);
      }
      if (widget.isFirst) {
        return const BorderRadius.only(
          topRight: Radius.circular(8),
          bottomRight: Radius.circular(8),
        );
      }
      if (widget.isLast) {
        return const BorderRadius.only(
          topLeft: Radius.circular(8),
          bottomLeft: Radius.circular(8),
        );
      }
      return BorderRadius.zero;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => isHovering = true),
      onExit: (_) => setState(() => isHovering = false),
      child: OutlinedButton.icon(
        onPressed: widget.isDeleting ? null : widget.onPressed,
        icon: widget.isDeleting
            ? SizedBox(
                width: widget.fontSize + 2,
                height: widget.fontSize + 2,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: widget.color,
                ),
              )
            : Icon(widget.icon, size: widget.fontSize + 2),
        label: Text(
          widget.label,
          style: TextStyle(
            fontSize: widget.fontSize,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: isHovering ? widget.color : Colors.white,
          backgroundColor: isHovering ? Colors.transparent : widget.color,
          side: BorderSide(color: widget.color, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: getBorderRadius()),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          textStyle: TextStyle(
            fontSize: widget.fontSize,
            fontWeight: FontWeight.w600,
          ),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}
