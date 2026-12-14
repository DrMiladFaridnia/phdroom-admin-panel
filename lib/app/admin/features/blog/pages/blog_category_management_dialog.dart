// lib/app/pages/blog/blog_category_management_dialog.dart
//
// «مدیریت دسته‌بندی‌ها» — دیالوگ ادمین روی شل مشترک (showAdminDialog):
//   • دسکتاپ (≥1100px): KitModal — هدر/فوتر از شل؛ بدنه = فرم | درخت
//   • موبایل: Bottom Sheet کیت موبایل — همان شل، هدر/فوتر خودکار
// ✅ متصل به API بک‌اند (/api/blog/categories/) با CRUD کامل
// ✅ پشتیبانی انتخاب آیکون برای هر دسته (فیلد icon بک‌اند)
//
// قانون: هیچ دیالوگ ادمینی هدر/فوتر/دکمهٔ اختصاصی خارج از شل نمی‌سازد.

import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static_content.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/blog/models/blog_category_icon.dart';
import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

// ============================================================
// 📂 گره درخت دسته‌بندی
// ============================================================

enum _NodeKind { blue, green, purple, orange }

(Color, Color) _kindColors(BuildContext c, _NodeKind kind) => switch (kind) {
      _NodeKind.blue => (c.primary500, c.primary50),
      _NodeKind.green => (c.success, c.successContainer),
      _NodeKind.purple => (c.purpleColor, c.purpleContainer),
      _NodeKind.orange => (c.orangeColor, c.orangeContainer),
    };

class _CatNode {
  _CatNode({
    required this.category,
    required this.kind,
    this.children = const <_CatNode>[],
  });

  final BlogCategory category;
  final _NodeKind kind;
  final List<_CatNode> children;

  int get id => category.id;
  String get name => category.title;
  IconData get icon => BlogCategoryIcon.resolve(category.icon);
  bool get hasChildren => children.isNotEmpty;
}

_NodeKind _kindForIndex(int i) =>
    _NodeKind.values[i % _NodeKind.values.length];

// ============================================================
// 🚀 نمایش دیالوگ — شل مشترک همهٔ دیالوگ‌های ادمین
// ============================================================

