// lib/app/pages/course/course_category_management_dialog.dart
//
// «مدیریت دسته‌بندی‌های دوره» — درخت تا ۳ سطح با CRUD کامل
// ✅ متصل به API بک‌اند (/course/course-categories/)
// ✅ سقف عمق (۳ سطح) هم در فرانت (UX) و هم در بک‌اند (مرجع) اعمال می‌شود
//
// ✅ ساختار استاندارد:
//   • دسکتاپ (≥1100px): KitModal روی dialog_kit
//   • موبایل: MobileDialogSheet با showMobileDialog از همان صفحه

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/blog/models/blog_category_icon.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

/// سقف عمق دسته‌بندی — مطابق CourseCategory.MAX_DEPTH در بک‌اند
const int _kMaxCategoryDepth = 3;

// ============================================================
// 📂 گره درخت دسته‌بندی
// ============================================================

class _CatNode {
  _CatNode({
    required this.category,
    this.children = const <_CatNode>[],
    this.depth = 1,
  });

  final CourseCategory category;
  final List<_CatNode> children;
  final int depth;

  int get id => category.id;
  String get name => category.title;
  IconData get icon => BlogCategoryIcon.resolve(category.icon);
  bool get hasChildren => children.isNotEmpty;
  bool get canHaveChildren => depth < _kMaxCategoryDepth;
}

List<_CatNode> _dropNode(List<_CatNode> nodes, int id) {
  final next = <_CatNode>[];
  for (final node in nodes) {
    if (node.id == id) continue;
    next.add(
      _CatNode(
        category: node.category,
        depth: node.depth,
        children: _dropNode(node.children, id),
      ),
    );
  }
  return next;
}

// ============================================================
// 🚀 نمایش دیالوگ
// ============================================================

Future<void> showCourseCategoryManagementDialog(BuildContext context) {
  final isDesktop = DialogKit.isDesktopShell(context);
  final busy = ValueNotifier<bool>(false);
  final showForm = ValueNotifier<bool>(false);
  final key = GlobalKey<_CategoryManagerState>();
  return showAdminDialog<void>(
    context,
    title: isDesktop ? 'مدیریت دسته‌بندی‌های دوره' : 'دسته‌بندی‌های دوره',
    subtitle: 'ساختار درختی دسته‌بندی‌ها را تنظیم کنید',
    icon: Icons.folder_rounded,
    width: 790,
    height: 660,
    body: _CategoryManager(key: key, busy: busy, showForm: showForm),
    actions: [
      // «انصراف» فقط وقتی فرم باز است — هدر/فوتر از شل می‌آید
      ValueListenableBuilder<bool>(
        valueListenable: showForm,
        builder: (ctx, v, _) => v
            ? KitSecondaryButton(
                label: 'انصراف',
                onPressed: () => key.currentState?.closeForm(),
              )
            : const SizedBox.shrink(),
      ),
      const SizedBox(width: 10),
      ValueListenableBuilder<bool>(
        valueListenable: showForm,
        builder: (ctx, v, _) => AdminPrimaryButton(
          busy: busy,
          label: v ? 'ذخیره' : 'افزودن دسته‌بندی',
          icon: v ? Icons.check_rounded : Icons.add_rounded,
          onPressed: v
              ? () => key.currentState?.save()
              : () => key.currentState?.startCreate(),
        ),
      ),
    ],
  );
}

class _CategoryManager extends StatefulWidget {
  const _CategoryManager({super.key, required this.busy, required this.showForm});

  /// همان ValueNotifier شل — دکمهٔ اصلی حالت loading را از این می‌خواند.
  final ValueNotifier<bool> busy;

  /// وضعیت باز/بسته بودن فرم — هدر/فوتر و بدنه همگی از این می‌خوانند.
  final ValueNotifier<bool> showForm;

  @override
  State<_CategoryManager> createState() => _CategoryManagerState();
}

class _CategoryManagerState extends State<_CategoryManager> {
  final CourseService _service = CourseService();

  List<_CatNode> _roots = [];
  final Set<int> _expanded = <int>{};
  _CatNode? _selectedNode;

