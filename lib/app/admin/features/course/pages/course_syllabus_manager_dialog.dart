// lib/app/pages/course/course_syllabus_manager_dialog.dart
//
// «مدیریت سرفصل‌ها و فایل‌های دوره» — درخت دو سطح + فایل‌ها + مدرسین + برچسب‌ها
//   - ایجاد/ویرایش/حذف/جابه‌جایی (بالا-پایین با reorder بک‌اند)
//   - فایل‌های هر سرفصل: آپلود (تصویر/ویدئو با image_picker)، حذف
//
// ✅ ساختار استاندارد:
//   • دسکتاپ (≥1100px): KitModal روی dialog_kit
//   • موبایل: بدنهٔ ساده داخل showAdminDialog (بدون شیت تو در تو)
//   • فرم فایل: دسکتاپ KitModal / موبایل MobileDialogSheet جدا

import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:persian_number_utility/persian_number_utility.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/persian_digit_input_formatter.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/dialog_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/user_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

String _durationLabel(int? seconds) {
  if (seconds == null || seconds <= 0) return '—';
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '${DialogKit.fa(m)}:${DialogKit.fa(s).padLeft(2, '۰')}';
}

/// حجم بایتی به متن فارسی؛ null وقتی حجم ثبت نشده باشد
String? _sizeLabel(int? bytes) {
  if (bytes == null || bytes <= 0) return null;
  if (bytes >= 1024 * 1024) {
    final mb = bytes / (1024 * 1024);
    return '${DialogKit.fa(mb.toStringAsFixed(1))} مگابایت';
  }
  final kb = bytes / 1024;
  return '${DialogKit.fa(kb.toStringAsFixed(0))} کیلوبایت';
}

const Map<String, String> _kSyllabusTypes = {
  'section': 'بخش',
  'lesson': 'جلسه',
  'text': 'متن',
  'quiz': 'آزمون',
};

/// ریشهٔ درخت فقط «بخش» است؛ فرزند فقط جلسه/متن/آزمون.
const Map<String, String> _kRootSyllabusTypes = {
  'section': 'بخش',
};
const Map<String, String> _kChildSyllabusTypes = {
  'lesson': 'جلسه',
  'text': 'متن',
  'quiz': 'آزمون',
};

/// نوع‌های فایل — دقیقاً مطابق MEDIA_TYPE_RULES بک‌اند (course/validators.py)
const Map<String, String> _kFileTypes = {
  'video': 'ویدئو',
  'audio': 'صدا',
  'image': 'تصویر',
  'pdf': 'PDF',
  'document': 'سند',
  'archive': 'آرشیو',
  'other': 'سایر',
};

/// پسوندهای مجاز برای نوع‌هایی که با FilePicker انتخاب می‌شوند
const Map<String, List<String>> _kFileExtensions = {
  'pdf': ['pdf'],
  'audio': ['mp3', 'ogg', 'wav', 'm4a', 'aac'],
  'document': [
    'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'csv',
  ],
  'archive': ['zip', 'rar', '7z'],
};

/// فایل سرفصل که قبل از ساخت دوره انتخاب شده — بعد از ثبت درخت آپلود می‌شود.
class PendingSyllabusFile {
  const PendingSyllabusFile({
    required this.localNodeId,
    required this.localFileId,
    required this.file,
    required this.meta,
  });

  final int localNodeId;
  final int localFileId;
  final XFile file;
  final CourseFileFormResult meta;
}

/// خروجی: null (فقط بستن) — تغییرات داخل دیالوگ ذخیره می‌شوند.
/// canManage=false → حالت فقط‌خواندنی (بدون فرم/آپلود/حذف/جابه‌جایی).
/// courseId=null → حالت موقت (ایجاد دوره): درخت، فایل و مدرس در حافظهٔ
/// فرم نگه داشته می‌شوند و با callbackها گزارش می‌گردند.
///
/// شل مشترک showAdminDialog: دسکتاپ KitModal و موبایل Bottom Sheet کیت
/// موبایل؛ هدر/فوتر از شل می‌آیند و فوتر دسکتاپ از وضعیت بدنه تغذیه می‌شود.
Future<void> showCourseSyllabusManagerDialog(
  BuildContext context, {
  int? courseId,
  required String courseTitle,
  bool canManage = true,
  List<SyllabusNode>? initialSyllabus,
  ValueChanged<List<SyllabusNode>>? onLocalChanged,
  List<PendingSyllabusFile>? initialPendingFiles,
  ValueChanged<List<PendingSyllabusFile>>? onLocalFiles,
  List<CourseInstructor>? initialInstructors,
  ValueChanged<List<CourseInstructor>>? onLocalInstructors,
  List<CourseTag>? initialTags,
  ValueChanged<List<CourseTag>>? onLocalTags,
}) {
  final isDesktop = DialogKit.isDesktopShell(context);
  // اسکوپ center/region همین‌جا خوانده می‌شود (context صفحه زیر MultiProvider است)
  final center = Provider.of<CenterProvider>(context, listen: false);
  final busy = ValueNotifier<bool>(false);
  final showForm = ValueNotifier<bool>(false);
  final activeTab = ValueNotifier<int>(0);
  final key = GlobalKey<_SyllabusManagerState>();
  return showAdminDialog<void>(
    context,
    title: isDesktop ? 'مدیریت سرفصل‌ها' : 'سرفصل‌ها و فایل‌ها',
    subtitle: courseId == null
        ? '$courseTitle — موقت؛ پس از ذخیرهٔ دوره ثبت می‌شود'
        : courseTitle,
    icon: Icons.account_tree_rounded,
    width: 940,
    height: 700,
    body: _SyllabusManager(
      key: key,
      courseId: courseId,
      courseTitle: courseTitle,
      canManage: canManage,
      initialSyllabus: initialSyllabus,
      onLocalChanged: onLocalChanged,
      initialPendingFiles: initialPendingFiles,
      onLocalFiles: onLocalFiles,
      initialInstructors: initialInstructors,
      onLocalInstructors: onLocalInstructors,
      initialTags: initialTags,
      onLocalTags: onLocalTags,
      centerId: center.centerId,
      regionId: center.regionId,
      busy: busy,
      showForm: showForm,
      activeTab: activeTab,
    ),
    actions: isDesktop
        ? [
            // فوتر دسکتاپ: فقط روی تب سرفصل‌ها —
            // انصراف/ذخیره (وقتی فرم باز است) یا «افزودن بخش»
            ValueListenableBuilder<int>(
              valueListenable: activeTab,
              builder: (ctx, tab, _) {
                if (tab != 0) return const SizedBox.shrink();
                return ValueListenableBuilder<bool>(
                  valueListenable: showForm,
                  builder: (ctx, sf, _) {
                    if (sf) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          KitSecondaryButton(
                            label: 'انصراف',
                            onPressed: () => key.currentState?.closeForm(),
                          ),
                          const SizedBox(width: 12),
                          AdminPrimaryButton(
                            busy: busy,
                            label: 'ذخیره سرفصل',
                            icon: Icons.check_rounded,
                            onPressed: () => key.currentState?.saveNode(),
                          ),
                        ],
                      );
                    }
                    if (!canManage) return const SizedBox.shrink();
                    return _AddDashedButton(
                      label: 'افزودن بخش',
                      height: 46,
                      fontSize: 13.5,
                      radius: 12,
                      onTap: () => key.currentState?.startCreateSection(),
                    );
                  },
                );
              },
            ),
          ]
        : const [],
  );
}

/// نتیجهٔ فرم فایل — مقادیر اولیه برای فراخوان‌های بیرونی
/// (صفحه ایجاد/ویرایش دوره؛ private type را export نمی‌کنیم)
class CourseFileFormResult {
  const CourseFileFormResult({
    this.file,
    required this.fileType,
    required this.title,
    this.duration,
    this.description,
    this.downloadable = false,
    this.preview = false,
  });

  /// null در حالت ویرایش متادیتا — بایت فایل عوض نمی‌شود
  final XFile? file;
  final String fileType;
  final String title;
  final int? duration;
  final String? description;
  final bool downloadable;
  final bool preview;
}

/// آپلود از داخل دیالوگ فرم — پیشرفت بایت‌ها به UI برمی‌گردد
typedef CourseFileUploader = Future<Map<String, dynamic>> Function(
  CourseFileFormResult value,
  void Function(int sent, int total) onProgress,
);

/// فرم مشترک فایل دوره (ایجاد با متادیتای کامل / ویرایش متادیتا) —
/// همان فرم مدیر سرفصل؛ `initialFile` داده شود حالت ویرایش متادیتا باز می‌شود.
/// اگر `uploader` داده شود، دیالوگ خودش آپلود را با نوار پیشرفت و حجم انجام می‌دهد.
Future<CourseFileFormResult?> showCourseFileFormDialog(
  BuildContext context, {
  required String courseTitle,
  String nodeTitle = 'فایل‌های عمومی دوره',
  String initialType = 'video',
  CourseFile? initialFile,
  CourseFileUploader? uploader,
}) async {
  final form = initialFile == null
      ? _SyllabusFileForm.create(
          courseTitle: courseTitle,
          nodeTitle: nodeTitle,
          initialType: initialType,
          uploader: uploader,
        )
      : _SyllabusFileForm.edit(courseTitle: courseTitle, initial: initialFile);
  final value = DialogKit.isDesktopShell(context)
      ? await DialogKit.show<_FileFormValue>(context, (_) => form)
      : await showMobileDialog<_FileFormValue>(context, form);
  if (value == null) return null;
  return CourseFileFormResult(
    file: value.file,
    fileType: value.fileType,
    title: value.title,
    duration: value.duration,
    description: value.description,
    downloadable: value.downloadable,
    preview: value.preview,
  );
}

class _SyllabusManager extends StatefulWidget {
  const _SyllabusManager({
    super.key,
    required this.courseId,
    required this.courseTitle,
    required this.canManage,
    this.initialSyllabus,
    this.onLocalChanged,
    this.initialPendingFiles,
    this.onLocalFiles,
    this.initialInstructors,
    this.onLocalInstructors,
    this.initialTags,
    this.onLocalTags,
    required this.centerId,
    required this.regionId,
    required this.busy,
    required this.showForm,
    required this.activeTab,
  });

  final int? courseId;
  final String courseTitle;
  final bool canManage;

  /// درخت اولیه در حالت موقت (courseId=null) — از حافظهٔ فرم ایجاد دوره
  final List<SyllabusNode>? initialSyllabus;

  /// هر تغییر درخت موقت این‌جا گزارش می‌شود تا فرم ایجاد نگه دارد
  final ValueChanged<List<SyllabusNode>>? onLocalChanged;
  final List<PendingSyllabusFile>? initialPendingFiles;
  final ValueChanged<List<PendingSyllabusFile>>? onLocalFiles;
  final List<CourseInstructor>? initialInstructors;
  final ValueChanged<List<CourseInstructor>>? onLocalInstructors;
  final List<CourseTag>? initialTags;
  final ValueChanged<List<CourseTag>>? onLocalTags;
  final int centerId;
  final int regionId;

  /// ValueNotifier شل — دکمهٔ اصلی فوتر دسکتاپ حالت loading را از این می‌خواند.
  final ValueNotifier<bool> busy;

  /// وضعیت باز/بسته بودن فرم — فوتر دسکتاپ و بدنه از این می‌خوانند.
  final ValueNotifier<bool> showForm;

  /// تب فعال — فوتر دسکتاپ فقط روی تب سرفصل‌ها دکمه نشان می‌دهد.
  final ValueNotifier<int> activeTab;

  @override
  State<_SyllabusManager> createState() => _SyllabusManagerState();
}

class _SyllabusManagerState extends State<_SyllabusManager> {
  final CourseService _service = CourseService();

  List<SyllabusNode> _roots = [];
  SyllabusNode? _selected;
  int? _selectedParentId; // null = root

  bool _loading = true;
  bool get _saving => widget.busy.value;
  set _saving(bool v) => widget.busy.value = v;
  bool _reordering = false; // محافظ درخواست همزمان reorder
  bool _localSeeded = false; // درخت موقت فقط یک‌بار از فرم ایجاد خوانده می‌شود
  List<PendingSyllabusFile> _pendingFiles = const [];
  bool get _showForm => widget.showForm.value;
  set _showForm(bool v) => widget.showForm.value = v;
  bool _showFiles = false; // فقط موبایل — پنل فایل نود انتخابی
  bool _editing = false;
  bool _titleError = false;
  int? _editId;
  String _formType = 'section'; // section/lesson/text/quiz
  int get _activeTab => widget.activeTab.value;
  set _activeTab(int v) => widget.activeTab.value = v;

  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _contentCtrl = TextEditingController();
  final TextEditingController _durationCtrl = TextEditingController();
  bool _isPreview = false;

  bool get _mobile => !DialogKit.isDesktopShell(context);