Future<void> showBlogCategoryManagementDialog(BuildContext context) {
  final busy = ValueNotifier<bool>(false);
  final showForm = ValueNotifier<bool>(false);
  final key = GlobalKey<_CategoryManagerState>();
  return showAdminDialog<void>(
    context,
    title: 'مدیریت دسته‌بندی‌ها',
    subtitle: 'ساختار درختی دسته‌بندی‌ها را تنظیم کنید',
    icon: Icons.folder_rounded,
    width: 790,
    height: 660,
    expandSheet: true,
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
  final BlogService _service = BlogService();

  List<_CatNode> _roots = [];
  final Set<int> _expanded = <int>{};
  _CatNode? _selectedNode;

  bool _loading = true;
  bool get _saving => widget.busy.value;
  bool get _showForm => widget.showForm.value;

  bool _nameError = false;
  bool _editing = false;
  int? _editId;
  int? _parentValue; // null = بدون والد
  String? _selectedIcon;

  final TextEditingController _nameCtrl = TextEditingController();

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
    final result = await _service.getAllCategories();
    if (!mounted) return;
    if (result['success'] == true) {
      final cats = (result['data'] as List? ?? const []).cast<BlogCategory>();
      setState(() {
        _roots = _buildTree(cats);
        _loading = false;
        // باز نگه داشتن گره‌های دارای فرزند
        for (final root in _roots) {
          if (root.hasChildren) _expanded.add(root.id);
        }
      });
    } else {
      setState(() => _loading = false);
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در دریافت دسته‌بندی‌ها',
      );
    }
  }

  bool _isStaticCategory(BlogCategory cat) {
    if (cat.title == StaticContentCategories.root) return true;
    if (cat.parentTitle == StaticContentCategories.root) return true;
    return false;
  }

  List<_CatNode> _buildTree(List<BlogCategory> cats) {
    // درخت «محتوای ثابت» اینجا نشان داده نمی‌شود (جای جدا برای محتوای ثابت).
    final visible = cats.where((c) => !_isStaticCategory(c)).toList();
    final roots =
        visible.where((c) => c.parent == null).toList(growable: false);
    return [
      for (var i = 0; i < roots.length; i++)
        _CatNode(
          category: roots[i],
          kind: _kindForIndex(i),
          children: [
            for (final child in visible.where((c) => c.parent == roots[i].id))
              _CatNode(category: child, kind: _kindForIndex(i)),
          ],
        ),
    ];
  }

  _CatNode? _findNodeById(int id) {
    for (final root in _roots) {
      if (root.id == id) return root;
      for (final child in root.children) {
        if (child.id == id) return child;
      }
    }
    return null;
  }

  _CatNode? _findParentOf(int childId) {
    for (final root in _roots) {
      if (root.children.any((c) => c.id == childId)) return root;
    }
    return null;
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
    });
    widget.showForm.value = true;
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
    });
    widget.showForm.value = true;
  }

  void _startAddSubcategory(_CatNode parent) {
    setState(() {
      _resetForm();
      _parentValue = parent.id;
      _expanded.add(parent.id);
    });
    widget.showForm.value = true;
  }

  void closeForm() {
    setState(() {
      _resetForm();
    });
    widget.showForm.value = false;
  }

  Future<void> _deleteNode(_CatNode node) async {
    // گارد محلی: دستهٔ دارای خبر حذف نمی‌شود (بک‌اند هم تأیید می‌کند)
    if (node.category.postCount > 0) {
      ToastService().showErrorGlobal(
        'این دسته‌بندی ${node.category.postCount} خبر دارد و قابل حذف نیست؛ '
        'ابتدا خبرهای آن را جابه‌جا یا حذف کنید.',
      );
      return;
    }
    final confirmed = await DialogService().confirmDelete(
      context: context,
      title: 'حذف دسته‌بندی',
      message:
          'آیا از حذف دسته‌بندی «${node.name}» مطمئن هستید؟ این عملیات قابل بازگشت نیست.',
    );
    if (confirmed != true || !mounted || _saving) return;

    widget.busy.value = true;
    final result = await _service.deleteCategory(node.id);
    if (!mounted) return;
    widget.busy.value = false;

    if (result['success'] == true) {
      _snack('دسته‌بندی «${node.name}» حذف شد');
      if (_selectedNode?.id == node.id) closeForm();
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

    // جلوگیری از انتخاب خودِ رکورد به‌عنوان والد
    if (_editing && _editId != null && _parentValue == _editId) {
      setState(() => _nameError = true);
      ToastService().showErrorGlobal('دسته نمی‌تواند والد خودش باشد.');
      return;
    }

    setState(() => _nameError = false);
    widget.busy.value = true;

    final Map<String, dynamic> result;
    if (_editing && _editId != null) {
      result = await _service.updateCategory(
        id: _editId!,
        title: name,
        parent: _parentValue,
        icon: _selectedIcon ?? '',
      );
    } else {
      result = await _service.createCategory(
        title: name,
        parent: _parentValue,
        icon: _selectedIcon,
      );
    }

    if (!mounted) return;
    widget.busy.value = false;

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

  // ── UI ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return DialogKit.isDesktopShell(context) ? _desktopBody() : _mobileBody();
  }

  // ── دسکتاپ: فرم (راست) | درخت (چپ) ────────────────────────────

  Widget _desktopBody() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_showForm) ...[
          SizedBox(width: 305, child: _formPanel()),
          const VerticalDivider(width: 1),
        ],
        Expanded(child: _treePanel()),
      ],
    );
  }

  // ── موبایل: فرم + درخت (اسکرول عمودی) ────────────────────────

  Widget _mobileBody() {
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: MDialogs.pageGap,
        vertical: 4,
      ),
      children: [
        if (_showForm) ...[
          _formPanel(isMobile: true),
          const SizedBox(height: MDialogs.sectionGap),
          const Divider(height: 1, color: MDialogs.borderSoft),
          const SizedBox(height: MDialogs.sectionGap),
        ],
        ..._treeNodes(),
        const SizedBox(height: MDialogs.blockGap),
      ],
    );
  }

  // ── لیست درختی — یکپارچه برای دسکتاپ و موبایل ────────────────

  Widget _treePanel() {
    return Container(
      padding: const EdgeInsetsDirectional.only(
          start: 18, top: 16, end: 16, bottom: 16),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: _treeNodes(),
        ),
      ),
    );
  }

  List<Widget> _treeNodes() {
    if (_roots.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 32),
          child: Center(
            child: Text(
              'دسته‌بندی ثبت نشده است',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: context.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ];
    }
    return [
      for (final root in _roots) _buildRootNode(root),
    ];
  }

  Widget _buildRootNode(_CatNode node) {
    final bool selected = _selectedNode?.id == node.id;
    final bool expanded = _expanded.contains(node.id);
    final (Color fg, Color bg) = _kindColors(context, node.kind);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: selected ? context.primary50 : context.surfaceContainerLow,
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
                      ? context.primaryOutline
                      : context.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
              child: Row(
                children: [
                  // آیکون رنگی دسته — سمت راست
                  Container(
                    width: 34,
                    height: 34,
                    decoration:
                        BoxDecoration(color: bg, shape: BoxShape.circle),
                    child: Icon(node.icon, size: 17, color: fg),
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
                                  ? context.primary500
                                  : context.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _CountBadge(
                          newsCount: node.category.postCount,
                          childrenCount: node.children.length,
                        ),
                        const SizedBox(width: 4),
                        if (node.hasChildren)
                          GestureDetector(
                            onTap: () => _toggleExpand(node.id),
                            child: AnimatedRotation(
                              turns: expanded ? 0 : 0.25,
                              duration: const Duration(milliseconds: 180),
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 18,
                                color: context.onSurfaceVariant,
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
                    child: _nodeMenu(node, small: true),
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
                                  color: context.outlineVariant,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _buildChildNode(node.children[i]),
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

  void _toggleExpand(int id) {
    setState(() {
      if (_expanded.contains(id)) {
        _expanded.remove(id);
      } else {
        _expanded.add(id);
      }
    });
  }

  Widget _buildChildNode(_CatNode child) {
    final bool selected = _selectedNode?.id == child.id;
    return Container(
      height: 42,
      margin: const EdgeInsetsDirectional.only(bottom: 6),
      child: Material(
        color: selected ? context.primary50 : context.cardBackground,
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
                    ? context.primaryOutline
                    : context.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              children: [
                // آیکون پوشه — سمت راست
                Icon(child.icon, size: 17, color: context.primary500),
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
                          ? context.primary500
                          : context.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 28,
                  height: 28,
                  child: _nodeMenu(child, small: true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _nodeMenu(_CatNode node, {bool small = false}) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      tooltip: '',
      color: context.cardBackground,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: context.outlineVariant),
      ),
      constraints: const BoxConstraints(minWidth: 170),
      onSelected: (value) {
        switch (value) {
          case 'edit':
            _selectNode(node);
          case 'sub':
            _startAddSubcategory(node);
          case 'delete':
            _deleteNode(node);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'edit',
          height: 38,
          child: Row(
            children: [
              Icon(Icons.edit_outlined,
                  size: 16, color: context.onSurfaceVariant),
              const SizedBox(width: 8),
              Text('ویرایش',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: context.onSurface,
                  )),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'sub',
          height: 38,
          child: Row(
            children: [
              Icon(Icons.playlist_add,
                  size: 16, color: context.onSurfaceVariant),
              const SizedBox(width: 8),
              Text('افزودن زیرمجموعه',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: context.onSurface,
                  )),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'delete',
          height: 38,
          child: Row(
            children: [
              Icon(Icons.delete_outline_rounded, size: 16, color: context.error),
              const SizedBox(width: 8),
              Text('حذف',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: context.error,
                  )),
            ],
          ),
        ),
      ],
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: SizedBox(
          width: small ? 28 : 30,
          height: small ? 28 : 30,
          child: Icon(
            Icons.more_vert_rounded,
            size: small ? 15 : 16,
            color: context.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  // ── فرم — مشترک برای دسکتاپ و موبایل (فقط body) ──────────────

  Widget _formPanel({bool isMobile = false}) {
    return Container(
      width: isMobile ? null : 305,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.folder_open, size: 20, color: context.primary500),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _editing ? 'ویرایش دسته‌بندی' : 'افزودن دسته‌بندی جدید',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: DialogKit.fieldLabelSize,
                    fontWeight: FontWeight.w800,
                    color: context.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _fieldLabel('نام دسته‌بندی'),
          const SizedBox(height: 8),
          _nameField(),
          if (_nameError) ...[
            const SizedBox(height: 6),
            Text('نام دسته‌بندی الزامی است.',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: context.error,
                )),
          ],
          const SizedBox(height: 18),
          _fieldLabel('دسته بالادستی'),
          const SizedBox(height: 8),
          _parentDropdown(),
          const SizedBox(height: 18),
          _fieldLabel('آیکون دسته‌بندی'),
          const SizedBox(height: 8),
          _iconPicker(),
        ],
      ),
    );
  }

  Widget _fieldLabel(String text) => Text(
        text,
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: DialogKit.fieldLabelSize,
          fontWeight: FontWeight.w800,
          height: 1.4,
          letterSpacing: 0,
          color: context.onSurface,
        ),
      );

  /// باکس بیرونی خودش اینپوت است — فیلد داخلش بدون هیچ قابی
  Widget _inputBox({Widget? child, Color? borderColor}) => Container(
        decoration: BoxDecoration(
          color: context.cardBackground,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: borderColor ?? context.outlineVariant),
        ),
        child: child,
      );

  Widget _nameField() {
    return _inputBox(
      borderColor: _nameError ? context.error : null,
      child: SizedBox(
        height: 42,
        child: TextField(
          controller: _nameCtrl,
          textAlignVertical: TextAlignVertical.center,
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: context.onSurface,
          ),
          onChanged: (_) {
            if (_nameError) setState(() => _nameError = false);
          },
          decoration: InputDecoration(
            isCollapsed: true,
            filled: false,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            hintText: 'مثال: فرهنگی',
            hintStyle: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: context.onSurfaceVariant,
            ),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
          ),
        ),
      ),
    );
  }

  List<int?> get _parentOptions {
    final options = <int?>[null];
    for (final root in _roots) {
      if (_editing && root.id == _editId) continue;
      options.add(root.id);
    }
    return options;
  }

  Widget _parentDropdown() {
    final options = _parentOptions;
    final validValue =
        options.contains(_parentValue) ? _parentValue : null;
    return DropdownButton2<int?>(
      value: validValue,
      items: [
        for (final option in options)
          DropdownMenuItem<int?>(
            value: option,
            child: Text(
              option == null ? 'بدون دسته والد' : _findNodeById(option)!.name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: option == null
                    ? context.onSurfaceVariant
                    : context.onSurface,
              ),
            ),
          ),
      ],
      onChanged: (v) => setState(() => _parentValue = v),
      underline: const SizedBox.shrink(),
      customButton: _inputBox(
        child: SizedBox(
          height: 42,
          child: Row(
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  validValue == null
                      ? 'بدون دسته والد'
                      : _findNodeById(validValue)?.name ?? 'بدون دسته والد',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: validValue == null
                        ? context.onSurfaceVariant
                        : context.onSurface,
                  ),
                ),
              ),
              Icon(Icons.keyboard_arrow_down_rounded,
                  size: 18, color: context.onSurfaceVariant),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
      dropdownStyleData: DropdownStyleData(
        elevation: 4,
        offset: const Offset(0, 6),
        maxHeight: 260,
        decoration: BoxDecoration(
          color: context.cardBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.outlineVariant),
        ),
      ),
      menuItemStyleData: const MenuItemStyleData(
        height: 40,
        padding: EdgeInsets.symmetric(horizontal: 14),
      ),
    );
  }

  // ── انتخابگر آیکون ──────────────────────────────────────────

  Widget _iconPicker() {
    final choices = BlogCategoryIcon.choices;
    return Container(
      height: 120,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: context.outlineVariant),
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
          final selected = _selectedIcon == name;
          return Tooltip(
            message: name,
            waitDuration: const Duration(milliseconds: 400),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => setState(() {
                  _selectedIcon = selected ? null : name;
                }),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected
                        ? context.primary500.withValues(alpha: 0.14)
                        : context.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: selected
                          ? context.primary500
                          : context.outlineVariant.withValues(alpha: 0.5),
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: selected
                        ? context.primary500
                        : context.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// 🌳 خط اتصال سلسله‌مراتب (خط عمودی + زانوی افقی)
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

// ============================================================
// 🧩 اجزای دیالوگ
// ============================================================

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.newsCount, required this.childrenCount});

  final int newsCount;
  final int childrenCount;

  @override
  Widget build(BuildContext context) {
    // اولویت نمایش: خبر (ممنوعیت حذف) ← تعداد زیرمجموعه ← خالی
    final String text;
    final Color fg;
    final Color border;
    if (newsCount > 0) {
      text = '${DialogKit.fa(newsCount)} خبر';
      fg = context.error;
      border = context.error.withValues(alpha: 0.4);
    } else if (childrenCount > 0) {
      text = '${DialogKit.fa(childrenCount)} زیرمجموعه';
      fg = context.onSurfaceVariant;
      border = context.outlineVariant.withValues(alpha: 0.6);
    } else {
      text = '—';
      fg = context.onSurfaceVariant;
      border = context.outlineVariant.withValues(alpha: 0.6);
    }
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: fg,
        ),
      ),
    );
  }
}
