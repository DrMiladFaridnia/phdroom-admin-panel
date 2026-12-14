// lib/app/pages/system/widgets/score_rules_dialog.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/app/core/color_generator.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/app/providers/system_core_provider.dart';
import 'package:smart_admin_app/app/models/system_core_models.dart';
import 'package:smart_admin_app/app/admin/features/system/pages/score_rule_form_dialog.dart';

// 📌 آیکون‌های چرخشی برای قوانین
const List<IconData> _ruleIcons = [
  Icons.rule_rounded,
  Icons.gavel_rounded,
  Icons.bookmark_rounded,
  Icons.flag_rounded,
  Icons.turned_in_rounded,
  Icons.label_rounded,
  Icons.local_offer_rounded,
  Icons.pin_rounded,
  Icons.push_pin_rounded,
  Icons.bookmark_border_rounded,
];

class ScoreRulesDialog extends StatefulWidget {
  const ScoreRulesDialog({
    super.key,
    required this.templateId,
    required this.templateTitle,
    required this.onSuccess,
  });

  final int templateId;
  final String templateTitle;
  final VoidCallback onSuccess;

  @override
  State<ScoreRulesDialog> createState() => _ScoreRulesDialogState();
}

class _ScoreRulesDialogState extends State<ScoreRulesDialog> {
  bool _isLoading = true;
  bool _isEmpty = false;
  List<ScoreRuleModel> _rules = [];
  ScoreTemplateModel? _template;

  @override
  void initState() {
    super.initState();
    _loadRules();
  }

  Future<void> _loadRules() async {
    setState(() {
      _isLoading = true;
      _isEmpty = false;
    });

    final provider = Provider.of<SystemCoreProvider>(context, listen: false);
    await provider.loadScoreRules(widget.templateId);

    if (mounted) {
      setState(() {
        _rules = provider.scoreRules;
        _template = provider.currentScoreTemplate;
        _isEmpty = _rules.isEmpty;
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshRules() async {
    final provider = Provider.of<SystemCoreProvider>(context, listen: false);
    await provider.loadScoreRules(widget.templateId);
    if (mounted) {
      setState(() {
        _rules = provider.scoreRules;
        _template = provider.currentScoreTemplate;
        _isEmpty = _rules.isEmpty;
      });
    }
    widget.onSuccess();
  }

  void _openCreateRule() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ScoreRuleFormDialog(
        templateId: widget.templateId,
        templateTitle: widget.templateTitle,
        onSuccess: () async {
          if (mounted) Navigator.pop(context);
          await _refreshRules();
        },
      ),
    );
  }

  void _openEditRule(ScoreRuleModel rule) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => ScoreRuleFormDialog(
        templateId: widget.templateId,
        templateTitle: widget.templateTitle,
        rule: rule,
        onSuccess: () async {
          if (mounted) Navigator.pop(context);
          await _refreshRules();
        },
      ),
    );
  }

  Future<void> _deleteRule(ScoreRuleModel rule) async {
    final confirmed = await DialogService().confirmDelete(
      context: context,
      title: 'حذف قانون',
      message: 'آیا از حذف این قانون مطمئن هستید؟',
      itemName: rule.title,
    );

    if (!confirmed || !mounted) return;

    final provider = Provider.of<SystemCoreProvider>(context, listen: false);
    final success = await provider.deleteScoreRule(rule.id);

    if (success && mounted) {
      ToastService().showSuccessGlobal('قانون با موفقیت حذف شد');
      await _refreshRules();
    } else if (mounted) {
      ToastService().showErrorGlobal(
        provider.scoreRuleError ?? 'خطا در حذف قانون',
      );
    }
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
        constraints: const BoxConstraints(maxWidth: 780, maxHeight: 520),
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
                      Icons.rule_rounded,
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
                          'قوانین: ${widget.templateTitle}',
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                        Text(
                          'مدیریت قوانین امتیازدهی این قالب',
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
                    onPressed: _openCreateRule,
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
                      'افزودن قانون',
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
                  ? const Center(child: CircularProgressIndicator())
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
                            'هیچ قانونی برای این قالب یافت نشد',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'برای شروع یک قانون جدید ایجاد کنید',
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
                            onPressed: _openCreateRule,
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
                            child: const Text('افزودن اولین قانون'),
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
                        children: _rules.asMap().entries.map((entry) {
                          final index = entry.key;
                          final rule = entry.value;
                          final iconData =
                              _ruleIcons[index % _ruleIcons.length];
                          final color = ColorGenerator.getColorByIndex(
                            index + 10,
                          );
                          final darkColor =
                              ColorGenerator.getDarkContrastByIndex(index + 10);

                          return _buildRuleCard(
                            rule: rule,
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

  Widget _buildRuleCard({
    required ScoreRuleModel rule,
    required int index,
    required IconData iconData,
    required Color color,
    required Color darkColor,
  }) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final isInactive = !rule.isActive;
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
                          rule.title,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: darkColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              'رویداد: ${rule.eventDisplay}',
                              style: textTheme.bodySmall?.copyWith(
                                color: darkColor.withOpacity(darkColorOpacity),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: context.primary500.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'امتیاز: ${rule.score.toString().toPersianNumber}',
                                style: textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: context.primary500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // ✅ نمایش وضعیت Apply On History
                        if (rule.applyOnHistory)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: Colors.orange.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.history_rounded,
                                  size: 12,
                                  color: Colors.orange,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'اعمال بر روی تاریخچه',
                                  style: textTheme.bodySmall?.copyWith(
                                    fontSize: 10,
                                    color: Colors.orange,
                                  ),
                                ),
                              ],
                            ),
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
                      color: rule.isActive
                          ? Colors.green.withOpacity(0.1)
                          : Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          rule.isActive
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          size: 14,
                          color: rule.isActive ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          rule.isActive ? 'فعال' : 'غیرفعال',
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: rule.isActive ? Colors.green : Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // ===== Actions =====
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _buildActionButton(
                    onPressed: () => _openEditRule(rule),
                    label: 'ویرایش',
                    icon: Icons.edit_rounded,
                    color: context.viewColor ?? Colors.indigo,
                    isFirst: true,
                    isLast: false,
                  ),
                  const SizedBox(width: 4),
                  _buildActionButton(
                    onPressed: () => _deleteRule(rule),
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
    return _RuleActionButton(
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
// 📌 دکمه عملیات قوانین
// ============================================================
class _RuleActionButton extends StatefulWidget {
  const _RuleActionButton({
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
  State<_RuleActionButton> createState() => _RuleActionButtonState();
}

class _RuleActionButtonState extends State<_RuleActionButton> {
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