  @override
  void initState() {
    super.initState();
    _pendingFiles = [...?widget.initialPendingFiles];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadTree();
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  // ── بارگذاری ────────────────────────────────────────────────

  /// حالت موقت (هنوز دوره ساخته نشده): همه‌چیز در حافظهٔ فرم ایجاد
  bool get _local => widget.courseId == null;

  static int _localIdSeed = 0;
  int _allocLocalId() => --_localIdSeed;

  void _notifyLocal() => widget.onLocalChanged?.call([..._roots]);

  void _notifyFiles() => widget.onLocalFiles?.call([..._pendingFiles]);

  /// بخش (سرفصل) همیشه ریشه است تا بدون انتخاب والد هم در لیست بیاید.
  /// جلسه/متن/آزمون: زیر بخش انتخاب‌شده، وگرنه اولین بخش، وگرنه ریشه.
  int? _createParentId() {
    if (_formType == 'section') return null;
    final selected = _selectedParentId;
    if (selected != null && _findNodeById(selected) != null) return selected;
    for (final root in _roots) {
      if (root.type == 'section') return root.id;
    }
    return null;
  }

  void _placeNode(SyllabusNode node, int? parentId) {
    if (parentId != null && _findNodeById(parentId) != null) {
      var attached = false;
      _roots = _mapTree(_roots, (n) {
        if (n.id != parentId) return n;
        attached = true;
        return n.copyWith(children: [...n.children, node]);
      });
      if (attached) return;
    }
    _roots = [..._roots, node];
  }

  /// جای‌نودی هر نود. اگر f خودش children را عوض کرده باشد همان می‌ماند
  /// (قبلاً copyWith بعدی فرزند تازه‌اضافه‌شده را پاک می‌کرد).
  List<SyllabusNode> _mapTree(
    List<SyllabusNode> list,
    SyllabusNode Function(SyllabusNode) f,
  ) {
    return [for (final n in list) _mapOne(n, f)];
  }

  SyllabusNode _mapOne(
    SyllabusNode n,
    SyllabusNode Function(SyllabusNode) f,
  ) {
    final mapped = f(n);
    if (!identical(mapped.children, n.children)) return mapped;
    final kids = [for (final c in n.children) _mapOne(c, f)];
    final changed = kids.length != n.children.length ||
        [
          for (var i = 0; i < kids.length; i++) !identical(kids[i], n.children[i]),
        ].contains(true);
    if (!changed) return mapped;
    return mapped.copyWith(children: kids);
  }

  Set<int> _subtreeIds(SyllabusNode node) => {
        node.id,
        for (final child in node.children) ..._subtreeIds(child),
      };

  List<SyllabusNode> _dropSubtree(List<SyllabusNode> list, int id) {
    return [
      for (final n in list)
        if (n.id != id) n.copyWith(children: _dropSubtree(n.children, id)),
    ];
  }

  Future<void> _loadTree() async {
    if (_local) {
      if (!_localSeeded) {
        _localSeeded = true;
        setState(() {
          _roots = [...?widget.initialSyllabus];
          _loading = false;
          if (_editId != null) _selected = _findNodeById(_editId);
        });
      }
      return;
    }
    setState(() => _loading = true);
    final result = await _service.getSyllabus(
      widget.courseId!,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      setState(() {
        _roots = (result['data'] as List? ?? const []).cast<SyllabusNode>();
        _loading = false;
        if (_editId != null) {
          _selected = _findNodeById(_editId);
        }
      });
    } else {
      setState(() => _loading = false);
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در دریافت سرفصل‌ها',
      );
    }
  }

  SyllabusNode? _findNodeById(int? id) {
    if (id == null) return null;
    for (final root in _roots) {
      if (root.id == id) return root;
      for (final child in root.children) {
        if (child.id == id) return child;
      }
    }
    return null;
  }

  void _snack(String message) => ToastService().showSuccessGlobal(message);

  // ── فرم سرفصل ───────────────────────────────────────────────

  void _resetForm() {
    _titleCtrl.clear();
    _contentCtrl.clear();
    _durationCtrl.clear();
    _isPreview = false;
    _titleError = false;
    _editing = false;
    _editId = null;
    _selected = null;
    _selectedParentId = null;
    _formType = 'section';
    _showFiles = false;
  }

  /// گزینه‌های نوع فرم: ریشه فقط بخش؛ زیر بخش فقط جلسه/متن/آزمون.
  Map<String, String> get _formTypeOptions =>
      _selectedParentId != null ? _kChildSyllabusTypes : _kRootSyllabusTypes;

  void startCreateSection() {
    setState(() {
      _resetForm();
      _formType = 'section';
      _showForm = true;
    });
  }

  /// اگر ریشه اشتباهاً lesson ذخیره شده باشد، قبل از افزودن جلسه به section ارتقا می‌دهد.
  Future<void> _startCreateLesson(SyllabusNode section) async {
    var parent = section;
    if (!parent.isSection) {
      if (_local) {
        setState(() {
          _roots = _mapTree(_roots, (n) {
            if (n.id != parent.id) return n;
            return n.copyWith(type: 'section');
          });
        });
        _notifyLocal();
        parent = _findNodeById(parent.id) ?? parent.copyWith(type: 'section');
      } else {
        final result = await _service.updateSyllabusItem(
          id: parent.id,
          type: 'section',
          centerId: widget.centerId,
          regionId: widget.regionId,
        );
        if (!mounted) return;
        if (result['success'] != true) {
          ToastService().showErrorGlobal(
            result['error']?.toString() ??
                'این سرفصل از نوع بخش نیست و قابل اصلاح نبود',
          );
          return;
        }
        await _loadTree();
        if (!mounted) return;
        parent = _findNodeById(parent.id) ?? parent.copyWith(type: 'section');
      }
    }
    setState(() {
      _resetForm();
      _formType = 'lesson';
      _selectedParentId = parent.id;
      _showForm = true;
    });
  }

  void _selectNode(SyllabusNode node, {int? parentId}) {
    if (!widget.canManage) {
      // فقط‌خواندنی: به‌جای فرم ویرایش، پنل فایل‌های نود نمایش داده می‌شود
      setState(() {
        _selected = node;
        _selectedParentId = parentId;
        _showForm = false;
        _showFiles = true;
      });
      return;
    }
    setState(() {
      _selected = node;
      _selectedParentId = parentId;
      _editing = true;
      _editId = node.id;
      _titleError = false;
      _titleCtrl.text = node.title;
      _contentCtrl.text = node.content ?? '';
      _durationCtrl.text =
          (node.duration != null && node.duration! > 0)
              ? DialogKit.fa(node.duration!)
              : '';
      _isPreview = node.isPreview;
      _formType = node.type;
      _showForm = true;
      if (_mobile) _showFiles = false;
    });
  }

  void _openFiles(SyllabusNode node) {
    setState(() {
      _selected = node;
      _showForm = false;
      _showFiles = true;
      _editing = false;
      _editId = null;
    });
  }

  void closeForm() {
    setState(() {
      _resetForm();
      _showForm = false;
    });
  }