  bool _loading = true;
  bool get _saving => widget.busy.value;
  set _saving(bool v) => widget.busy.value = v;
  bool get _showForm => widget.showForm.value;
  set _showForm(bool v) => widget.showForm.value = v;
  bool _editing = false;
  bool _nameError = false;
  int? _editId;
  int? _parentValue; // null = بدون والد
  String? _selectedIcon;

  final TextEditingController _nameCtrl = TextEditingController();

  bool get _mobile => !DialogKit.isDesktopShell(context);

  /// اسکوپ center/region که بک‌اند روی همه endpointها الزام می‌کند
  CenterProvider get _center => Provider.of<CenterProvider>(
        context,
        listen: false,
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadCategories();
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  // ── بارگذاری ────────────────────────────────────────────────

  Future<void> _loadCategories() async {
    setState(() => _loading = true);
    final result = await _service.getAllCategories(
      centerId: _center.centerId,
      regionId: _center.regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      final cats = (result['data'] as List? ?? const []).cast<CourseCategory>();
      setState(() {
        _roots = _buildTree(cats);
        _loading = false;
        void expandAll(_CatNode node) {
          if (node.hasChildren) {
            _expanded.add(node.id);
            for (final child in node.children) {
              expandAll(child);
            }
          }
        }
        for (final root in _roots) {
          expandAll(root);
        }
      });
    } else {
      setState(() => _loading = false);
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در دریافت دسته‌بندی‌ها',
      );
    }
  }

  List<_CatNode> _buildTree(List<CourseCategory> cats) {
    final byParent = <int, List<CourseCategory>>{};
    final roots = <CourseCategory>[];
    for (final c in cats) {
      final p = c.parent;
      if (p == null) {
        roots.add(c);
      } else {
        (byParent[p] ??= <CourseCategory>[]).add(c);
      }
    }
    _CatNode build(CourseCategory c, int depth) => _CatNode(
          category: c,
          depth: depth,
          children: [
            for (final child in byParent[c.id] ?? const <CourseCategory>[])
              build(child, depth + 1),
          ],
        );
    return [for (final root in roots) build(root, 1)];
  }

  _CatNode? _findNodeById(int id) {
    _CatNode? walk(_CatNode node) {
      if (node.id == id) return node;
      for (final child in node.children) {
        final hit = walk(child);
        if (hit != null) return hit;
      }
      return null;
    }
    for (final root in _roots) {
      final hit = walk(root);
      if (hit != null) return hit;
    }
    return null;
  }

  _CatNode? _findParentOf(int childId) {
    _CatNode? walk(_CatNode node) {
      for (final child in node.children) {
        if (child.id == childId) return node;
        final deeper = walk(child);
        if (deeper != null) return deeper;
      }
      return null;
    }
    for (final root in _roots) {
      final hit = walk(root);
      if (hit != null) return hit;
    }
    return null;
  }

  Set<int> _subtreeIds(_CatNode node) {
    final ids = <int>{node.id};
    for (final child in node.children) {
      ids.addAll(_subtreeIds(child));
    }
    return ids;
  }

  int _heightOf(_CatNode node) {
    var h = 1;
    for (final child in node.children) {
      h = math.max(h, 1 + _heightOf(child));
    }
    return h;
  }

  void _snack(String message) => ToastService().showSuccessGlobal(message);

  // ── فرم ─────────────────────────────────────────────────────

  void _resetForm() {
    _nameCtrl.clear();
    _parentValue = null;
    _selectedIcon = null;
    _nameError = false;
    _editing = false;
    _editId = null;
    _selectedNode = null;
  }

  void startCreate() {
    setState(() {
      _resetForm();
      _showForm = true;
    });
  }

  void _selectNode(_CatNode node) {
    final parent = _findParentOf(node.id);
    setState(() {
      _selectedNode = node;
      _editing = true;
      _editId = node.id;
      _nameError = false;
      _nameCtrl.text = node.name;
      _parentValue = parent?.id;
      _selectedIcon = node.category.icon;
      _showForm = true;
    });
  }

  void _startAddSubcategory(_CatNode parent) {
    setState(() {
      _resetForm();
      _parentValue = parent.id;
      _expanded.add(parent.id);
      _showForm = true;
    });
  }

