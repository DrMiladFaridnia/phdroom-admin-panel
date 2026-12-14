// lib/app/pages/system/widgets/score_template_form_dialog.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/app/providers/system_core_provider.dart';
import 'package:smart_admin_app/app/models/system_core_models.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class ScoreTemplateFormDialog extends StatefulWidget {
  const ScoreTemplateFormDialog({
    super.key,
    this.template,
    required this.onSuccess,
  });

  final ScoreTemplateModel? template;
  final VoidCallback onSuccess;

  @override
  State<ScoreTemplateFormDialog> createState() =>
      _ScoreTemplateFormDialogState();
}

class _ScoreTemplateFormDialogState extends State<ScoreTemplateFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  final List<Map<String, dynamic>> _allKPIs = [
    {
      'code': 'activity_score',
      'title': 'امتیاز فعالیت',
      'default_weight': 20.0,
    },
    {'code': 'success_rate', 'title': 'نرخ موفقیت', 'default_weight': 15.0},
    {
      'code': 'session_discipline',
      'title': 'انضباط نشست',
      'default_weight': 10.0,
    },
    {
      'code': 'working_consistency',
      'title': 'استمرار فعالیت',
      'default_weight': 10.0,
    },
    {'code': 'working_time', 'title': 'زمان کاری', 'default_weight': 10.0},
    {'code': 'module_diversity', 'title': 'تنوع ماژول', 'default_weight': 10.0},
    {
      'code': 'approval_activity',
      'title': 'فعالیت تأیید',
      'default_weight': 10.0,
    },
    {'code': 'crud_balance', 'title': 'تعادل CRUD', 'default_weight': 5.0},
    {'code': 'error_rate', 'title': 'نرخ خطا', 'default_weight': 5.0},
    {
      'code': 'engagement_score',
      'title': 'امتیاز مشارکت',
      'default_weight': 5.0,
    },
  ];

  Map<String, bool> _kpiEnabled = {};
  Map<String, TextEditingController> _kpiWeightControllers = {};

  bool _isActive = true;
  bool _isDefault = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  bool get _isEdit => widget.template != null;

  @override
  void initState() {
    super.initState();

    for (var kpi in _allKPIs) {
      final code = kpi['code'] as String;
      _kpiEnabled[code] = true;
      _kpiWeightControllers[code] = TextEditingController(
        text: (kpi['default_weight'] as double).toString(),
      );
    }

    if (_isEdit) {
      _titleController.text = widget.template!.title;
      _descriptionController.text = widget.template!.description ?? '';
      _isActive = widget.template!.isActive;
      _isDefault = widget.template!.isDefault;

      final kpiConfig = widget.template!.kpiConfig;
      final enabled = kpiConfig['enabled'] as Map? ?? {};
      final weights = kpiConfig['weights'] as Map? ?? {};

      for (var kpi in _allKPIs) {
        final code = kpi['code'] as String;
        _kpiEnabled[code] = enabled[code] ?? true;
        _kpiWeightControllers[code]?.text =
            (weights[code] ?? kpi['default_weight']).toString();
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    for (var controller in _kpiWeightControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final kpiConfig = {
      'enabled': _kpiEnabled,
      'weights': _kpiWeightControllers.map(
        (key, controller) =>
            MapEntry(key, double.tryParse(controller.text) ?? 1.0),
      ),
    };

    // ✅ حذف module از دیتا
    final data = {
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      'is_active': _isActive,
      'is_default': _isDefault,
      'kpi_config': kpiConfig,
    };

    try {
      final provider = Provider.of<SystemCoreProvider>(context, listen: false);
      bool success;

      if (_isEdit) {
        success = await provider.updateScoreTemplate(widget.template!.id, data);
      } else {
        success = await provider.createScoreTemplate(data);
      }

      if (!mounted) return;

      setState(() => _isSubmitting = false);

      if (success) {
        ToastService().showSuccessGlobal(
          _isEdit ? 'قالب با موفقیت ویرایش شد' : 'قالب با موفقیت ایجاد شد',
        );
        widget.onSuccess();
        if (mounted) Navigator.pop(context);
      } else {
        final error = provider.scoreTemplateError ?? 'خطا در ذخیره قالب';
        ToastService().showErrorGlobal(error);
        setState(() => _errorMessage = error);
      }
    } catch (e) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.toString();
      });
      ToastService().showErrorGlobal('خطا در ذخیره قالب: ${e.toString()}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: isDark ? Colors.grey[900] : Colors.white,
      child: Container(
        padding: const EdgeInsets.all(24),
        constraints: const BoxConstraints(maxWidth: 580, maxHeight: 700),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ===== Header =====
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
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
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _isEdit ? Icons.edit_rounded : Icons.add_rounded,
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
                            _isEdit ? 'ویرایش قالب' : 'افزودن قالب جدید',
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                          Text(
                            _isEdit
                                ? 'اطلاعات قالب را ویرایش کنید'
                                : 'اطلاعات قالب جدید را وارد کنید',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: AdminText.sectionHelp,
                              fontWeight: FontWeight.w500,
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

              // ===== فرم =====
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildField(
                        label: 'عنوان',
                        hint: 'عنوان قالب را وارد کنید',
                        controller: _titleController,
                        required: true,
                        validator: (v) {
                          if (v?.isEmpty ?? true) {
                            return 'لطفاً عنوان قالب را وارد کنید';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      _buildField(
                        label: 'توضیحات',
                        hint: 'توضیحات قالب (اختیاری)',
                        controller: _descriptionController,
                        maxLines: 2,
                        required: false,
                      ),
                      const SizedBox(height: 14),

                      // ✅ حذف ماژول - فقط تنظیمات KPI باقی می‌ماند
                      _buildKPISettings(),
                      const SizedBox(height: 14),

                      _buildStatusSwitch(),
                      const SizedBox(height: 8),

                      _buildDefaultSwitch(),

                      if (_errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Colors.red.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  color: Colors.red,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 13,
                                      color: Colors.red,
                                    ),
                                  ),
                                ),
                              ],
                            ),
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
                      onPressed: _isSubmitting
                          ? null
                          : () => Navigator.pop(context),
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
                      child: const Text('انصراف'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: Colors.white,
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
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(_isEdit ? 'ذخیره تغییرات' : 'ایجاد قالب'),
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

  Widget _buildField({
    required String label,
    required String hint,
    required TextEditingController controller,
    int maxLines = 1,
    bool required = false,
    String? Function(String?)? validator,
  }) {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: AdminText.sectionTitle,
                fontWeight: FontWeight.w800,
                color: palette.primary500,
              ),
            ),
            if (required)
              const Text(
                ' *',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Colors.red,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          textAlign: TextAlign.right,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 15,
            color: palette.onSurface,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              color: palette.onSurfaceVariant,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: palette.outline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: palette.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: palette.primary500, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: palette.error, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: palette.error, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            fillColor: palette.inputBackground,
            filled: true,
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildKPISettings() {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.primary500.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.primary500.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.trending_up_rounded,
                size: 18,
                color: palette.primary500,
              ),
              const SizedBox(width: 8),
              Text(
                'تنظیمات KPIها',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: palette.primary500,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '(فعال/غیرفعال و وزن)',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: AdminText.sectionHelp,
                  fontWeight: FontWeight.w500,
                  color: palette.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._allKPIs.map((kpi) {
            final code = kpi['code'] as String;
            final title = kpi['title'] as String;
            final isEnabled = _kpiEnabled[code] ?? true;
            final controller = _kpiWeightControllers[code]!;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _kpiEnabled[code] = !(_kpiEnabled[code] ?? true);
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 40,
                      height: 22,
                      decoration: BoxDecoration(
                        color: (_kpiEnabled[code] ?? true)
                            ? Colors.green
                            : Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: AnimatedAlign(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        alignment: (_kpiEnabled[code] ?? true)
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.all(2),
                          width: 18,
                          height: 18,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: isEnabled
                            ? palette.onSurface
                            : palette.onSurfaceVariant.withOpacity(0.5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      controller: controller,
                      enabled: isEnabled,
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        color: isEnabled
                            ? palette.onSurface
                            : palette.onSurfaceVariant.withOpacity(0.5),
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'وزن',
                        hintStyle: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                          color: palette.onSurfaceVariant,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: isEnabled
                                ? palette.outline
                                : palette.outline.withOpacity(0.3),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: isEnabled
                                ? palette.outline
                                : palette.outline.withOpacity(0.3),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: palette.primary500,
                            width: 2,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        fillColor: isEnabled
                            ? palette.inputBackground
                            : palette.inputBackground.withOpacity(0.5),
                        filled: true,
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return null;
                        }
                        final cleanValue = value.replaceAll(',', '.');
                        if (double.tryParse(cleanValue) == null) {
                          return 'عدد معتبر وارد کنید';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildStatusSwitch() {
    final palette = context.palette;

    return Row(
      children: [
        Text(
          'وضعیت:',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: palette.primary500,
          ),
        ),
        const SizedBox(width: 16),
        GestureDetector(
          onTap: () => setState(() => _isActive = !_isActive),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 50,
            height: 28,
            decoration: BoxDecoration(
              color: _isActive ? palette.success : palette.onSurfaceVariant,
              borderRadius: BorderRadius.circular(14),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              alignment: _isActive
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.all(3),
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 300),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: _isActive ? palette.success : palette.error,
          ),
          child: Text(_isActive ? 'فعال' : 'غیرفعال'),
        ),
      ],
    );
  }

  Widget _buildDefaultSwitch() {
    final palette = context.palette;

    return Row(
      children: [
        Text(
          'پیش‌گزیده:',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: palette.primary500,
          ),
        ),
        const SizedBox(width: 16),
        GestureDetector(
          onTap: () => setState(() => _isDefault = !_isDefault),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 50,
            height: 28,
            decoration: BoxDecoration(
              color: _isDefault ? Colors.amber : palette.onSurfaceVariant,
              borderRadius: BorderRadius.circular(14),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              alignment: _isDefault
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.all(3),
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 300),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: _isDefault ? Colors.amber : palette.error,
          ),
          child: Text(_isDefault ? 'بله' : 'خیر'),
        ),
      ],
    );
  }
}