  Future<void> saveNode() async {
    if (!widget.canManage) return;
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = true);
      return;
    }
    if (_saving) return;
    final duration =
        int.tryParse(_durationCtrl.text.trim().toEnglishDigit());
    final content = _contentCtrl.text.trim();

    if (_local) {
      setState(() {
        _titleError = false;
        if (_editing && _editId != null) {
          _roots = _mapTree(_roots, (n) {
            if (n.id != _editId) return n;
            return SyllabusNode(
              id: n.id,
              course: n.course,
              parent: n.parent,
              title: title,
              content: content,
              type: n.type,
              sortOrder: n.sortOrder,
              duration: duration,
              isPreview: _isPreview,
              children: n.children,
              files: n.files,
            );
          });
        } else {
          final parentId = _createParentId();
          final siblings = parentId == null
              ? _roots
              : (_findNodeById(parentId)?.children ?? const <SyllabusNode>[]);
          final node = SyllabusNode(
            id: _allocLocalId(),
            parent: parentId,
            title: title,
            content: content,
            type: _formType,
            sortOrder: siblings.length + 1,
            duration: duration,
            isPreview: _isPreview,
          );
          _placeNode(node, parentId);
        }
      });
      _notifyLocal();
      closeForm();
      _snack(_editing
          ? 'سرفصل موقت به‌روزرسانی شد'
          : 'سرفصل افزوده شد — پس از ذخیرهٔ دوره ثبت می‌شود');
      return;
    }

    setState(() {
      _saving = true;
      _titleError = false;
    });

    final Map<String, dynamic> result;
    if (_editing && _editId != null) {
      result = await _service.updateSyllabusItem(
        id: _editId!,
        title: title,
        content: content,
        duration: duration,
        isPreview: _isPreview,
        centerId: widget.centerId,
        regionId: widget.regionId,
      );
    } else {
      result = await _service.createSyllabusItem(
        courseId: widget.courseId!,
        title: title,
        type: _formType,
        parent: _createParentId(),
        content: content,
        duration: duration,
        isPreview: _isPreview,
        centerId: widget.centerId,
        regionId: widget.regionId,
      );
    }

    if (!mounted) return;
    setState(() => _saving = false);

    if (result['success'] == true) {
      final created = result['data'] is SyllabusNode
          ? result['data'] as SyllabusNode
          : null;
      // مثل مسیر local: فرم را ببند تا درخت/لیست دیده شود (نه اسپینر روی همان فرم).
      closeForm();
      _snack(_editing ? 'سرفصل به‌روزرسانی شد' : 'سرفصل ذخیره شد');
      await _loadTree();
      if (!mounted) return;
      if (created != null && created.id != 0 && _findNodeById(created.id) == null) {
        setState(() => _placeNode(created, created.parent));
      }
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در ذخیره سرفصل',
      );
    }
  }

  Future<void> _deleteNode(SyllabusNode node) async {
    if (!widget.canManage) return;
    final confirmed = await DialogService().confirmDelete(
      context: context,
      title: 'حذف سرفصل',
      message:
          'آیا از حذف «${node.title}» مطمئن هستید؟ زیرمجموعه‌ها و فایل‌های وابسته هم حذف می‌شوند.',
    );
    if (confirmed != true || !mounted || _saving) return;

    if (_local) {
      final dropped = _subtreeIds(node);
      setState(() {
        _roots = _dropSubtree(_roots, node.id);
        _pendingFiles = [
          for (final p in _pendingFiles)
            if (!dropped.contains(p.localNodeId)) p,
        ];
        if (_selected?.id == node.id) _selected = null;
      });
      _notifyLocal();
      _notifyFiles();
      if (_editId == node.id) closeForm();
      _snack('«${node.title}» حذف شد');
      return;
    }

    setState(() => _saving = true);
    final result = await _service.deleteSyllabusItem(
      node.id,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (result['success'] == true) {
      _snack('«${node.title}» حذف شد');
      if (_editId == node.id) closeForm();
      await _loadTree();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در حذف سرفصل',
      );
    }
  }

  // ── جابه‌جایی (reorder) ─────────────────────────────────────

  /// جابه‌جایی با درگ‌ودراپ برای بخش‌های سطح‌بالا
  Future<void> _onReorderSections(int oldIndex, int newIndex) async {
    if (!widget.canManage || _reordering) return;
    if (oldIndex == newIndex) return;
    final reordered = [..._roots];
    final item = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, item);
    if (_local) {
      setState(() => _roots = reordered);
      _notifyLocal();
      return;
    }
    _reordering = true;
    setState(() {
      _roots = reordered;
      _saving = true;
    });
    final items = <Map<String, dynamic>>[
      for (var i = 0; i < reordered.length; i++)
        {'id': reordered[i].id, 'parent_id': null, 'sort_order': i + 1},
    ];
    final result = await _service.reorderSyllabus(
      widget.courseId!,
      items,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    _reordering = false;
    if (!mounted) return;
    setState(() => _saving = false);
    if (result['success'] != true) {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در جابه‌جایی',
      );
      await _loadTree(); // بازگشت به ترتیب واقعی سرور
    }
  }


  /// تعویض محلی دو نود مجاور — تا بعد از موفقیت reorder دیالوگ ریلود نشود
  void _applyMoveLocally(int? parentId, int index, int target) {
    if (parentId == null) {
      final roots = [..._roots];
      final a = roots[index], b = roots[target];
      roots[index] = b.copyWith(sortOrder: a.sortOrder);
      roots[target] = a.copyWith(sortOrder: b.sortOrder);
      _roots = roots;
    } else {
      final i = _roots.indexWhere((r) => r.id == parentId);
      if (i < 0) return;
      final section = _roots[i];
      final kids = [...section.children];
      final a = kids[index], b = kids[target];
      kids[index] = b.copyWith(sortOrder: a.sortOrder);
      kids[target] = a.copyWith(sortOrder: b.sortOrder);
      _roots = [..._roots]..[i] = section.copyWith(children: kids);
    }
    if (_selected != null) {
      _selected = _findNodeById(_selected!.id) ?? _selected;
    }
  }

  Future<void> _moveNode(SyllabusNode node, int? parentId, bool up) async {
    if (!widget.canManage || _reordering) return;
    final List<SyllabusNode> siblings;
    if (parentId == null) {
      siblings = _roots;
    } else {
      final parent = _findNodeById(parentId);
      siblings = parent?.children ?? const [];
    }
    if (siblings.length < 2) return;
    final index = siblings.indexWhere((s) => s.id == node.id);
    final target = up ? index - 1 : index + 1;
    if (target < 0 || target >= siblings.length) return;

    final ids = siblings.map((s) => s.id).toList();
    final tmp = ids[index];
    ids[index] = ids[target];
    ids[target] = tmp;

    final items = <Map<String, dynamic>>[
      for (var i = 0; i < ids.length; i++)
        {'id': ids[i], 'parent_id': ?parentId, 'sort_order': i + 1},
    ];

    _reordering = true;
    _applyMoveLocally(parentId, index, target);
    if (_local) {
      _reordering = false;
      setState(() {});
      _notifyLocal();
      return;
    }
    setState(() => _saving = true);
    final result = await _service.reorderSyllabus(
      widget.courseId!,
      items,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    _reordering = false;
    if (!mounted) return;
    setState(() => _saving = false);

    if (result['success'] != true) {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در جابه‌جایی',
      );
      await _loadTree(); // بازگشت به ترتیب واقعی سرور
    }
  }

  /// جابه‌جایی جلسات یک بخش با درگ — خوش‌بینانه، ریلود فقط در خطا
  Future<void> _onReorderLessons(int sectionId, int oldIndex, int newIndex) async {
    if (!widget.canManage || _reordering) return;
    if (oldIndex == newIndex) return;
    final si = _roots.indexWhere((r) => r.id == sectionId);
    if (si < 0) return;
    final section = _roots[si];
    final kids = [...section.children];
    if (oldIndex < 0 || oldIndex >= kids.length) return;
    final item = kids.removeAt(oldIndex);
    kids.insert(newIndex.clamp(0, kids.length), item);
    final numbered = [
      for (var i = 0; i < kids.length; i++) kids[i].copyWith(sortOrder: i + 1),
    ];

    _reordering = true;
    setState(() {
      _roots = [..._roots]..[si] = section.copyWith(children: numbered);
    });
    if (_local) {
      _reordering = false;
      _notifyLocal();
      return;
    }
    setState(() => _saving = true);
    final items = <Map<String, dynamic>>[
      for (var i = 0; i < numbered.length; i++)
        {'id': numbered[i].id, 'parent_id': sectionId, 'sort_order': i + 1},
    ];
    final result = await _service.reorderSyllabus(
      widget.courseId!,
      items,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    _reordering = false;
    if (!mounted) return;
    setState(() => _saving = false);
    if (result['success'] != true) {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در جابه‌جایی جلسات',
      );
      await _loadTree(); // بازگشت به ترتیب واقعی سرور
    }
  }

  // ── فایل‌ها ─────────────────────────────────────────────────

  /// باز کردن فرم فایل (دسکتاپ: KitModal / موبایل: MobileDialogSheet)
  Future<_FileFormValue?> _showFileForm(_SyllabusFileForm form) {
    if (DialogKit.isDesktopShell(context)) {
      return DialogKit.show<_FileFormValue>(context, (_) => form);
    }
    return showMobileDialog<_FileFormValue>(context, form);
  }

  /// آپلود فایل جدید روی سرفصل — با متادیتای کامل بک‌اند؛
  /// پیشرفت حجم داخل همان دیالوگ فرم نشان داده می‌شود.
  Future<void> _uploadFile(SyllabusNode node, {String initialType = 'video'}) async {
    if (!widget.canManage || _saving) return;
    if (_local) {
      final value = await _showFileForm(
        _SyllabusFileForm.create(
          courseTitle: widget.courseTitle,
          nodeTitle: node.title,
          initialType: initialType,
        ),
      );
      final picked = value?.file;
      if (value == null || picked == null || !mounted) return;
      final fileId = _allocLocalId();
      setState(() {
        _pendingFiles = [
          ..._pendingFiles,
          PendingSyllabusFile(
            localNodeId: node.id,
            localFileId: fileId,
            file: picked,
            meta: CourseFileFormResult(
              file: picked,
              fileType: value.fileType,
              title: value.title,
              duration: value.duration,
              description: value.description,
              downloadable: value.downloadable,
              preview: value.preview,
            ),
          ),
        ];
        _roots = _mapTree(_roots, (n) {
          if (n.id != node.id) return n;
          return n.copyWith(
            files: [
              ...n.files,
              CourseFile(
                id: fileId,
                title: value.title,
                fileType: value.fileType,
                duration: value.duration,
                description: value.description,
                isDownloadable: value.downloadable,
                isPreview: value.preview,
                sortOrder: n.files.length,
              ),
            ],
          );
        });
        _selected = _findNodeById(node.id) ?? _selected;
      });
      _notifyLocal();
      _notifyFiles();
      _snack('فایل «${value.title}» آماده شد — پس از ذخیرهٔ دوره آپلود می‌شود');
      return;
    }
    final value = await _showFileForm(
      _SyllabusFileForm.create(
        courseTitle: widget.courseTitle,
        nodeTitle: node.title,
        initialType: initialType,
        uploader: (meta, onProgress) async {
          final picked = meta.file;
          if (picked == null) {
            return {'success': false, 'error': 'فایل انتخاب نشده است'};
          }
          return _service.uploadSyllabusFile(
            syllabusId: node.id,
            file: picked,
            title: meta.title,
            fileType: meta.fileType,
            duration: meta.duration,
            description: meta.description,
            isDownloadable: meta.downloadable,
            isPreview: meta.preview,
            sortOrder: node.files.length,
            centerId: widget.centerId,
            regionId: widget.regionId,
            onSendProgress: onProgress,
          );
        },
      ),
    );
    if (value == null || !mounted) return;

    _snack('فایل «${value.title}» آپلود شد');
    await _loadTree();
    if (!mounted) return;
    setState(() => _selected = _findNodeById(node.id) ?? _selected);
  }

  /// ویرایش متادیتای فایل موجود — بک‌اند در PATCH حجم/MIME را دوباره
  /// محاسبه نمی‌کند؛ برای تعویض بایت‌ها باید فایل حذف و دوباره آپلود شود.
  Future<void> _editFileMeta(CourseFile file) async {
    if (!widget.canManage || _saving) return;
    if (_local || file.id < 0) {
      final value = await _showFileForm(
        _SyllabusFileForm.edit(courseTitle: widget.courseTitle, initial: file),
      );
      if (value == null || !mounted) return;
      setState(() {
        _pendingFiles = [
          for (final pending in _pendingFiles)
            if (pending.localFileId == file.id)
              PendingSyllabusFile(
                localNodeId: pending.localNodeId,
                localFileId: pending.localFileId,
                file: pending.file,
                meta: CourseFileFormResult(
                  file: pending.file,
                  fileType: pending.meta.fileType,
                  title: value.title,
                  duration: value.duration,
                  description: value.description,
                  downloadable: value.downloadable,
                  preview: value.preview,
                ),
              )
            else
              pending,
        ];
        _roots = _mapTree(_roots, (n) {
          return n.copyWith(
            files: [
              for (final item in n.files)
                if (item.id == file.id)
                  CourseFile(
                    id: item.id,
                    title: value.title,
                    fileType: item.fileType,
                    duration: value.duration,
                    description: value.description,
                    isDownloadable: value.downloadable,
                    isPreview: value.preview,
                    sortOrder: item.sortOrder,
                    fileSize: item.fileSize,
                  )
                else
                  item,
            ],
          );
        });
        _selected = _findNodeById(_selected?.id) ?? _selected;
      });
      _notifyLocal();
      _notifyFiles();
      _snack('مشخصات فایل به‌روزرسانی شد');
      return;
    }
    final value = await _showFileForm(
      _SyllabusFileForm.edit(courseTitle: widget.courseTitle, initial: file),
    );
    if (value == null || !mounted) return;

    setState(() => _saving = true);
    final result = await _service.updateSyllabusFile(
      id: file.id,
      title: value.title,
      description: value.description,
      duration: value.duration,
      isDownloadable: value.downloadable,
      isPreview: value.preview,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (result['success'] == true) {
      _snack('مشخصات فایل به‌روزرسانی شد');
      await _loadTree();
      setState(() => _selected = _findNodeById(_selected?.id) ?? _selected);
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در به‌روزرسانی فایل',
      );
    }
  }

  Future<void> _deleteFile(CourseFile file) async {
    if (!widget.canManage) return;
    final confirmed = await DialogService().confirmDelete(
      context: context,
      title: 'حذف فایل',
      message: 'آیا از حذف فایل «${file.title}» مطمئن هستید؟',
    );
    if (confirmed != true || !mounted || _saving) return;

    if (_local || file.id < 0) {
      setState(() {
        _pendingFiles = [
          for (final pending in _pendingFiles)
            if (pending.localFileId != file.id) pending,
        ];
        _roots = _mapTree(
          _roots,
          (n) => n.copyWith(
            files: [for (final item in n.files) if (item.id != file.id) item],
          ),
        );
        _selected = _findNodeById(_selected?.id) ?? _selected;
      });
      _notifyLocal();
      _notifyFiles();
      _snack('فایل حذف شد');
      return;
    }

    setState(() => _saving = true);
    final result = await _service.deleteSyllabusFile(
      file.id,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (result['success'] == true) {
      _snack('فایل حذف شد');
      await _loadTree();
      if (mounted) _selected = _findNodeById(_selected?.id) ?? _selected;
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در حذف فایل',
      );
    }
  }

  // ── UI ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return _mobile ? _buildMobile() : _buildDesktop();
  }

  // ══════════════════════ دسکتاپ — هدر/فوتر از شل showAdminDialog ═════════════

  Widget _buildDesktop() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _desktopTabBar(),
        const KitDivider(),
        Expanded(
          child: switch (_activeTab) {
            0 => Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_showForm) ...[
                    SizedBox(width: 300, child: _desktopForm()),
                    const VerticalDivider(width: 1),
                  ],
                  Expanded(child: _desktopTree()),
                  if (_selected != null && !_showForm) ...[
                    const VerticalDivider(width: 1),
                    SizedBox(width: 300, child: _desktopFiles(_selected!)),
                  ],
                ],
              ),
            1 => _InstructorsTab(
                courseId: widget.courseId,
                canManage: widget.canManage,
                centerId: widget.centerId,
                regionId: widget.regionId,
                initialItems: widget.initialInstructors ?? const [],
                onLocalChanged: widget.onLocalInstructors,
              ),
            _ => _TagsTab(
                courseId: widget.courseId,
                canManage: widget.canManage,
                centerId: widget.centerId,
                regionId: widget.regionId,
                initialCourseTags: widget.initialTags ?? const [],
                onLocalChanged: widget.onLocalTags,
              ),
          },
        ),
      ],
    );
  }

  Widget _desktopTabBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DialogKit.bodyPadding,
        vertical: 8,
      ),
      child: Row(
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _TabChip(index: i, active: _activeTab == i, onTap: () => setState(() => _activeTab = i)),
          ],
        ],
      ),
    );
  }

  Widget _desktopForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(DialogKit.bodyPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KitFieldLabel('عنوان', required: true),
          const SizedBox(height: 8),
          SizedBox(
            height: DialogKit.inputHeightSm,
            child: TextField(
              controller: _titleCtrl,
              textAlignVertical: TextAlignVertical.center,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: context.palette.onSurface,
              ),
              onChanged: (_) {
                if (_titleError) setState(() => _titleError = false);
              },
              decoration: kitInputDecoration(
                context,
                hintText: 'مثال: فصل اول: آشنایی با فلاتر',
              ),
            ),
          ),
          if (_titleError)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'عنوان الزامی است.',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: context.palette.error,
                ),
              ),
            ),
          if (!_editing) ...[
            const SizedBox(height: DialogKit.gap),
            const KitFieldLabel('نوع'),
            _TypeField(
              value: _formTypeOptions.containsKey(_formType)
                  ? _formType
                  : _formTypeOptions.keys.first,
              options: _formTypeOptions,
              onChanged: (v) => setState(() => _formType = v),
            ),
          ],
          const SizedBox(height: DialogKit.gap),
          const KitFieldLabel('مدت (ثانیه) — برای ویدئو/صوت'),
          const SizedBox(height: 8),
          SizedBox(
            height: DialogKit.inputHeightSm,
            child: TextField(
              controller: _durationCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [const PersianDigitsInputFormatter()],
              textAlignVertical: TextAlignVertical.center,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: context.palette.onSurface,
              ),
              decoration: kitInputDecoration(
                context,
                hintText: 'مثال: 720',
              ),
            ),
          ),
          const SizedBox(height: DialogKit.gap),
          const KitFieldLabel('توضیحات (اختیاری)'),
          SizedBox(
            height: 84,
            child: TextField(
              controller: _contentCtrl,
              maxLines: null,
              textAlignVertical: TextAlignVertical.top,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: context.palette.onSurface,
              ),
              decoration: kitInputDecoration(
                context,
                hintText: 'توضیح کوتاه...',
              ),
            ),
          ),
          const SizedBox(height: DialogKit.gap),
          Row(
            children: [
              Switch(
                value: _isPreview,
                onChanged: (v) => setState(() => _isPreview = v),
              ),
              const SizedBox(width: 8),
              Text(
                'پیش‌نمایش رایگان',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: context.palette.onSurface,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _desktopTree() {
    if (_roots.isEmpty) {
      return Center(
        child: Text(
          'سرفصلی ثبت نشده است',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 13,
            color: context.palette.onSurfaceVariant,
          ),
        ),
      );
    }
    final rows = [
      for (var i = 0; i < _roots.length; i++)
        Padding(
          key: ValueKey('root-${_roots[i].id}'),
          padding: EdgeInsets.only(
            bottom: i == _roots.length - 1 ? 0 : DialogKit.gap,
          ),
          child: _SectionCard(
            node: _roots[i],
            selected: _selected?.id == _roots[i].id,
            canManage: widget.canManage,
            onSelect: () => _selectNode(_roots[i]),
            onFiles: () => setState(() {
              _selected = _roots[i];
              _showForm = false;
              _editing = false;
              _editId = null;
            }),
            onDelete: () => _deleteNode(_roots[i]),
            onAddLesson: () => _startCreateLesson(_roots[i]),
            onSelectLesson: (lesson) =>
                _selectNode(lesson, parentId: _roots[i].id),
            onFilesLesson: _openFiles,
            onDeleteLesson: (lesson) => _deleteNode(lesson),
            onReorderLessons: (from, to) =>
                _onReorderLessons(_roots[i].id, from, to),
            onDragStart: widget.canManage
                ? ReorderableDragStartListener(
                    index: i,
                    child: const Icon(Icons.drag_handle_rounded, size: 20),
                  )
                : null,
          ),
        ),
    ];
    // در حالت فقط‌خواندنی مرتب‌سازی با درگ غیرفعال است
    if (!widget.canManage) {
      return ListView(
        padding: const EdgeInsets.all(DialogKit.bodyPadding),
        children: rows,
      );
    }
    return ReorderableListView(
      padding: const EdgeInsets.all(DialogKit.bodyPadding),
      buildDefaultDragHandles: false,
      onReorderItem: _onReorderSections,
      children: rows,
    );
  }

  Widget _desktopFiles(SyllabusNode node) {
    return _FilesPanel(
      key: ValueKey('files-${node.id}'),
      node: node,
      busy: _saving,
      canManage: widget.canManage,
      onUpload: (type) => _uploadFile(node, initialType: type),
      onEditFile: _editFileMeta,
      onDeleteFile: _deleteFile,
    );
  }

  // ══════════════════════ موبایل — بدنهٔ شل showAdminDialog ═════════════
  // هدر/بستن از شل می‌آید. شیت دوم (MobileDialogSheet) هدر را دوبل
  // می‌کرد و پدینگ کیبوردش روی شل یک لایهٔ خاکستری می‌ساخت.

  Widget _buildMobile() {
    if (_showFiles && _selected != null) {
      return ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Text('فایل‌های ${_selected!.title}', style: MDialogs.sectionTitle),
          const SizedBox(height: MDialogs.innerGap),
          _mobileFiles(_selected!),
          const SizedBox(height: MDialogs.blockGap),
          MDialogPrimaryButton(
            label: 'بازگشت به سرفصل‌ها',
            icon: Icons.arrow_back_rounded,
            background: MDialogs.sheetBg,
            textColor: MDialogs.navy,
            borderColor: MDialogs.border,
            onPressed: () => setState(() => _showFiles = false),
          ),
        ],
      );
    }

    if (_showForm) {
      final formTitle = _editing
          ? 'ویرایش ${_kSyllabusTypes[_formType] ?? 'سرفصل'}'
          : 'افزودن ${_kSyllabusTypes[_formType] ?? 'بخش'}';
      return ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Text(formTitle, style: MDialogs.sectionTitle),
          const SizedBox(height: MDialogs.innerGap),
          _mobileForm(),
          const SizedBox(height: MDialogs.blockGap),
          MDialogPrimaryButton(
            label: _saving ? 'در حال ذخیره…' : 'ذخیره سرفصل',
            icon: Icons.check_rounded,
            onPressed: _saving ? null : saveNode,
          ),
          const SizedBox(height: MDialogs.innerGap),
          MDialogPrimaryButton(
            label: 'انصراف',
            icon: Icons.close_rounded,
            background: MDialogs.sheetBg,
            textColor: MDialogs.navy,
            borderColor: MDialogs.border,
            onPressed: closeForm,
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        MDialogOptionChips(
          options: const [
            ('0', 'سرفصل‌ها'),
            ('1', 'مدرسین'),
            ('2', 'برچسب‌ها'),
          ],
          value: '$_activeTab',
          onChanged: (v) => setState(() => _activeTab = int.parse(v)),
        ),
        const SizedBox(height: MDialogs.blockGap),
        switch (_activeTab) {
          0 => _mobileTree(),
          1 => _InstructorsTab(
              courseId: widget.courseId,
              mobile: true,
              canManage: widget.canManage,
              centerId: widget.centerId,
              regionId: widget.regionId,
              initialItems: widget.initialInstructors ?? const [],
              onLocalChanged: widget.onLocalInstructors,
            ),
          _ => _TagsTab(
              courseId: widget.courseId,
              mobile: true,
              canManage: widget.canManage,
              centerId: widget.centerId,
              regionId: widget.regionId,
              initialCourseTags: widget.initialTags ?? const [],
              onLocalChanged: widget.onLocalTags,
            ),
        },
        if (_activeTab == 0 && widget.canManage) ...[
          const SizedBox(height: MDialogs.blockGap),
          // استایل مطابق «افزودن بخش» صفحه ایجاد دوره (خط‌چین + مرکز)
          _AddDashedButton(
            label: 'افزودن بخش',
            onTap: startCreateSection,
          ),
        ],
      ],
    );
  }

  Widget _mobileForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MDialogTextField(
          controller: _titleCtrl,
          label: 'عنوان',
          required: true,
          hint: 'مثال: فصل اول: آشنایی با فلاتر',
          errorText: _titleError ? 'عنوان الزامی است.' : null,
        ),
        if (!_editing) ...[
          const SizedBox(height: MDialogs.innerGap),
          const MDialogFieldLabel(text: 'نوع'),
          MDialogOptionChips(
            options: _formTypeOptions.entries
                .map((e) => (e.key, e.value))
                .toList(),
            value: _formTypeOptions.containsKey(_formType)
                ? _formType
                : _formTypeOptions.keys.first,
            onChanged: (v) => setState(() => _formType = v),
          ),
        ],
        const SizedBox(height: MDialogs.innerGap),
        MDialogTextField(
          controller: _durationCtrl,
          label: 'مدت (ثانیه)',
          hint: 'مثال: ۷۲۰ (۱۲ دقیقه)',
          keyboardType: TextInputType.number,
          ltr: true,
        ),
        const SizedBox(height: MDialogs.innerGap),
        MDialogTextField(
          controller: _contentCtrl,
          label: 'توضیحات (اختیاری)',
          hint: 'توضیح کوتاه...',
          maxLines: 3,
        ),
        const SizedBox(height: MDialogs.innerGap),
        MDialogToggleRow(
          text: 'پیش‌نمایش رایگان',
          icon: Icons.visibility_rounded,
          value: _isPreview,
          onChanged: (v) => setState(() => _isPreview = v),
        ),
      ],
    );
  }

  Widget _mobileTree() {
    if (_roots.isEmpty) {
      return const MDialogAlert(text: 'سرفصلی ثبت نشده است — بخش اول را اضافه کنید.');
    }
    return Column(
      children: [
        for (var i = 0; i < _roots.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: MDialogs.innerGap),
            child: _MobileSectionCard(
              node: _roots[i],
              index: i,
              total: _roots.length,
              canManage: widget.canManage,
              onMove: (up) => _moveNode(_roots[i], null, up),
              onFiles: () => _openFiles(_roots[i]),
              onDelete: () => _deleteNode(_roots[i]),
              onEdit: () => _selectNode(_roots[i]),
              onAddLesson: () => _startCreateLesson(_roots[i]),
              onMoveLesson: (lesson, up) =>
                  _moveNode(lesson, _roots[i].id, up),
              onEditLesson: (lesson) =>
                  _selectNode(lesson, parentId: _roots[i].id),
              onFilesLesson: (lesson) => _openFiles(lesson),
              onDeleteLesson: (lesson) => _deleteNode(lesson),
            ),
          ),
      ],
    );
  }

  Widget _mobileFiles(SyllabusNode node) {
    return _FilesPanel(
      key: ValueKey('mfiles-${node.id}'),
      node: node,
      busy: _saving,
      mobile: true,
      canManage: widget.canManage,
      onUpload: (type) => _uploadFile(node, initialType: type),
      onEditFile: _editFileMeta,
      onDeleteFile: _deleteFile,
    );
  }
}