  void closeForm() {
    setState(() {
      _resetForm();
      _showForm = false;
    });
  }

  void _toggleExpand(int id) {
    setState(() {
      if (_expanded.contains(id)) {
        _expanded.remove(id);
      } else {
        _expanded.add(id);
      }
    });
  }

  Future<void> _deleteNode(_CatNode node) async {
    final confirmed = await DialogService().confirmDelete(
      context: context,
      title: 'حذف دسته‌بندی',
      message:
          'آیا از حذف دسته‌بندی «${node.name}» مطمئن هستید؟ این عملیات قابل بازگشت نیست.',
    );
    if (confirmed != true || !mounted || _saving) return;

    setState(() => _saving = true);
    final result = await _service.deleteCategory(
      node.id,
      centerId: _center.centerId,
      regionId: _center.regionId,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (result['success'] == true) {
      _snack('دسته‌بندی «${node.name}» حذف شد');
      if (_selectedNode?.id == node.id) closeForm();
      setState(() => _roots = _dropNode(_roots, node.id));
      await _loadCategories();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در حذف دسته‌بندی',
      );
    }
  }

  Future<void> save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = true);
      return;
    }
    if (_saving) return;

    if (_editing && _editId != null && _parentValue == _editId) {
      setState(() => _nameError = true);
      ToastService().showErrorGlobal('دسته نمی‌تواند والد خودش باشد.');
      return;
    }

    // ── سقف عمق ۳ سطح (UX؛ بک‌اند مرجع نهایی است) ──
    final parentNode =
        _parentValue == null ? null : _findNodeById(_parentValue!);
    if (_parentValue != null && parentNode == null) {
      ToastService().showErrorGlobal('دستهٔ والد انتخابی نامعتبر است.');
      return;
    }
    final newDepth = parentNode == null ? 1 : parentNode.depth + 1;
    final editNode =
        _editing && _editId != null ? _findNodeById(_editId!) : null;
    final subtreeHeight = editNode == null ? 1 : _heightOf(editNode);
    if (newDepth + subtreeHeight - 1 > _kMaxCategoryDepth) {
      ToastService().showErrorGlobal(
        'حداکثر ۳ سطح دسته‌بندی مجاز است (مثال: ورزش ← فوتبال ← بارسلونا).',
      );
      return;
    }

    setState(() {
      _saving = true;
      _nameError = false;
    });

    final Map<String, dynamic> result;
    if (_editing && _editId != null) {
      result = await _service.updateCategory(
        id: _editId!,
        title: name,
        parent: _parentValue,
        icon: _selectedIcon ?? '',
        centerId: _center.centerId,
        regionId: _center.regionId,
      );
    } else {
      result = await _service.createCategory(
        title: name,
        parent: _parentValue,
        icon: _selectedIcon,
        centerId: _center.centerId,
        regionId: _center.regionId,
      );
    }

    if (!mounted) return;
    setState(() => _saving = false);

    if (result['success'] == true) {
      _snack(
        _editing
            ? 'دسته‌بندی «$name» به‌روزرسانی شد'
            : 'دسته‌بندی «$name» ذخیره شد',
      );
      closeForm();
      await _loadCategories();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در ذخیره دسته‌بندی',
      );
    }
  }

  List<int?> get _parentOptions {
    final options = <int?>[null];
    final excluded = (_editing && _editId != null && _findNodeById(_editId!) != null)
        ? _subtreeIds(_findNodeById(_editId!)!)
        : const <int>{};
    void walk(_CatNode node) {
      // فقط نودهای سطح ۱ و ۲ می‌توانند والد باشند (سقف ۳ سطح)
      if (node.canHaveChildren && !excluded.contains(node.id)) {
        options.add(node.id);
      }
      for (final child in node.children) {
        walk(child);
      }
    }
    for (final root in _roots) {
      walk(root);
    }
    return options;
  }

  String _parentLabel(int? id) {
    if (id == null) return 'بدون دسته والد';
    final node = _findNodeById(id);
    if (node == null) return 'بدون دسته والد';
    final parent = _findParentOf(id);
    return parent == null ? node.name : '${node.name} (${parent.name})';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return _mobile ? _buildMobile() : _buildDesktop();
  }

  // ── دسکتاپ: فرم (راست) | درخت (چپ) — هدر/فوتر از شل showAdminDialog ──

  Widget _buildDesktop() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_showForm) ...[
          SizedBox(width: 300, child: _desktopForm()),
          const VerticalDivider(width: 1),
        ],
        Expanded(child: _desktopTree()),
      ],
    );
  }

  Widget _desktopForm() {
    final palette = context.palette;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(DialogKit.bodyPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KitFieldLabel('نام دسته‌بندی', required: true),
          const SizedBox(height: 8),
          SizedBox(
            height: DialogKit.inputHeightSm,
            child: TextField(
              controller: _nameCtrl,
              textAlignVertical: TextAlignVertical.center,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: palette.onSurface,
              ),
              onChanged: (_) {
                if (_nameError) setState(() => _nameError = false);
              },
              decoration: kitInputDecoration(
                context,
                hintText: 'مثال: برنامه‌نویسی',
              ),
            ),
          ),
          if (_nameError)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'نام دسته‌بندی الزامی است.',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: palette.error,
                ),
              ),
            ),
          const SizedBox(height: DialogKit.gap),
          const KitFieldLabel('دسته بالادستی'),
          _ParentPickerField(
            value: _parentValue,
            options: _parentOptions,
            labelFor: _parentLabel,
            onChanged: (v) => setState(() => _parentValue = v),
          ),
          const SizedBox(height: DialogKit.gap),
          const KitFieldLabel('آیکون دسته‌بندی'),
          _IconPickerBox(
            selected: _selectedIcon,
            onSelected: (name) => setState(
              () => _selectedIcon = _selectedIcon == name ? null : name,
            ),
          ),
        ],
      ),
    );
  }

  // ── درخت دسته‌بندی — استایل نمایش دقیقاً مطابق دیالوگ اخبار ──

  Widget _desktopTree() {
    if (_roots.isEmpty) {
      return Center(
        child: Text(
          'دسته‌بندی ثبت نشده است',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 13,
            color: context.palette.onSurfaceVariant,
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(DialogKit.bodyPadding),
      children: [
        for (final root in _roots) _desktopRootNode(root),
      ],
    );
  }

  Widget _desktopRootNode(_CatNode node) {
    final palette = context.palette;
    final selected = _selectedNode?.id == node.id;
    final expanded = _expanded.contains(node.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: selected ? palette.primary50 : palette.surfaceContainerLow,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => _selectNode(node),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: selected
                      ? palette.primaryOutline
                      : palette.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
              child: Row(
                children: [
                  // آیکون رنگی دسته — سمت راست
                  Container(
                    width: 34,
                    height: 34,
                    decoration:
                        BoxDecoration(color: palette.primary50, shape: BoxShape.circle),
                    child: Icon(node.icon, size: 17, color: palette.primary500),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            node.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? palette.primary500
                                  : palette.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _CountChip(count: node.children.length),
                        const SizedBox(width: 4),
                        if (node.hasChildren && node.canHaveChildren)
                          GestureDetector(
                            onTap: () => _toggleExpand(node.id),
                            child: AnimatedRotation(
                              turns: expanded ? 0 : 0.25,
                              duration: const Duration(milliseconds: 180),
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 18,
                                color: palette.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: _NodeMenuButton(
                      onEdit: () => _selectNode(node),
                      onAddSub: node.canHaveChildren
                          ? () => _startAddSubcategory(node)
                          : null,
                      onDelete: () => _deleteNode(node),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: expanded && node.hasChildren
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < node.children.length; i++)
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // خط عمودی + اتصال افقی به هر زیرمجموعه
                            SizedBox(
                              width: 18,
                              child: CustomPaint(
                                painter: _TreeElbowPainter(
                                  isLast: i == node.children.length - 1,
                                  color: palette.outlineVariant,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _desktopChildNode(node.children[i]),
                            ),
                          ],
                        ),
                      ),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _desktopChildNode(_CatNode child) {
    final palette = context.palette;
    final selected = _selectedNode?.id == child.id;
    final expanded = _expanded.contains(child.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 42,
          margin: const EdgeInsetsDirectional.only(bottom: 6),
          child: Material(
            color: selected ? palette.primary50 : palette.cardBackground,
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => _selectNode(child),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: selected
                        ? palette.primaryOutline
                        : palette.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(child.icon, size: 17, color: palette.primary500),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        child.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: selected
                              ? palette.primary500
                              : palette.onSurface,
                        ),
                      ),
                    ),
                    if (child.hasChildren && child.canHaveChildren)
                      GestureDetector(
                        onTap: () => _toggleExpand(child.id),
                        child: AnimatedRotation(
                          turns: expanded ? 0 : 0.25,
                          duration: const Duration(milliseconds: 180),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: palette.onSurfaceVariant,
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: _NodeMenuButton(
                        onEdit: () => _selectNode(child),
                        onAddSub: child.canHaveChildren
                            ? () => _startAddSubcategory(child)
                            : null,
                        onDelete: () => _deleteNode(child),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: expanded && child.hasChildren && child.canHaveChildren
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < child.children.length; i++)
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: 18,
                              child: CustomPaint(
                                painter: _TreeElbowPainter(
                                  isLast: i == child.children.length - 1,
                                  color: palette.outlineVariant,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _desktopChildNode(child.children[i]),
                            ),
                          ],
                        ),
                      ),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  // ── موبایل: فرم + درخت (اسکرول عمودی) — هدر/فوتر از شل showAdminDialog ──

  Widget _buildMobile() {
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: MDialogs.pageGap,
        vertical: 4,
      ),
      children: [
        if (_showForm) ...[
          _mobileForm(),
          const SizedBox(height: MDialogs.sectionGap),
          const Divider(height: 1, color: MDialogs.borderSoft),
          const SizedBox(height: MDialogs.sectionGap),
        ],
        _mobileTree(),
        const SizedBox(height: MDialogs.blockGap),
      ],
    );
  }

  Widget _mobileForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MDialogTextField(
          controller: _nameCtrl,
          label: 'نام دسته‌بندی',
          required: true,
          hint: 'مثال: برنامه‌نویسی',
          errorText: _nameError ? 'نام دسته‌بندی الزامی است.' : null,
        ),
        const SizedBox(height: MDialogs.innerGap),
        MDialogFieldLabel(text: 'دسته بالادستی'),
        MDialogOptionChips(
          options: [
            for (final option in _parentOptions)
              (
                option?.toString() ?? 'none',
                _parentLabel(option),
              ),
          ],
          value: _parentOptions.contains(_parentValue)
              ? (_parentValue?.toString() ?? 'none')
              : 'none',
          onChanged: (v) => setState(() => _parentValue = int.tryParse(v)),
        ),
        const SizedBox(height: MDialogs.innerGap),
        const MDialogFieldLabel(text: 'آیکون دسته‌بندی'),
        _MobileIconPicker(
          selected: _selectedIcon,
          onSelected: (name) => setState(
            () => _selectedIcon = _selectedIcon == name ? null : name,
          ),
        ),
      ],
    );
  }

  Widget _mobileTree() {
    if (_roots.isEmpty) {
      return const MDialogAlert(text: 'دسته‌بندی ثبت نشده است.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final root in _roots) _mobileRootNode(root),
      ],
    );
  }

  Widget _mobileRootNode(_CatNode node) {
    final selected = _selectedNode?.id == node.id;
    final expanded = _expanded.contains(node.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: selected ? MDialogs.lightBlue : MDialogs.sheetBg,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => _selectNode(node),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: selected ? MDialogs.blue : MDialogs.border,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: MDialogs.lightBlue,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(node.icon, size: 17, color: MDialogs.blue),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            node.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MDialogs.text(
                              14,
                              FontWeight.w600,
                              selected ? MDialogs.blue : MDialogs.navy,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        MDialogPill(
                          text: node.children.isNotEmpty
                              ? '${DialogKit.fa(node.children.length)} زیرمجموعه'
                              : '—',
                          background: MDialogs.closeBg,
                          color: MDialogs.secondary,
                          fontSize: 11,
                        ),
                        const SizedBox(width: 4),
                        if (node.hasChildren && node.canHaveChildren)
                          GestureDetector(
                            onTap: () => _toggleExpand(node.id),
                            child: AnimatedRotation(
                              turns: expanded ? 0 : 0.25,
                              duration: const Duration(milliseconds: 180),
                              child: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 18,
                                color: MDialogs.secondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (node.canHaveChildren)
                    IconButton(
                      onPressed: () => _startAddSubcategory(node),
                      tooltip: 'افزودن زیرمجموعه',
                      splashRadius: 17,
                      icon: const Icon(
                        Icons.playlist_add_rounded,
                        size: 18,
                        color: MDialogs.blue,
                      ),
                    ),
                  IconButton(
                    onPressed: () => _deleteNode(node),
                    tooltip: 'حذف',
                    splashRadius: 17,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: MDialogs.red,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: expanded && node.hasChildren
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < node.children.length; i++)
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: 18,
                              child: CustomPaint(
                                painter: _TreeElbowPainter(
                                  isLast: i == node.children.length - 1,
                                  color: MDialogs.border,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _mobileChildNode(node.children[i]),
                            ),
                          ],
                        ),
                      ),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _mobileChildNode(_CatNode child) {
    final selected = _selectedNode?.id == child.id;
    final expanded = _expanded.contains(child.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 42,
          margin: const EdgeInsetsDirectional.only(bottom: 6),
          child: Material(
            color: selected ? MDialogs.lightBlue : MDialogs.sheetBg,
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => _selectNode(child),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: selected ? MDialogs.blue : MDialogs.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(child.icon, size: 17, color: MDialogs.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        child.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MDialogs.text(
                          13,
                          FontWeight.w500,
                          selected ? MDialogs.blue : MDialogs.navy,
                        ),
                      ),
                    ),
                    if (child.hasChildren && child.canHaveChildren)
                      GestureDetector(
                        onTap: () => _toggleExpand(child.id),
                        child: AnimatedRotation(
                          turns: expanded ? 0 : 0.25,
                          duration: const Duration(milliseconds: 180),
                          child: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: MDialogs.secondary,
                          ),
                        ),
                      ),
                    const SizedBox(width: 4),
                    if (child.canHaveChildren)
                      IconButton(
                        onPressed: () => _startAddSubcategory(child),
                        tooltip: 'افزودن زیرمجموعه',
                        splashRadius: 16,
                        icon: const Icon(
                          Icons.playlist_add_rounded,
                          size: 17,
                          color: MDialogs.blue,
                        ),
                      ),
                    IconButton(
                      onPressed: () => _deleteNode(child),
                      tooltip: 'حذف',
                      splashRadius: 16,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 17,
                        color: MDialogs.red,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: expanded && child.hasChildren && child.canHaveChildren
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < child.children.length; i++)
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: 18,
                              child: CustomPaint(
                                painter: _TreeElbowPainter(
                                  isLast: i == child.children.length - 1,
                                  color: MDialogs.border,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _mobileChildNode(child.children[i]),
                            ),
                          ],
                        ),
                      ),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

// ============================================================
// 🖥 اجزای دسکتاپ
// ============================================================

class _ParentPickerField extends StatelessWidget {
  const _ParentPickerField({
    required this.value,
    required this.options,
    required this.labelFor,
    required this.onChanged,
  });

  final int? value;
  final List<int?> options;
  final String Function(int?) labelFor;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return PopupMenuButton<int?>(
      color: palette.dialogBackground,
      position: PopupMenuPosition.under,
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final option in options)
          PopupMenuItem<int?>(
            value: option,
            child: Text(
              labelFor(option),
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: option == null
                    ? palette.onSurfaceVariant
                    : palette.onSurface,
              ),
            ),
          ),
      ],
      child: Container(
        height: DialogKit.inputHeightSm,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          border: Border.all(color: DialogKit.inputBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                labelFor(options.contains(value) ? value : null),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                  color: value == null
                      ? palette.onSurfaceVariant
                      : palette.onSurface,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: palette.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _IconPickerBox extends StatelessWidget {
  const _IconPickerBox({required this.selected, required this.onSelected});

  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final choices = BlogCategoryIcon.choices;
    return Container(
      height: 120,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: DialogKit.inputBorder),
      ),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 8,
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
        ),
        itemCount: choices.length,
        itemBuilder: (context, index) {
          final (name, icon) = choices[index];
          final isSelected = selected == name;
          return Tooltip(
            message: name,
            waitDuration: const Duration(milliseconds: 400),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => onSelected(name),
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected ? palette.primary50 : palette.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isSelected ? palette.primary500 : palette.outlineVariant,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: isSelected
                      ? palette.primary500
                      : palette.onSurfaceVariant,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NodeMenuButton extends StatelessWidget {
  const _NodeMenuButton({
    required this.onEdit,
    required this.onDelete,
    this.onAddSub,
  });

  final VoidCallback onEdit;
  final VoidCallback? onAddSub;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return PopupMenuButton<String>(
      tooltip: '',
      color: palette.dialogBackground,
      position: PopupMenuPosition.under,
      constraints: const BoxConstraints(minWidth: 170),
      onSelected: (value) {
        switch (value) {
          case 'edit':
            onEdit();
          case 'sub':
            onAddSub?.call();
          case 'delete':
            onDelete();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'edit',
          height: 38,
          child: Row(
            children: [
              Icon(
                Icons.edit_outlined,
                size: 16,
                color: palette.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(
                'ویرایش',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: palette.onSurface,
                ),
              ),
            ],
          ),
        ),
        if (onAddSub != null)
          PopupMenuItem<String>(
            value: 'sub',
            height: 38,
            child: Row(
              children: [
                Icon(
                  Icons.playlist_add_rounded,
                  size: 16,
                  color: palette.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  'افزودن زیرمجموعه',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12.5,
                    color: palette.onSurface,
                  ),
                ),
              ],
            ),
          ),
        PopupMenuItem<String>(
          value: 'delete',
          height: 38,
          child: Row(
            children: [
              Icon(Icons.delete_outline_rounded, size: 16, color: palette.error),
              const SizedBox(width: 8),
              Text(
                'حذف',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: palette.error,
                ),
              ),
            ],
          ),
        ),
      ],
      child: SizedBox(
        width: 28,
        height: 28,
        child: Icon(
          Icons.more_vert_rounded,
          size: 15,
          color: palette.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.outlineVariant),
      ),
      child: Text(
        count > 0 ? '${DialogKit.fa(count)} زیرمجموعه' : '—',
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: palette.onSurfaceVariant,
        ),
      ),
    );
  }
}

// ============================================================
// 📱 انتخابگر آیکون — نسخه موبایل
// ============================================================

class _MobileIconPicker extends StatelessWidget {
  const _MobileIconPicker({required this.selected, required this.onSelected});

  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final choices = BlogCategoryIcon.choices;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: MDialogs.sheetBg,
        borderRadius: BorderRadius.circular(MDialogs.boxRadius),
        border: Border.all(color: MDialogs.border),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (name, icon) in choices)
            GestureDetector(
              onTap: () => onSelected(name),
              child: MDialogIconSquare(
                icon: icon,
                background: selected == name
                    ? context.accentContainer
                     : MDialogs.closeBg,
                 color: selected == name ? context.primary : MDialogs.secondary,
                 size: 38,
                 iconSize: 18,
                 radius: MDialogs.boxRadius,
               ),
             ),
         ],
       ),
     );
   }
 }

// ============================================================
// 🌲 خط اتصال درخت (آکولاد) — مطابق دیالوگ دسته‌بندی اخبار
// ============================================================

class _TreeElbowPainter extends CustomPainter {
  const _TreeElbowPainter({required this.isLast, required this.color});

  final bool isLast;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // در RTL ریل عمودی کنار راست ناحیه اتصال است و خط افقی از ریل
    // به سمت چپ (لبه شروع ردیف فرزند) امتداد می‌یابد.
    final double railX = size.width - 6;
    final double elbowY = 21; // وسط ردیف فرزند (ارتفاع ۴۲)
    final double endY = isLast ? elbowY : size.height;

    canvas.drawLine(Offset(railX, 0), Offset(railX, endY), paint);
    canvas.drawLine(Offset(railX, elbowY), Offset(0, elbowY), paint);
  }

  @override
  bool shouldRepaint(covariant _TreeElbowPainter oldDelegate) =>
      oldDelegate.isLast != isLast || oldDelegate.color != color;
}
