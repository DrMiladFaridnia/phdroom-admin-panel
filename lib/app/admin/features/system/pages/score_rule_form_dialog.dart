// lib/app/pages/system/widgets/score_rule_form_dialog.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:persian_number_utility/persian_number_utility.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/app/providers/system_core_provider.dart';
import 'package:smart_admin_app/app/models/system_core_models.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

class ScoreRuleFormDialog extends StatefulWidget {
  const ScoreRuleFormDialog({
    super.key,
    required this.templateId,
    required this.templateTitle,
    this.rule,
    required this.onSuccess,
  });

  final int templateId;
  final String templateTitle;
  final ScoreRuleModel? rule;
  final VoidCallback onSuccess;

  @override
  State<ScoreRuleFormDialog> createState() => _ScoreRuleFormDialogState();
}

class _ScoreRuleFormDialogState extends State<ScoreRuleFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _scoreController = TextEditingController();

  String? _selectedEvent;
  bool _isActive = true;
  bool _applyOnHistory = false; // ✅ اضافه شدن Apply On History
  bool _isSubmitting = false;

  // لیست رویدادها با نام فارسی
  final List<Map<String, String>> _events = [
    {'value': 'Role.created', 'label': 'ایجاد نقش'},
    {'value': 'Role.updated', 'label': 'ویرایش نقش'},
    {'value': 'Role.deleted', 'label': 'حذف نقش'},
    {'value': 'Menu.created', 'label': 'ایجاد منو'},
    {'value': 'Menu.updated', 'label': 'ویرایش منو'},
    {'value': 'Menu.deleted', 'label': 'حذف منو'},
    {'value': 'User.created', 'label': 'ایجاد کاربر'},
    {'value': 'User.updated', 'label': 'ویرایش کاربر'},
    {'value': 'User.deleted', 'label': 'حذف کاربر'},
    {'value': 'User.login', 'label': 'ورود کاربر'},
    {'value': 'User.logout', 'label': 'خروج کاربر'},
    {'value': 'CloudCenter.created', 'label': 'ایجاد مرکز'},
    {'value': 'CloudCenter.updated', 'label': 'ویرایش مرکز'},
    {'value': 'CloudRegion.created', 'label': 'ایجاد موسسه'},
    {'value': 'Post.created', 'label': 'ایجاد پست'},
    {'value': 'Post.updated', 'label': 'ویرایش پست'},
    {'value': 'Post.deleted', 'label': 'حذف پست'},
  ];

  bool get _isEdit => widget.rule != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _titleController.text = widget.rule!.title;
      _scoreController.text = widget.rule!.score.toString();
      _selectedEvent = widget.rule!.event;
      _isActive = widget.rule!.isActive;
      _applyOnHistory = widget.rule!.applyOnHistory; // ✅ مقداردهی
    } else {
      _selectedEvent = _events.first['value'];
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _scoreController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedEvent == null) {
      ToastService().showErrorGlobal('لطفاً رویداد را انتخاب کنید');
      return;
    }

    final scoreValue = _scoreController.text.trim().toEnglishDigit();
    if (scoreValue.isEmpty) {
      ToastService().showErrorGlobal('لطفاً امتیاز را وارد کنید');
      return;
    }
    final scoreNum = double.tryParse(scoreValue);
    if (scoreNum == null) {
      ToastService().showErrorGlobal('امتیاز باید یک عدد معتبر باشد');
      return;
    }

    setState(() => _isSubmitting = true);

    final data = {
      'title': _titleController.text.trim(),
      'event': _selectedEvent,
      'score': scoreNum.toString(),
      'is_active': _isActive,
      'apply_on_history': _applyOnHistory, // ✅ اضافه شدن
    };

    final provider = Provider.of<SystemCoreProvider>(context, listen: false);
    bool success;

    if (_isEdit) {
      success = await provider.updateScoreRule(widget.rule!.id, data);
    } else {
      success = await provider.createScoreRule(widget.templateId, data);
    }

    setState(() => _isSubmitting = false);

    if (success && mounted) {
      ToastService().showSuccessGlobal(
        _isEdit ? 'قانون با موفقیت ویرایش شد' : 'قانون با موفقیت ایجاد شد',
      );
      widget.onSuccess();
      Navigator.pop(context);
    } else if (mounted) {
      ToastService().showErrorGlobal(
        provider.scoreRuleError ?? 'خطا در ذخیره قانون',
      );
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
        constraints: const BoxConstraints(maxWidth: 480),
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
                            _isEdit ? 'ویرایش قانون' : 'افزودن قانون جدید',
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.3,
                              letterSpacing: 0,
                            ),
                          ),
                          Text(
                            _isEdit
                                ? 'اطلاعات قانون را ویرایش کنید'
                                : 'اطلاعات قانون جدید را وارد کنید',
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
              const SizedBox(height: 20),

              // ===== اطلاعات قالب =====
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: colorScheme.primary.withOpacity(0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.emoji_events_rounded,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'قالب: ${widget.templateTitle}',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ===== فرم =====
              _buildField(
                label: 'عنوان',
                hint: 'عنوان قانون را وارد کنید',
                controller: _titleController,
                required: true,
                validator: (v) {
                  if (v?.isEmpty ?? true) {
                    return 'لطفاً عنوان قانون را وارد کنید';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // ===== رویداد =====
              _buildEventDropdown(),
              const SizedBox(height: 14),

              _buildField(
                label: 'امتیاز',
                hint: 'مثال: 10 یا 5.5',
                controller: _scoreController,
                required: true,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v?.isEmpty ?? true) {
                    return 'لطفاً امتیاز را وارد کنید';
                  }
                  final cleanValue = v!.toEnglishDigit();
                  if (double.tryParse(cleanValue) == null) {
                    return 'امتیاز باید یک عدد معتبر باشد';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // ===== وضعیت =====
              _buildStatusSwitch(),

              // ✅ Apply On History
              _buildApplyOnHistorySwitch(),

              const SizedBox(height: 20),

              // ===== دکمه‌ها =====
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
                          : Text(_isEdit ? 'ذخیره تغییرات' : 'ایجاد قانون'),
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
    TextInputType? keyboardType,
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
                  fontSize: AdminText.sectionTitle,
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
          keyboardType: keyboardType,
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

  Widget _buildEventDropdown() {
    final palette = context.palette;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'رویداد',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: AdminText.sectionTitle,
                fontWeight: FontWeight.w800,
                color: palette.primary500,
              ),
            ),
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
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.outline),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton2<String>(
              isExpanded: true,
              value: _selectedEvent,
              hint: Text(
                '-- انتخاب رویداد --',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  color: palette.onSurfaceVariant,
                ),
              ),
              items: _events.map((event) {
                final isSelected = _selectedEvent == event['value'];
                return DropdownMenuItem<String>(
                  value: event['value'],
                  child: Text(
                    event['label']!,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.onSurface,
                    ),
                  ),
                );
              }).toList(),
              onChanged: (value) => setState(() => _selectedEvent = value),
              dropdownStyleData: DropdownStyleData(
                maxHeight: 250,
                padding: EdgeInsets.zero,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
              menuItemStyleData: const MenuItemStyleData(
                height: 44,
                padding: EdgeInsets.symmetric(horizontal: 14),
              ),
              buttonStyleData: const ButtonStyleData(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                height: 44,
              ),
              iconStyleData: IconStyleData(
                icon: Icon(
                  Icons.arrow_drop_down_rounded,
                  color: palette.onSurfaceVariant,
                  size: 24,
                ),
              ),
            ),
          ),
        ),
      ],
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

  // ✅ اضافه شدن Apply On History Switch
  Widget _buildApplyOnHistorySwitch() {
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Text(
            'اعمال بر روی تاریخچه:',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: palette.primary500,
            ),
          ),
          const SizedBox(width: 16),
          GestureDetector(
            onTap: () => setState(() => _applyOnHistory = !_applyOnHistory),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 50,
              height: 28,
              decoration: BoxDecoration(
                color: _applyOnHistory
                    ? Colors.orange
                    : palette.onSurfaceVariant,
                borderRadius: BorderRadius.circular(14),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                alignment: _applyOnHistory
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
              color: _applyOnHistory ? Colors.orange : palette.error,
            ),
            child: Text(_applyOnHistory ? 'فعال' : 'غیرفعال'),
          ),
        ],
      ),
    );
  }
}