// ============================================================
// 🧩 تب‌ها/پنل‌ها (مشترک دو پلتفرم)
// ============================================================

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.index,
    required this.active,
    required this.onTap,
  });

  final int index;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    const labels = ['سرفصل‌ها', 'مدرسین', 'برچسب‌ها'];
    const icons = [
      Icons.account_tree_rounded,
      Icons.co_present_rounded,
      Icons.sell_rounded,
    ];
    return InkWell(
      borderRadius: BorderRadius.circular(DialogKit.cardRadius),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? palette.primary50 : Colors.transparent,
          borderRadius: BorderRadius.circular(DialogKit.cardRadius),
          border: Border.all(
            color: active ? palette.primary500 : palette.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icons[index],
              size: 16,
              color: active ? palette.primary500 : palette.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              labels[index],
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: active ? palette.primary500 : palette.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeField extends StatelessWidget {
  const _TypeField({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return PopupMenuButton<String>(
      color: palette.dialogBackground,
      position: PopupMenuPosition.under,
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final e in options.entries)
          PopupMenuItem<String>(
            value: e.key,
            child: Text(
              e.value,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: palette.onSurface,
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
                options[value] ?? 'بخش',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                  color: palette.onSurface,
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

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.node,
    required this.selected,
    required this.canManage,
    required this.onSelect,
    required this.onFiles,
    required this.onDelete,
    required this.onAddLesson,
    required this.onSelectLesson,
    required this.onFilesLesson,
    required this.onDeleteLesson,
    required this.onReorderLessons,
    this.onDragStart,
  });

  final SyllabusNode node;
  final bool selected;
  final bool canManage;
  final VoidCallback onSelect;
  final VoidCallback onFiles;
  final VoidCallback onDelete;
  final VoidCallback onAddLesson;
  final ValueChanged<SyllabusNode> onSelectLesson;
  final ValueChanged<SyllabusNode> onFilesLesson;
  final ValueChanged<SyllabusNode> onDeleteLesson;
  final void Function(int oldIndex, int newIndex) onReorderLessons;
  final Widget? onDragStart;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return KitCard(
      padding: EdgeInsets.zero,
      borderColor: selected ? palette.primary500 : DialogKit.cardBorder,
      clip: true,
      child: Material(
        color: selected ? palette.primary50 : Colors.transparent,
        child: InkWell(
          onTap: onSelect,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (onDragStart != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 4),
                        child: IconTheme(
                          data: IconThemeData(
                              color: palette.onSurfaceVariant),
                          child: onDragStart!,
                        ),
                      ),
                    KitLeadingIcon(
                      icon: Icons.folder_rounded,
                      size: 36,
                      iconSize: 17,
                      circle: false,
                      filled: false,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        node.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: selected
                              ? palette.primary500
                              : palette.onSurface,
                        ),
                      ),
                    ),
                    _CountChip(count: node.children.length),
                    const SizedBox(width: 6),
                    _MiniAction(
                      icon: Icons.attach_file_rounded,
                      tooltip: 'فایل‌ها',
                      onTap: onFiles,
                    ),
                    if (canManage)
                      _MiniAction(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'حذف',
                        destructive: true,
                        onTap: onDelete,
                      ),
                  ],
                ),
                for (var i = 0; i < node.children.length; i++)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 28,
                      top: 6,
                    ),
                    child: canManage
                        ? DragTarget<int>(
                            onAcceptWithDetails: (details) =>
                                onReorderLessons(details.data, i),
                            builder: (context, candidate, rejected) {
                              final hovering =
                                  candidate.isNotEmpty && candidate.first != i;
                              return _LessonRow(
                                lesson: node.children[i],
                                selected: false,
                                highlighted: hovering,
                                onSelect: () =>
                                    onSelectLesson(node.children[i]),
                                onFiles: () =>
                                    onFilesLesson(node.children[i]),
                                onDelete: () =>
                                    onDeleteLesson(node.children[i]),
                                dragHandle: _LessonDragHandle(
                                  lessonId: node.children[i].id,
                                  index: i,
                                  label: node.children[i].title,
                                ),
                              );
                            },
                          )
                        : _LessonRow(
                            lesson: node.children[i],
                            selected: false,
                            onSelect: () =>
                                onSelectLesson(node.children[i]),
                            onFiles: () =>
                                onFilesLesson(node.children[i]),
                          ),
                  ),
                if (canManage)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 28, top: 8),
                    child: _AddDashedButton(
                      label: 'افزودن جلسه',
                      icon: Icons.playlist_add_rounded,
                      height: 42,
                      fontSize: 12.5,
                      radius: 12,
                      onTap: onAddLesson,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow({
    required this.lesson,
    required this.selected,
    required this.onSelect,
    required this.onFiles,
    this.highlighted = false,
    this.dragHandle,
    this.onDelete,
  });

  final SyllabusNode lesson;
  final bool selected;
  final bool highlighted;
  final Widget? dragHandle;
  final VoidCallback? onDelete;
  final VoidCallback onSelect;
  final VoidCallback onFiles;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final mediaFiles = lesson.files
        .where((f) => f.isVideo || f.isAudio)
        .toList(growable: false);
    return Material(
      color: selected ? palette.primary50 : palette.surfaceContainerLow,
      borderRadius: BorderRadius.circular(DialogKit.cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(DialogKit.cardRadius),
        onTap: onSelect,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(DialogKit.cardRadius),
            border: Border.all(
              color: highlighted
                  ? palette.primary500
                  : palette.outlineVariant,
              width: highlighted ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              if (dragHandle != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 4),
                  child: IconTheme(
                    data: IconThemeData(color: palette.onSurfaceVariant),
                    child: dragHandle!,
                  ),
                ),
              Icon(
                Icons.play_circle_outline_rounded,
                size: 17,
                color: palette.primary500,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  lesson.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: palette.onSurface,
                  ),
                ),
              ),
              if (lesson.isPreview)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: _PreviewChip(),
                ),
              if (mediaFiles.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: Text(
                    _durationLabel(mediaFiles.first.duration),
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ),
              _MiniAction(
                icon: Icons.attach_file_rounded,
                tooltip: 'فایل‌ها',
                onTap: onFiles,
              ),
              if (onDelete != null)
                _MiniAction(
                  icon: Icons.delete_outline_rounded,
                  tooltip: 'حذف جلسه',
                  destructive: true,
                  onTap: onDelete!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// دستهٔ درگ جلسه — کشیدن روی جلسهٔ دیگر جابه‌جا می‌کند
class _LessonDragHandle extends StatelessWidget {
  const _LessonDragHandle({
    required this.lessonId,
    required this.index,
    required this.label,
  });

  final int lessonId;
  final int index;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Draggable<int>(
      key: ValueKey('lesson-drag-$lessonId'),
      data: index,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: palette.surfaceContainerLow,
            borderRadius: BorderRadius.circular(DialogKit.cardRadius),
            border: Border.all(color: palette.primary500),
            boxShadow: kElevationToShadow[4],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.drag_handle_rounded,
                size: 18,
                color: palette.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: palette.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.35,
        child: const Icon(Icons.drag_handle_rounded, size: 18),
      ),
      child: const Icon(Icons.drag_handle_rounded, size: 18),
    );
  }
}

class _FilesPanel extends StatelessWidget {
  const _FilesPanel({
    super.key,
    required this.node,
    required this.busy,
    required this.canManage,
    required this.onUpload,
    required this.onEditFile,
    required this.onDeleteFile,
    this.mobile = false,
  });

  final SyllabusNode node;
  final bool busy;
  final bool canManage;
  final ValueChanged<String> onUpload;
  final ValueChanged<CourseFile> onEditFile;
  final ValueChanged<CourseFile> onDeleteFile;
  final bool mobile;

  @override
  Widget build(BuildContext context) {
    final files = node.files;
    if (mobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (canManage) ...[
            Row(
              children: [
                Expanded(
                  child: MDialogPrimaryButton(
                    label: busy ? '…' : 'ویدئو',
                    icon: Icons.videocam_rounded,
                    height: 52,
                    fontSize: MDialogs.labelSize + 2,
                    onPressed: busy ? null : () => onUpload('video'),
                  ),
                ),
                const SizedBox(width: MDialogs.innerGap),
                Expanded(
                  child: MDialogPrimaryButton(
                    label: busy ? '…' : 'تصویر',
                    icon: Icons.image_outlined,
                    background: MDialogs.sheetBg,
                    textColor: MDialogs.navy,
                    borderColor: MDialogs.border,
                    height: 52,
                    fontSize: MDialogs.labelSize + 2,
                    onPressed: busy ? null : () => onUpload('image'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: MDialogs.innerGap),
            Row(
              children: [
                Expanded(
                  child: MDialogPrimaryButton(
                    label: busy ? '…' : 'صوت',
                    icon: Icons.audiotrack_rounded,
                    background: MDialogs.sheetBg,
                    textColor: MDialogs.navy,
                    borderColor: MDialogs.border,
                    height: 48,
                    fontSize: MDialogs.labelSize + 1,
                    onPressed: busy ? null : () => onUpload('audio'),
                  ),
                ),
                const SizedBox(width: MDialogs.innerGap),
                Expanded(
                  child: MDialogPrimaryButton(
                    label: busy ? '…' : 'سایر فایل‌ها',
                    icon: Icons.upload_file_rounded,
                    background: MDialogs.sheetBg,
                    textColor: MDialogs.navy,
                    borderColor: MDialogs.border,
                    height: 48,
                    fontSize: MDialogs.labelSize + 1,
                    onPressed: busy ? null : () => onUpload('document'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: MDialogs.innerGap),
          ],
          if (files.isEmpty)
            MDialogAlert(
              text: canManage ? 'فایلی ثبت نشده است.' : 'فایلی برای این نود ثبت نشده است.',
            )
          else
            for (final file in files)
              _MobileFileRow(
                file: file,
                canManage: canManage,
                onEdit: () => onEditFile(file),
                onDelete: () => onDeleteFile(file),
              ),
        ],
      );
    }

    final palette = context.palette;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(DialogKit.bodyPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.attach_file_rounded,
                size: 18,
                color: palette.primary500,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'فایل‌های «${node.title}»',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: palette.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: DialogKit.gap),
          if (canManage) ...[
            Row(
              children: [
                Expanded(
                  child: KitPrimaryButton(
                    label: busy ? '…' : 'آپلود ویدئو',
                    icon: Icons.videocam_rounded,
                    width: 0,
                    height: 42,
                    fontSize: 13,
                    onPressed: busy ? null : () => onUpload('video'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: KitSecondaryButton(
                    label: busy ? '…' : 'آپلود تصویر',
                    icon: Icons.image_outlined,
                    width: 0,
                    height: 42,
                    fontSize: 13,
                    onPressed: busy ? null : () => onUpload('image'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: KitSecondaryButton(
                    label: busy ? '…' : 'آپلود صوت',
                    icon: Icons.audiotrack_rounded,
                    width: 0,
                    height: 42,
                    fontSize: 13,
                    onPressed: busy ? null : () => onUpload('audio'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: KitSecondaryButton(
                    label: busy ? '…' : 'سایر فایل‌ها',
                    icon: Icons.upload_file_rounded,
                    width: 0,
                    height: 42,
                    fontSize: 13,
                    onPressed: busy ? null : () => onUpload('document'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: DialogKit.gap),
          ],
          if (files.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  canManage ? 'فایلی ثبت نشده است' : 'فایلی برای این نود ثبت نشده است',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12.5,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            for (final file in files)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _DesktopFileRow(
                  file: file,
                  canManage: canManage,
                  onEdit: () => onEditFile(file),
                  onDelete: () => onDeleteFile(file),
                ),
              ),
        ],
      ),
    );
  }
}

class _DesktopFileRow extends StatelessWidget {
  const _DesktopFileRow({
    required this.file,
    required this.canManage,
    required this.onEdit,
    required this.onDelete,
  });

  final CourseFile file;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  IconData get _icon {
    switch (file.fileType) {
      case 'video':
        return Icons.videocam_rounded;
      case 'audio':
        return Icons.headphones_rounded;
      case 'image':
        return Icons.image_outlined;
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return KitCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          Icon(_icon, size: 16, color: palette.primary500),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.onSurface,
                  ),
                ),
                Text(
                  '${file.fileTypeLabel} · ${_durationLabel(file.duration)}'
                  '${_sizeLabel(file.fileSize) != null ? ' · ${_sizeLabel(file.fileSize)}' : ''}',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 10.5,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (file.isPreview)
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 6),
              child: _PreviewChip(),
            ),
          if (canManage)
            InkWell(
              borderRadius: BorderRadius.circular(5),
              onTap: onEdit,
              child: SizedBox(
                width: 26,
                height: 26,
                child: Icon(
                  Icons.edit_outlined,
                  size: 15,
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
          if (canManage)
            InkWell(
              borderRadius: BorderRadius.circular(5),
              onTap: onDelete,
              child: SizedBox(
                width: 26,
                height: 26,
                child: Icon(
                  Icons.delete_outline_rounded,
                  size: 15,
                  color: palette.error,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MobileFileRow extends StatelessWidget {
  const _MobileFileRow({
    required this.file,
    required this.canManage,
    required this.onEdit,
    required this.onDelete,
  });

  final CourseFile file;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  IconData get _icon {
    switch (file.fileType) {
      case 'video':
        return Icons.videocam_rounded;
      case 'audio':
        return Icons.headphones_rounded;
      case 'image':
        return Icons.image_outlined;
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MDialogs.innerGap),
      child: MDialogCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            MDialogIconSquare(
              icon: _icon,
              background: context.accentContainer,
              color: context.primary,
              size: 36,
              iconSize: 17,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MDialogs.text(
                      MDialogs.labelSize,
                      FontWeight.w700,
                      MDialogs.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${file.fileTypeLabel} · ${_durationLabel(file.duration)}'
                    '${_sizeLabel(file.fileSize) != null ? ' · ${_sizeLabel(file.fileSize)}' : ''}',
                    style: MDialogs.text(
                      MDialogs.microSize,
                      FontWeight.w500,
                      MDialogs.secondary,
                    ),
                  ),
                ],
              ),
            ),
            if (file.isPreview)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: MDialogPill(
                  text: 'پیش‌نمایش',
                  background: context.successContainer,
                  color: context.success,
                  fontSize: 11,
                ),
              ),
            if (canManage)
              IconButton(
                onPressed: onEdit,
                splashRadius: 17,
                icon: Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: MDialogs.secondary,
                ),
              ),
            if (canManage)
              IconButton(
                onPressed: onDelete,
                splashRadius: 17,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 19,
                  color: context.error,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MobileSectionCard extends StatelessWidget {
  const _MobileSectionCard({
    required this.node,
    required this.index,
    required this.total,
    required this.canManage,
    required this.onMove,
    required this.onFiles,
    required this.onDelete,
    required this.onEdit,
    required this.onAddLesson,
    required this.onMoveLesson,
    required this.onEditLesson,
    required this.onFilesLesson,
    required this.onDeleteLesson,
  });

  final SyllabusNode node;
  final int index;
  final int total;
  final bool canManage;
  final ValueChanged<bool> onMove;
  final VoidCallback onFiles;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final VoidCallback onAddLesson;
  final void Function(SyllabusNode lesson, bool up) onMoveLesson;
  final ValueChanged<SyllabusNode> onEditLesson;
  final ValueChanged<SyllabusNode> onFilesLesson;
  final ValueChanged<SyllabusNode> onDeleteLesson;

  @override
  Widget build(BuildContext context) {
    return MDialogCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              MDialogIconSquare(
                icon: Icons.folder_rounded,
                background: context.accentContainer,
                color: context.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onEdit,
                  child: Text(
                    node.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MDialogs.text(
                      MDialogs.bodySize,
                      FontWeight.w700,
                      MDialogs.navy,
                    ),
                  ),
                ),
              ),
              MDialogPill(
                text: faNum('${node.children.length}'),
                background: MDialogs.closeBg,
                color: MDialogs.secondary,
                fontSize: 11,
              ),
              const SizedBox(width: 4),
              if (canManage) ...[
                _MobileMiniAction(
                  icon: Icons.arrow_upward_rounded,
                  enabled: index > 0,
                  onTap: () => onMove(true),
                ),
                _MobileMiniAction(
                  icon: Icons.arrow_downward_rounded,
                  enabled: index < total - 1,
                  onTap: () => onMove(false),
                ),
              ],
              _MobileMiniAction(icon: Icons.attach_file_rounded, onTap: onFiles),
              if (canManage)
                _MobileMiniAction(
                  icon: Icons.delete_outline_rounded,
                  destructive: true,
                  onTap: onDelete,
                ),
            ],
          ),
          for (var i = 0; i < node.children.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 8, top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onEditLesson(node.children[i]),
                      child: Row(
                        children: [
                          Icon(
                            Icons.play_circle_outline_rounded,
                            size: 16,
                            color: MDialogs.secondary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              node.children[i].title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: MDialogs.text(
                                MDialogs.labelSize,
                                FontWeight.w500,
                                MDialogs.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _MobileMiniAction(
                    icon: Icons.arrow_upward_rounded,
                    enabled: canManage && i > 0,
                    onTap: () => onMoveLesson(node.children[i], true),
                  ),
                  _MobileMiniAction(
                    icon: Icons.arrow_downward_rounded,
                    enabled: canManage && i < node.children.length - 1,
                    onTap: () => onMoveLesson(node.children[i], false),
                  ),
                  _MobileMiniAction(
                    icon: Icons.attach_file_rounded,
                    onTap: () => onFilesLesson(node.children[i]),
                  ),
                  if (canManage)
                    _MobileMiniAction(
                      icon: Icons.delete_outline_rounded,
                      destructive: true,
                      onTap: () => onDeleteLesson(node.children[i]),
                    ),
                ],
              ),
            ),
          if (canManage)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 8, top: 10),
              child: _AddDashedButton(
                label: 'افزودن جلسه',
                icon: Icons.playlist_add_rounded,
                height: 44,
                fontSize: 12.5,
                radius: 12,
                onTap: onAddLesson,
              ),
            ),
        ],
      ),
    );
  }
}

class _MobileMiniAction extends StatelessWidget {
  const _MobileMiniAction({
    required this.icon,
    required this.onTap,
    this.enabled = true,
    this.destructive = false,
  });

  final IconData icon;
  final bool enabled;
  final bool destructive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = !enabled
        ? MDialogs.muted.withValues(alpha: 0.4)
        : destructive
            ? context.error
            : MDialogs.secondary;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
        child: Icon(icon, size: 17, color: color),
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.enabled = true,
    this.destructive = false,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final bool destructive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = !enabled
        ? palette.onSurfaceVariant.withValues(alpha: 0.3)
        : destructive
            ? palette.error
            : palette.onSurfaceVariant;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(5),
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: 24,
          height: 24,
          child: Icon(icon, size: 14, color: color),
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
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: palette.outlineVariant),
      ),
      child: Text(
        count > 0 ? DialogKit.fa(count) : '۰',
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
          color: palette.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _PreviewChip extends StatelessWidget {
  const _PreviewChip();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: palette.successContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'پیش‌نمایش',
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: palette.success,
        ),
      ),
    );
  }
}

// ============================================================
// 👨‍🏫 تب مدرسین — لیست/افزودن/تغییر نقش/حذف/جابه‌جایی
// ============================================================

class _InstructorsTab extends StatefulWidget {
  const _InstructorsTab({
    required this.courseId,
    required this.canManage,
    required this.centerId,
    required this.regionId,
    this.mobile = false,
    this.initialItems = const [],
    this.onLocalChanged,
  });

  /// null = پیش‌نویس قبل از ذخیرهٔ دوره؛ مدرس فقط در حافظهٔ فرم می‌ماند.
  final int? courseId;
  final bool canManage;
  final int centerId;
  final int regionId;
  final bool mobile;
  final List<CourseInstructor> initialItems;
  final ValueChanged<List<CourseInstructor>>? onLocalChanged;

  @override
  State<_InstructorsTab> createState() => _InstructorsTabState();
}

class _InstructorsTabState extends State<_InstructorsTab> {
  final CourseService _service = CourseService();
  final UserService _users = UserService();
  final TextEditingController _queryCtrl = TextEditingController();

  List<CourseInstructor> _items = const [];
  bool _loading = true;
  bool _busy = false;
  String _newRole = 'assistant';

  // حالت جستجوی کاربر (انتخاب از نتیجه، نه تایپ شناسه)
  List<UserModel> _candidates = const [];
  UserModel? _picked;
  bool _searching = false;
  bool _panelOpen = false;
  String? _searchError;
  Timer? _debounce;
  int _searchSeq = 0;

  static const Map<String, String> _roles = {
    'primary': 'مدرس اصلی',
    'assistant': 'دستیار',
    'guest': 'مدرس مهمان',
  };

  bool get _local => widget.courseId == null;
  int _localSeq = 0;

  void _emitLocal() => widget.onLocalChanged?.call([..._items]);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_local) {
      setState(() {
        _items = [...widget.initialItems];
        _loading = false;
      });
      return;
    }
    setState(() => _loading = true);
    final result = await _service.getInstructors(
      widget.courseId!,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      setState(() {
        _items = (result['data'] as List? ?? const [])
            .cast<CourseInstructor>();
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در دریافت مدرسین',
      );
    }
  }

  Future<void> _add() async {
    if (!widget.canManage || _busy) return;
    final picked = _picked;
    if (picked == null) {
      ToastService().showErrorGlobal('ابتدا مدرس را از نتیجهٔ جستجو انتخاب کنید');
      return;
    }
    if (_local) {
      final item = CourseInstructor(
        id: --_localSeq,
        user: picked.id,
        username: picked.username,
        fullName: picked.fullName,
        role: _newRole,
        sortOrder: _items.length,
      );
      setState(() => _items = [..._items, item]);
      _clearPick();
      _emitLocal();
      ToastService().showSuccessGlobal(
        'مدرس اضافه شد — پس از ذخیرهٔ دوره ثبت می‌شود',
      );
      return;
    }
    setState(() => _busy = true);
    final result = await _service.addInstructor(
      courseId: widget.courseId!,
      userId: picked.id,
      role: _newRole,
      sortOrder: _items.length,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (result['success'] == true) {
      _clearPick();
      ToastService().showSuccessGlobal('مدرس اضافه شد');
      _load();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در افزودن مدرس',
      );
    }
  }

  void _clearPick() {
    _queryCtrl.clear();
    setState(() {
      _picked = null;
      _candidates = const [];
      _panelOpen = false;
      _searchError = null;
    });
  }

  void _onQueryChanged(String raw) {
    _debounce?.cancel();
    final q = raw.trim();
    if (_picked != null) setState(() => _picked = null);
    if (q.isEmpty) {
      setState(() {
        _candidates = const [];
        _searching = false;
        _searchError = null;
        _panelOpen = false;
      });
      return;
    }
    setState(() {
      _searching = true;
      _panelOpen = true;
      _searchError = null;
    });
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _searchUsers(q),
    );
  }

  Future<void> _searchUsers(String q) async {
    final seq = ++_searchSeq;
    final result = await _users.getUsers(
      query: q,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    // پاسخِ جستجوی قبلی نباید روی نتیجهٔ تازه بنشیند
    if (!mounted || seq != _searchSeq) return;
    if (result['success'] != true) {
      setState(() {
        _searching = false;
        _candidates = const [];
        _searchError = result['error']?.toString() ?? 'خطا در جستجوی کاربر';
      });
      return;
    }
    final taken = _items.map((e) => e.user).toSet();
    setState(() {
      _searching = false;
      _searchError = null;
      _candidates = (result['results'] as List? ?? const [])
          .cast<UserModel>()
          .where((u) => !taken.contains(u.id))
          .take(8)
          .toList();
      _panelOpen = true;
    });
  }

  void _select(UserModel user) {
    _debounce?.cancel();
    _queryCtrl.clear();
    setState(() {
      _picked = user;
      _panelOpen = false;
      _searching = false;
      _candidates = const [];
    });
  }

  static String _userLabel(UserModel user) {
    final name = (user.fullName?.isNotEmpty == true)
        ? user.fullName!
        : user.username;
    return '$name (@${user.username})';
  }

  Widget _searchField({required bool mobile}) {
    const hint = 'جستجوی مدرس با نام یا شماره کاربر';
    if (mobile) {
      return MDialogTextField(
        controller: _queryCtrl,
        label: 'مدرس دوره',
        hint: hint,
        icon: Icons.search_rounded,
        onChanged: _onQueryChanged,
      );
    }
    final palette = context.palette;
    return TextField(
      controller: _queryCtrl,
      style: TextStyle(
        fontFamily: DialogKit.font,
        fontSize: 12.5,
        color: palette.onSurface,
      ),
      onChanged: _onQueryChanged,
      decoration: kitInputDecoration(context, hintText: hint),
    );
  }

  Widget _suggestionsPanel() {
    final picked = _picked;
    if (picked != null) return _pickedRow(picked);
    if (!_panelOpen) return const SizedBox.shrink();

    final palette = context.palette;
    Widget body;
    if (_searching) {
      body = const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    } else if (_searchError != null) {
      body = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(
          _searchError!,
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12,
            color: palette.error,
          ),
        ),
      );
    } else if (_candidates.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(
          'کاربری با این نام یا شماره یافت نشد',
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12,
            color: palette.onSurfaceVariant,
          ),
        ),
      );
    } else {
      // سقف ارتفاع + اسکرول: پر بودن نتیجه هرگز دیالوگ را نمی‌شکند
      body = ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 168),
        child: ListView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          itemCount: _candidates.length,
          itemBuilder: (context, i) {
            final user = _candidates[i];
            return InkWell(
              onTap: () => _select(user),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (user.fullName?.isNotEmpty == true)
                                ? user.fullName!
                                : user.username,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: palette.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '@${user.username}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 11,
                              color: palette.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'شناسه ${DialogKit.fa(user.id)}',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 11,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        color: palette.dialogBackground,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: palette.outlineVariant),
      ),
      child: body,
    );
  }

  Widget _pickedRow(UserModel user) {
    final palette = context.palette;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.primary50,
        borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
        border: Border.all(color: palette.primaryOutline),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_rounded, size: 15, color: palette.primary500),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              _userLabel(user),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: palette.primary500,
              ),
            ),
          ),
          GestureDetector(
            onTap: _clearPick,
            child: Icon(Icons.close_rounded, size: 15, color: palette.primary500),
          ),
        ],
      ),
    );
  }

  Future<void> _changeRole(CourseInstructor item, String role) async {
    if (!widget.canManage || _busy) return;
    if (role == item.role) return;
    if (_local) {
      setState(() {
        _items = [
          for (final current in _items)
            if (current.id == item.id)
              CourseInstructor(
                id: current.id,
                course: current.course,
                user: current.user,
                username: current.username,
                fullName: current.fullName,
                role: role,
                sortOrder: current.sortOrder,
              )
            else
              current,
        ];
      });
      _emitLocal();
      ToastService().showSuccessGlobal('نقش مدرس به‌روزرسانی شد');
      return;
    }
    setState(() => _busy = true);
    final result = await _service.updateInstructor(
      id: item.id,
      role: role,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('نقش مدرس به‌روزرسانی شد');
      _load();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در به‌روزرسانی نقش',
      );
    }
  }

  Future<void> _remove(CourseInstructor item) async {
    if (!widget.canManage || _busy) return;
    final name = (item.fullName?.isNotEmpty == true)
        ? item.fullName!
        : (item.username ?? 'مدرس ${item.id}');
    final confirmed = await DialogService().confirmDelete(
      context: context,
      title: 'حذف مدرس',
      message: 'آیا مدرس «$name» از دوره حذف شود؟',
    );
    if (confirmed != true || !mounted) return;
    if (_local) {
      setState(() => _items = [
            for (final current in _items)
              if (current.id != item.id) current,
          ]);
      _emitLocal();
      ToastService().showSuccessGlobal('مدرس حذف شد');
      return;
    }
    setState(() => _busy = true);
    final result = await _service.removeInstructor(
      item.id,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (result['success'] == true) {
      ToastService().showSuccessGlobal('مدرس حذف شد');
      _load();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در حذف مدرس',
      );
    }
  }

  Future<void> _move(CourseInstructor item, int from, int to) async {
    if (!widget.canManage || _busy) return;
    if (to < 0 || to >= _items.length || from == to) return;
    final reordered = [..._items];
    final moved = reordered.removeAt(from);
    reordered.insert(to, moved);
    if (_local) {
      setState(() => _items = [
            for (var i = 0; i < reordered.length; i++)
              CourseInstructor(
                id: reordered[i].id,
                course: reordered[i].course,
                user: reordered[i].user,
                username: reordered[i].username,
                fullName: reordered[i].fullName,
                role: reordered[i].role,
                sortOrder: i + 1,
              ),
          ]);
      _emitLocal();
      return;
    }
    setState(() {
      _items = reordered;
      _busy = true;
    });
    final result = await _service.reorderInstructors(
      widget.courseId!,
      [
        for (var i = 0; i < reordered.length; i++)
          {'id': reordered[i].id, 'sort_order': i + 1},
      ],
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (result['success'] != true) {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در جابه‌جایی مدرس',
      );
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return widget.mobile ? _buildMobile() : _buildDesktop();
  }

  Widget _buildDesktop() {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.all(DialogKit.bodyPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.canManage) ...[
            _searchField(mobile: false),
            _suggestionsPanel(),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _TypeField(
                    value: _newRole,
                    options: _roles,
                    onChanged: (v) => setState(() => _newRole = v),
                  ),
                ),
                const SizedBox(width: 8),
                KitPrimaryButton(
                  label: _busy ? '…' : 'افزودن مدرس',
                  icon: Icons.person_add_alt_rounded,
                  width: 0,
                  height: DialogKit.inputHeightSm,
                  fontSize: 13,
                  onPressed: _busy ? null : _add,
                ),
              ],
            ),
            const SizedBox(height: DialogKit.gap),
          ],
          Expanded(
            child: _items.isEmpty
                ? Center(
                    child: Text(
                      'مدرسی ثبت نشده است',
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 13,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _instructorCardDesktop(_items[i], i),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _instructorCardDesktop(CourseInstructor item, int index) {
    final palette = context.palette;
    return KitCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          KitLeadingIcon(
            icon: Icons.person_rounded,
            size: 34,
            iconSize: 16,
            circle: false,
            filled: false,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              (item.fullName?.isNotEmpty == true)
                  ? item.fullName!
                  : (item.username ?? 'مدرس ${item.id}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: palette.onSurface,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: widget.canManage
                ? PopupMenuButton<String>(
                    color: palette.dialogBackground,
                    position: PopupMenuPosition.under,
                    onSelected: (v) => _changeRole(item, v),
                    itemBuilder: (context) => [
                      for (final e in _roles.entries)
                        PopupMenuItem<String>(
                          value: e.key,
                          height: 36,
                          child: Text(
                            e.value,
                            style: TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 12.5,
                              color: e.key == item.role
                                  ? palette.primary500
                                  : palette.onSurface,
                            ),
                          ),
                        ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.primary50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: palette.primaryOutline),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item.displayRole,
                            style: TextStyle(
                              fontFamily: DialogKit.font,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: palette.primary500,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 14,
                            color: palette.primary500,
                          ),
                        ],
                      ),
                    ),
                  )
                : Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: palette.outlineVariant),
                    ),
                    child: Text(
                      item.displayRole,
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ),
          ),
          if (widget.canManage) ...[
            _MiniAction(
              icon: Icons.arrow_upward_rounded,
              tooltip: 'بالا',
              enabled: index > 0,
              onTap: () => _move(item, index, index - 1),
            ),
            _MiniAction(
              icon: Icons.arrow_downward_rounded,
              tooltip: 'پایین',
              enabled: index < _items.length - 1,
              onTap: () => _move(item, index, index + 1),
            ),
            _MiniAction(
              icon: Icons.delete_outline_rounded,
              tooltip: 'حذف',
              destructive: true,
              onTap: () => _remove(item),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMobile() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.canManage) ...[
          _searchField(mobile: true),
          _suggestionsPanel(),
          const SizedBox(height: MDialogs.innerGap),
          const MDialogFieldLabel(text: 'نقش'),
          MDialogOptionChips(
            options: _roles.entries.map((e) => (e.key, e.value)).toList(),
            value: _newRole,
            onChanged: (v) => setState(() => _newRole = v),
          ),
          const SizedBox(height: MDialogs.innerGap),
          MDialogPrimaryButton(
            label: _busy ? '…' : 'افزودن مدرس',
            onPressed: _busy ? null : _add,
          ),
          const SizedBox(height: MDialogs.blockGap),
        ],
        if (_items.isEmpty)
          const MDialogAlert(text: 'مدرسی ثبت نشده است.')
        else
          for (var i = 0; i < _items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: MDialogs.innerGap),
              child: MDialogCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    MDialogIconSquare(
                      icon: Icons.person_rounded,
                      background: context.accentContainer,
                      color: context.primary,
                      size: 36,
                      iconSize: 17,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (_items[i].fullName?.isNotEmpty == true)
                                ? _items[i].fullName!
                                : (_items[i].username ?? 'مدرس ${_items[i].id}'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MDialogs.text(
                              MDialogs.labelSize,
                              FontWeight.w700,
                              MDialogs.navy,
                            ),
                          ),
                          const SizedBox(height: 3),
                          GestureDetector(
                            onTap: widget.canManage
                                ? () => _changeRole(
                                      _items[i],
                                      _nextRole(_items[i].role),
                                    )
                                : null,
                            child: MDialogPill(
                              text: _items[i].displayRole,
                              background: context.accentContainer,
                              color: context.primary,
                              icon: Icons.swap_horiz_rounded,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.canManage) ...[
                      _MobileMiniAction(
                        icon: Icons.arrow_upward_rounded,
                        enabled: i > 0,
                        onTap: () => _move(_items[i], i, i - 1),
                      ),
                      _MobileMiniAction(
                        icon: Icons.arrow_downward_rounded,
                        enabled: i < _items.length - 1,
                        onTap: () => _move(_items[i], i, i + 1),
                      ),
                      _MobileMiniAction(
                        icon: Icons.delete_outline_rounded,
                        destructive: true,
                        onTap: () => _remove(_items[i]),
                      ),
                    ],
                  ],
                ),
              ),
            ),
      ],
    );
  }

  String _nextRole(String role) {
    switch (role) {
      case 'primary':
        return 'assistant';
      case 'assistant':
        return 'guest';
      default:
        return 'primary';
    }
  }
}

// ============================================================
// 🏷 تب برچسب‌ها — اتصال/جداسازی برچسب‌های دوره
// ============================================================

class _TagsTab extends StatefulWidget {
  const _TagsTab({
    required this.courseId,
    required this.canManage,
    required this.centerId,
    required this.regionId,
    this.mobile = false,
    this.initialCourseTags = const [],
    this.onLocalChanged,
  });

  /// null = پیش‌نویس؛ اتصال برچسب تا ذخیرهٔ دوره در حافظهٔ فرم می‌ماند.
  final int? courseId;
  final bool canManage;
  final int centerId;
  final int regionId;
  final bool mobile;
  final List<CourseTag> initialCourseTags;
  final ValueChanged<List<CourseTag>>? onLocalChanged;

  @override
  State<_TagsTab> createState() => _TagsTabState();
}

class _TagsTabState extends State<_TagsTab> {
  final CourseService _service = CourseService();
  final TextEditingController _newTag = TextEditingController();

  List<CourseTag> _allTags = const [];
  List<CourseTag> _courseTags = const [];
  bool _loading = true;
  bool _creating = false;

  bool get _local => widget.courseId == null;

  void _emitLocal() => widget.onLocalChanged?.call([..._courseTags]);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _newTag.dispose();
    super.dispose();
  }

  /// ساخت برچسب جدید (یا یافتنِ موجود) و اتصال آن به دوره — با Enter
  Future<void> _createAndAttach(String raw) async {
    if (!widget.canManage) return;
    final name = raw.trim();
    if (name.isEmpty || _creating) return;
    final existing = _allTags
        .where((t) => t.name.trim().toLowerCase() == name.toLowerCase())
        .firstOrNull;
    if (existing != null) {
      _newTag.clear();
      if (!_isAttached(existing)) await _toggle(existing);
      return;
    }
    setState(() => _creating = true);
    final created = await _service.createTag(
      name: name,
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    if (!mounted) return;
    if (created['success'] != true) {
      setState(() => _creating = false);
      ToastService().showErrorGlobal(
        created['error']?.toString() ?? 'خطا در ساخت برچسب',
      );
      return;
    }
    final tag = created['data'] as CourseTag;
    if (_local) {
      setState(() {
        _creating = false;
        _allTags = [..._allTags, tag];
        if (!_isAttached(tag)) _courseTags = [..._courseTags, tag];
        _newTag.clear();
      });
      _emitLocal();
      ToastService().showSuccessGlobal(
        'برچسب ساخته شد — پس از ذخیرهٔ دوره متصل می‌شود',
      );
      return;
    }
    final res = await _service.attachTags(
      widget.courseId!,
      [tag.id],
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    if (!mounted) return;
    setState(() => _creating = false);
    if (res['success'] == true) {
      _newTag.clear();
      ToastService().showSuccessGlobal('برچسب ساخته و متصل شد');
      _load();
    } else {
      ToastService().showErrorGlobal(
        res['error']?.toString() ?? 'خطا در اتصال برچسب',
      );
    }
  }

  Future<void> _load() async {
    if (_local) {
      setState(() => _courseTags = [...widget.initialCourseTags]);
    }
    setState(() => _loading = true);
    if (!_local) {
      final courseResult = await _service.getCourse(
        widget.courseId!,
        centerId: widget.centerId,
        regionId: widget.regionId,
      );
      if (!mounted) return;
      if (courseResult['success'] == true) {
        final course = courseResult['data'] as Course;
        setState(() {
          _courseTags = course.tags;
        });
      }
    }
    final tagsResult = await _service.getAllTags(
      centerId: widget.centerId,
      regionId: widget.regionId,
    );
    if (!mounted) return;
    if (tagsResult['success'] == true) {
      setState(() {
        _allTags = (tagsResult['data'] as List? ?? const [])
            .cast<CourseTag>();
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  bool _isAttached(CourseTag tag) =>
      _courseTags.any((t) => t.id == tag.id);

  Future<void> _toggle(CourseTag tag) async {
    if (!widget.canManage || _creating) return;
    if (_local) {
      final wasAttached = _isAttached(tag);
      setState(() {
        if (wasAttached) {
          _courseTags = [
            for (final current in _courseTags)
              if (current.id != tag.id) current,
          ];
        } else {
          _courseTags = [..._courseTags, tag];
        }
      });
      _emitLocal();
      ToastService().showSuccessGlobal(
        wasAttached
            ? 'برچسب جدا شد — پس از ذخیرهٔ دوره اعمال می‌شود'
            : 'برچسب متصل شد — پس از ذخیرهٔ دوره ثبت می‌شود',
      );
      return;
    }
    setState(() => _creating = true);
    final result = _isAttached(tag)
        ? await _service.detachTag(
            widget.courseId!,
            tag.id,
            centerId: widget.centerId,
            regionId: widget.regionId,
          )
        : await _service.attachTags(
            widget.courseId!,
            [tag.id],
            centerId: widget.centerId,
            regionId: widget.regionId,
          );
    if (!mounted) return;
    setState(() => _creating = false);
    if (result['success'] == true) {
      ToastService().showSuccessGlobal(
        _isAttached(tag) ? 'برچسب جدا شد' : 'برچسب متصل شد',
      );
      _load();
    } else {
      ToastService().showErrorGlobal(
        result['error']?.toString() ?? 'خطا در تغییر وضعیت برچسب',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(DialogKit.bodyPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.canManage) ...[
            _NewTagField(
              controller: _newTag,
              suggestions: _allTags
                  .where((t) => !_isAttached(t))
                  .toList(),
              creating: _creating,
              onSubmit: _createAndAttach,
            ),
            const SizedBox(height: 16),
          ],
          if (_allTags.isEmpty)
            Text(
              widget.canManage
                  ? 'هنوز برچسبی ثبت نشده است؛ با Enter برچسب جدید بسازید.'
                  : 'هنوز برچسبی ثبت نشده است.',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: context.palette.onSurfaceVariant,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in _allTags)
                  GestureDetector(
                    onTap: widget.canManage ? () => _toggle(tag) : null,
                    child: widget.mobile
                        ? MDialogPill(
                            text: tag.name,
                            background: _isAttached(tag)
                                ? context.accentContainer
                                : MDialogs.closeBg,
                            color: _isAttached(tag)
                                ? context.primary
                                : MDialogs.secondary,
                            icon: _isAttached(tag)
                                ? Icons.check_rounded
                                : (widget.canManage
                                    ? Icons.add_rounded
                                    : null),
                            fontSize: 13,
                          )
                        : _TagChipDesktop(
                            label: tag.name,
                            attached: _isAttached(tag),
                            onTap: () => _toggle(tag),
                          ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// فیلد افزودن برچسب جدید (Enter برای ساخت و اتصال) + پیشنهاد از برچسب‌های موجود
class _NewTagField extends StatefulWidget {
  const _NewTagField({
    required this.controller,
    required this.suggestions,
    required this.creating,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final List<CourseTag> suggestions;
  final bool creating;
  final ValueChanged<String> onSubmit;

  @override
  State<_NewTagField> createState() => _NewTagFieldState();
}

class _NewTagFieldState extends State<_NewTagField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() => setState(() {});

  List<CourseTag> get _matches {
    final q = widget.controller.text.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return widget.suggestions
        .where((t) => t.name.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: widget.controller,
          textInputAction: TextInputAction.done,
          enabled: !widget.creating,
          onSubmitted: widget.onSubmit,
          style: TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 14,
            color: context.palette.onSurface,
          ),
          decoration: InputDecoration(
            hintText: 'برچسب جدید را بنویسید و Enter بزنید',
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            filled: true,
            fillColor: context.palette.inputBackground,
            suffixIcon: widget.creating
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    icon: const Icon(Icons.add_rounded, size: 20),
                    onPressed: () => widget.onSubmit(widget.controller.text),
                  ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: context.palette.outline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: context.palette.outline),
            ),
          ),
        ),
        if (matches.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final t in matches)
                ActionChip(
                  label: Text(t.name,
                      style: TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12,
                      )),
                  onPressed: () => widget.onSubmit(t.name),
                ),
            ],
          ),
        ],
      ],
    );
  }
}


class _TagChipDesktop extends StatelessWidget {
  const _TagChipDesktop({
    required this.label,
    required this.attached,
    required this.onTap,
  });

  final String label;
  final bool attached;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(DialogKit.cardRadius),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: attached ? palette.primary50 : palette.surfaceContainerLow,
          borderRadius: BorderRadius.circular(DialogKit.cardRadius),
          border: Border.all(
            color: attached ? palette.primary500 : palette.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              attached ? Icons.check_rounded : Icons.add_rounded,
              size: 14,
              color: attached ? palette.primary500 : palette.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: attached ? palette.primary500 : palette.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ➕ دکمه افزودن خط‌چین — همان استایل «افزودن بخش/جلسه»
// در صفحه «ایجاد دوره» (border dashed + آیکون و متن مرکز، رنگ primary)
// ============================================================

class _AddDashedButton extends StatelessWidget {
  const _AddDashedButton({
    required this.label,
    required this.onTap,
    this.icon = Icons.add_rounded,
    this.height = 56,
    this.fontSize = 14,
    this.radius = 14,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData icon;
  final double height;
  final double fontSize;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return CustomPaint(
      painter: _DashedRectPainter(
        radius: radius,
        color: palette.outlineVariant,
        dashGap: 6,
        dashWidth: 7,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: SizedBox(
            height: height,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20, color: palette.primary500),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    color: palette.primary500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Painter مرز خط‌چین — مطابق صفحه ایجاد دوره
class _DashedRectPainter extends CustomPainter {
  _DashedRectPainter({
    required this.radius,
    required this.color,
    this.dashWidth = 8,
    this.dashGap = 5,
  });

  final double radius;
  final Color color;
  final double dashWidth;
  final double dashGap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );

    final path = Path()..addRRect(rrect);
    final dashed = Path();
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = (distance + dashWidth).clamp(0.0, metric.length);
        dashed.addPath(metric.extractPath(distance, end), Offset.zero);
        distance += dashWidth + dashGap;
      }
    }
    canvas.drawPath(dashed, paint);
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.radius != radius ||
      oldDelegate.dashWidth != dashWidth ||
      oldDelegate.dashGap != dashGap;
}

// ============================================================
// 📎 فرم فایل سرفصل — create: انتخاب فایل + متادیتای کامل
//    edit: فقط متادیتا (بک‌اند PATCH حجم/MIME را دوباره نمی‌شمارد)
// ============================================================

class _FileFormValue {
  const _FileFormValue({
    this.file,
    required this.fileType,
    required this.title,
    this.duration,
    this.description,
    this.downloadable = false,
    this.preview = false,
  });

  /// null در حالت ویرایش — بایت فایل عوض نمی‌شود
  final XFile? file;
  final String fileType;
  final String title;
  final int? duration;
  final String? description;
  final bool downloadable;
  final bool preview;
}

class _SyllabusFileForm extends StatefulWidget {
  const _SyllabusFileForm._({
    required this.courseTitle,
    required this.nodeTitle,
    required this.initialType,
    this.initialFile,
    this.uploader,
  });

  /// فرم آپلود فایل جدید روی نود `nodeTitle`
  const _SyllabusFileForm.create({
    required String courseTitle,
    required String nodeTitle,
    String initialType = 'video',
    CourseFileUploader? uploader,
  }) : this._(
         courseTitle: courseTitle,
         nodeTitle: nodeTitle,
         initialType: initialType,
         uploader: uploader,
       );

  /// فرم ویرایش متادیتای فایل موجود (نوع قفل است)
  _SyllabusFileForm.edit({
    required String courseTitle,
    required CourseFile initial,
  }) : this._(
         courseTitle: courseTitle,
         nodeTitle: initial.title,
         initialType: initial.fileType,
         initialFile: initial,
       );

  final String courseTitle;
  final String nodeTitle;
  final String initialType;
  final CourseFile? initialFile;
  final CourseFileUploader? uploader;

  bool get isEdit => initialFile != null;

  @override
  State<_SyllabusFileForm> createState() => _SyllabusFileFormState();
}

class _SyllabusFileFormState extends State<_SyllabusFileForm> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _durationCtrl;
  late final TextEditingController _descCtrl;

  late String _fileType;
  late bool _downloadable;
  late bool _preview;
  XFile? _picked;
  int? _pickedBytes;
  bool _picking = false;
  bool _saving = false;
  bool _titleError = false;
  int _uploadSent = 0;
  int _uploadTotal = 0;

  bool get _hasDurationField => _fileType == 'video' || _fileType == 'audio';
  bool get _uploading => _saving && widget.uploader != null && !widget.isEdit;

  double? get _uploadFraction {
    if (_uploadTotal <= 0) return null;
    return (_uploadSent / _uploadTotal).clamp(0.0, 1.0);
  }

  String get _uploadProgressLabel {
    final sent = _sizeLabel(_uploadSent) ?? '۰';
    if (_uploadTotal > 0) {
      final total = _sizeLabel(_uploadTotal) ?? '—';
      final pct = DialogKit.fa(((_uploadFraction ?? 0) * 100).round());
      return '$sent از $total ($pct٪)';
    }
    return 'در حال آپلود… $sent';
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.initialFile;
    _titleCtrl = TextEditingController(text: initial?.title ?? '');
    _durationCtrl = TextEditingController(
      text: initial?.duration != null ? '${initial!.duration}' : '',
    );
    _descCtrl = TextEditingController(text: initial?.description ?? '');
    _fileType = widget.initialType;
    _downloadable = initial?.isDownloadable ?? false;
    _preview = initial?.isPreview ?? false;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _durationCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _setError(String message) => ToastService().showErrorGlobal(message);

  Future<void> _rememberPicked(XFile picked) async {
    int? bytes;
    try {
      bytes = await picked.length();
    } catch (_) {
      bytes = null;
    }
    if (!mounted) return;
    setState(() {
      _picked = picked;
      _pickedBytes = bytes;
      if (_titleCtrl.text.trim().isEmpty) {
        final name = picked.name;
        final dot = name.lastIndexOf('.');
        _titleCtrl.text = dot > 0 ? name.substring(0, dot) : name;
      }
    });
  }

  /// انتخاب فایل — ویدئو/تصویر با ImagePicker (الگوی سراسر پروژه)،
  /// بقیه نوع‌ها با FilePicker و پسوندهای مجازِ مطابق MEDIA_TYPE_RULES
  Future<void> _pick() async {
    if (_picking || _saving) return;
    setState(() => _picking = true);
    try {
      XFile? picked;
      if (_fileType == 'video') {
        picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
      } else if (_fileType == 'image') {
        picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      } else {
        final exts = _kFileExtensions[_fileType];
        final result = await FilePicker.platform.pickFiles(
          withData: true,
          type: exts == null ? FileType.any : FileType.custom,
          allowedExtensions: exts,
        );
        final p = (result?.files ?? const []).isEmpty
            ? null
            : result!.files.first;
        if (p != null) {
          // name را صریح بگذار؛ روی وب فقط path ممکن است filename خالی بسازد
          // و Django خطای «دیتای ارسال‌شده فایل نیست» بدهد.
          final fileName = (p.name).trim().isNotEmpty
              ? p.name
              : (p.path?.split(RegExp(r'[\\/]')).last ?? 'upload.bin');
          picked = p.bytes != null
              ? XFile.fromData(
                  p.bytes!,
                  name: fileName,
                  path: fileName,
                  length: p.size,
                )
              : XFile(p.path!, name: fileName);
        }
      }
      if (picked != null && mounted) await _rememberPicked(picked);
    } catch (e) {
      if (mounted) _setError('انتخاب فایل ناموفق بود: $e');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit() async {
    if (_saving) return;
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = true);
      return;
    }
    if (!widget.isEdit && _picked == null) {
      _setError('ابتدا فایل را انتخاب کنید');
      return;
    }
    int? duration;
    if (_hasDurationField && _durationCtrl.text.trim().isNotEmpty) {
      duration = int.tryParse(_durationCtrl.text.trim().toEnglishDigit());
      if (duration == null || duration <= 0) {
        _setError('مدت‌زمان باید عدد صحیح و مثبت باشد');
        return;
      }
    }
    final formValue = _FileFormValue(
      file: _picked,
      fileType: _fileType,
      title: title,
      duration: duration,
      description: _descCtrl.text.trim().isEmpty
          ? null
          : _descCtrl.text.trim(),
      downloadable: _downloadable,
      preview: _preview,
    );
    final uploader = widget.uploader;
    if (uploader == null || widget.isEdit) {
      setState(() => _saving = true);
      Navigator.of(context).pop(formValue);
      return;
    }

    setState(() {
      _saving = true;
      _uploadSent = 0;
      _uploadTotal = _pickedBytes ?? 0;
    });
    final result = await uploader(
      CourseFileFormResult(
        file: formValue.file,
        fileType: formValue.fileType,
        title: formValue.title,
        duration: formValue.duration,
        description: formValue.description,
        downloadable: formValue.downloadable,
        preview: formValue.preview,
      ),
      (sent, total) {
        if (!mounted) return;
        setState(() {
          _uploadSent = sent;
          if (total > 0) _uploadTotal = total;
        });
      },
    );
    if (!mounted) return;
    if (result['success'] == true) {
      Navigator.of(context).pop(formValue);
      return;
    }
    setState(() => _saving = false);
    _setError(result['error']?.toString() ?? 'خطا در آپلود فایل');
  }

  Widget _pickedSummary({required Color fg, required Color muted}) {
    final picked = _picked;
    if (picked == null) return const SizedBox.shrink();
    final size = _sizeLabel(_pickedBytes);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        size == null
            ? 'انتخاب‌شده: ${picked.name}'
            : 'انتخاب‌شده: ${picked.name} · $size',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: DialogKit.font,
          fontSize: 12,
          color: muted,
        ),
      ),
    );
  }

  Widget _uploadProgressBlock({
    required Color track,
    required Color fill,
    required Color label,
  }) {
    if (!_uploading) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: _uploadFraction,
              backgroundColor: track,
              color: fill,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _uploadProgressLabel,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: label,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (DialogKit.isDesktopShell(context)) return _buildDesktop();
    return _buildMobile();
  }

  // ── دسکتاپ ─────────────────────────────────────────────────

  Widget _buildDesktop() {
    final palette = context.palette;
    return KitModal(
      title: widget.isEdit ? 'ویرایش مشخصات فایل' : 'افزودن فایل',
      subtitle:
          '«${widget.courseTitle}» — ${widget.nodeTitle}',
      onClose: _saving ? () {} : () => Navigator.of(context).pop(),
      headerLeading: const KitLeadingIcon(icon: Icons.attach_file_rounded),
      width: 520,
      height: widget.isEdit ? 560 : 700,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(DialogKit.bodyPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.isEdit) ...[
              const KitFieldLabel('نوع فایل', required: true),
              const SizedBox(height: 8),
              _TypeField(
                value: _fileType,
                options: _kFileTypes,
                onChanged: (v) {
                  if (_saving) return;
                  setState(() {
                    _fileType = v;
                    _picked = null;
                    _pickedBytes = null;
                  });
                },
              ),
              const SizedBox(height: DialogKit.gap),
              _AddDashedButton(
                label: 'انتخاب فایل از دستگاه',
                icon: Icons.upload_file_rounded,
                height: 52,
                fontSize: 13,
                radius: 12,
                onTap: (_picking || _saving) ? null : _pick,
              ),
              _pickedSummary(
                fg: palette.onSurface,
                muted: palette.onSurfaceVariant,
              ),
              _uploadProgressBlock(
                track: palette.surfaceContainerHighest,
                fill: palette.primary500,
                label: palette.onSurfaceVariant,
              ),
              const SizedBox(height: DialogKit.gap),
            ] else
              Padding(
                padding: const EdgeInsets.only(bottom: DialogKit.gap),
                child: Text(
                  'نوع فایل: ${_kFileTypes[_fileType] ?? _fileType} — برای تعویض خودِ فایل، آن را حذف و دوباره آپلود کنید.',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12,
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ),
            const KitFieldLabel('عنوان', required: true),
            const SizedBox(height: 8),
            SizedBox(
              height: DialogKit.inputHeightSm,
              child: TextField(
                controller: _titleCtrl,
                enabled: !_saving,
                textAlignVertical: TextAlignVertical.center,
                onChanged: (_) {
                  if (_titleError) setState(() => _titleError = false);
                },
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                  color: palette.onSurface,
                ),
                decoration: kitInputDecoration(context, hintText: 'عنوان فایل'),
              ),
            ),
            if (_titleError)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'عنوان فایل الزامی است.',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: palette.error,
                  ),
                ),
              ),
            if (_hasDurationField) ...[
              const SizedBox(height: DialogKit.gap),
              const KitFieldLabel('مدت (ثانیه)'),
              const SizedBox(height: 8),
              SizedBox(
                height: DialogKit.inputHeightSm,
                child: TextField(
                  controller: _durationCtrl,
                  enabled: !_saving,
                  keyboardType: TextInputType.number,
                  inputFormatters: [const PersianDigitsInputFormatter()],
                  textAlignVertical: TextAlignVertical.center,
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    color: palette.onSurface,
                  ),
                  decoration: kitInputDecoration(context, hintText: 'مثال: ۷۲۰'),
                ),
              ),
            ],
            const SizedBox(height: DialogKit.gap),
            const KitFieldLabel('توضیحات (اختیاری)'),
            SizedBox(
              height: 76,
              child: TextField(
                controller: _descCtrl,
                enabled: !_saving,
                maxLines: null,
                textAlignVertical: TextAlignVertical.top,
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                  color: palette.onSurface,
                ),
                decoration: kitInputDecoration(context, hintText: 'توضیح کوتاه...'),
              ),
            ),
            const SizedBox(height: DialogKit.gap),
            Row(
              children: [
                Switch(
                  value: _preview,
                  onChanged: _saving
                      ? null
                      : (v) => setState(() => _preview = v),
                ),
                Text(
                  'نمایش به‌عنوان پیش‌نمایش رایگان',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    color: palette.onSurface,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Switch(
                  value: _downloadable,
                  onChanged: _saving
                      ? null
                      : (v) => setState(() => _downloadable = v),
                ),
                Text(
                  'قابل دانلود برای دانشجو',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                    color: palette.onSurface,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      footer: Row(
        children: [
          const Spacer(),
          KitSecondaryButton(
            label: 'انصراف',
            width: 0,
            height: 46,
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 12),
          KitPrimaryButton(
            label: _uploading
                ? 'در حال آپلود…'
                : (_saving
                    ? '…'
                    : (widget.isEdit ? 'ذخیره مشخصات' : 'آپلود فایل')),
            icon: Icons.check_rounded,
            width: 0,
            height: 46,
            onPressed: _saving ? null : _submit,
          ),
        ],
      ),
    );
  }

  // ── موبایل ─────────────────────────────────────────────────

  Widget _buildMobile() {
    final size = _sizeLabel(_pickedBytes);
    return MobileDialogSheet(
      headerIcon: Icons.attach_file_rounded,
      title: widget.isEdit ? 'ویرایش مشخصات فایل' : 'افزودن فایل',
      subtitle: '«${widget.courseTitle}» — ${widget.nodeTitle}',
      onClose: _saving ? () {} : () => Navigator.of(context).pop(),
      children: [
        if (!widget.isEdit) ...[
          const MDialogFieldLabel(text: 'نوع فایل'),
          MDialogOptionChips(
            options: _kFileTypes.entries.map((e) => (e.key, e.value)).toList(),
            value: _fileType,
            onChanged: (v) {
              if (_saving) return;
              setState(() {
                _fileType = v;
                _picked = null;
                _pickedBytes = null;
              });
            },
          ),
          const SizedBox(height: MDialogs.innerGap),
          MDialogPrimaryButton(
            label: _picking ? '…' : 'انتخاب فایل',
            icon: Icons.upload_file_rounded,
            background: MDialogs.sheetBg,
            textColor: MDialogs.navy,
            borderColor: MDialogs.border,
            height: 48,
            fontSize: MDialogs.labelSize + 1,
            onPressed: (_picking || _saving) ? null : _pick,
          ),
          if (_picked != null) ...[
            const SizedBox(height: MDialogs.innerGap),
            MDialogPill(
              text: size == null
                  ? 'انتخاب‌شده: ${_picked!.name}'
                  : 'انتخاب‌شده: ${_picked!.name} · $size',
              background: context.accentContainer,
              color: context.primary,
              icon: Icons.check_rounded,
              fontSize: 11,
            ),
          ],
          if (_uploading) ...[
            const SizedBox(height: MDialogs.innerGap),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 8,
                value: _uploadFraction,
                backgroundColor: context.surfaceContainerHighest,
                color: context.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _uploadProgressLabel,
              textAlign: TextAlign.center,
              style: MDialogs.text(
                MDialogs.labelSize,
                FontWeight.w600,
                MDialogs.secondary,
              ),
            ),
          ],
          const SizedBox(height: MDialogs.blockGap),
        ] else
          Padding(
            padding: const EdgeInsets.only(bottom: MDialogs.blockGap),
            child: const MDialogAlert(
              text: 'نوع فایل قابل تغییر نیست؛ برای تعویض خودِ فایل، آن را حذف و دوباره آپلود کنید.',
            ),
          ),
        MDialogTextField(
          controller: _titleCtrl,
          label: 'عنوان',
          required: true,
          hint: 'عنوان فایل',
          errorText: _titleError ? 'عنوان فایل الزامی است.' : null,
        ),
        const SizedBox(height: MDialogs.innerGap),
        if (_hasDurationField) ...[
          MDialogTextField(
            controller: _durationCtrl,
            label: 'مدت (ثانیه)',
            hint: 'مثال: ۷۲۰',
            keyboardType: TextInputType.number,
            ltr: true,
          ),
          const SizedBox(height: MDialogs.innerGap),
        ],
        MDialogTextField(
          controller: _descCtrl,
          label: 'توضیحات (اختیاری)',
          hint: 'توضیح کوتاه...',
          maxLines: 3,
        ),
        const SizedBox(height: MDialogs.innerGap),
        MDialogToggleRow(
          text: 'نمایش به‌عنوان پیش‌نمایش رایگان',
          value: _preview,
          onChanged: (v) {
            if (_saving) return;
            setState(() => _preview = v);
          },
        ),
        MDialogToggleRow(
          text: 'قابل دانلود برای دانشجو',
          value: _downloadable,
          onChanged: (v) {
            if (_saving) return;
            setState(() => _downloadable = v);
          },
        ),
        const SizedBox(height: MDialogs.blockGap),
        MDialogPrimaryButton(
          label: _uploading
              ? 'در حال آپلود…'
              : (_saving
                  ? '…'
                  : (widget.isEdit ? 'ذخیره مشخصات' : 'آپلود فایل')),
          icon: Icons.check_rounded,
          height: 52,
          fontSize: MDialogs.labelSize + 2,
          onPressed: _saving ? null : _submit,
        ),
      ],
    );
  }
}
