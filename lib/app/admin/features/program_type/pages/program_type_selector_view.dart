// lib/app/pages/customer/program_type/program_type_selector_view.dart
//
// «برنامه ات چیه؟» — دیالوگ انتخاب نوع برنامه (دسکتاپ RTL روی Dialog Kit)
// فقط تب‌ها + کارت‌های نوع؛ بدون بخش توضیحات/کاربردها.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/course/models/static_course_types.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

// ============================================================
// 📐 ابعاد و تینت‌های اختصاصی همین دیالوگ (اسپک «برنامه ات چیه؟»)
// رنگ‌های ساختاری (متن/primary/border) از context.palette خوانده
// می‌شوند؛ این ثابت‌ها فقط تینت‌های تزئینی ثبت‌شدهٔ همین بخش‌اند.
// ============================================================

const double _kModalWidth = 1140;
const double _kModalHeight = 480;
const double _kHeaderH = 72;
const double _kFooterH = 78;
const double _kHPadding = 22;

const Color _kHeaderText = Color(0xFF555B6C); // تیتر هدر
const Color _kTabIdleText = Color(0xFFA1A6B2);
const Color _kActiveTabBg = Color(0xFFECF8FE);
const Color _kCardText = Color(0xFF3B3F4C);
const Color _kHelpText = Color(0xFF8D94A3);
const Color _kSecondaryBg = Color(0xFFF6F7F8);
const Color _kSecondaryText = Color(0xFF737A8A);
const Color _kCardBorderSoft = Color(0xFFE3E8ED);
const Color _kTabBorder = Color(0xFFEEF1F4);

// ============================================================
// 🗂 داده‌های دیالوگ — ۴ دسته، هر دسته ۴ نوع برنامه
// ============================================================

class _TypeOption {
  const _TypeOption({
    required this.title,
    required this.shortDesc,
    required this.icon,
    required this.details,
    required this.useCases,
    this.apiId,
    this.typeKey,
  });

  final String title;
  final String shortDesc;
  final IconData icon;
  final String details;
  final List<String> useCases;

  /// شناسه CourseType در بک‌اند — فقط برای گزینه‌های ساخته‌شده از API
  final int? apiId;

  /// کلید ثابت نوع دوره (webinar/online/...)
  final String? typeKey;
}

/// ورودی داینامیک تب «دوره» — نگاشت CourseType واقعی بک‌اند
class ProgramTypeApiOption {
  const ProgramTypeApiOption({
    required this.id,
    required this.title,
    required this.key,
  });

  final int id;
  final String title;

  /// `CourseType.type` یا `code` (lowercase) — online/offline/hybrid/...
  final String key;
}

/// نتیجهٔ انتخاب در دیالوگ — عنوان نوع + شناسه CourseType (اگر از API باشد)
class ProgramTypeSelection {
  const ProgramTypeSelection({
    required this.title,
    this.courseTypeId,
    this.courseTypeKey,
  });

  final String title;
  final int? courseTypeId;

  /// کلید ثابت نوع (webinar/online/offline/...)
  final String? courseTypeKey;
}

class _Category {
  const _Category({required this.label, required this.types});

  final String label;
  final List<_TypeOption> types;
}

const List<_Category> _kCategories = [
  _Category(
    label: 'رویداد',
    types: [
      _TypeOption(
        title: 'وبینار یک جلسه ای',
        shortDesc:
            'یک وبینار آنلاین که در قالب یک جلسه و در یک روز خاص برگزار می شود.',
        icon: Icons.videocam_outlined,
        details:
            'وبینار ساده ترین شکل از برگزاری و ارائه محتوا هست کافی است وبینار خود را ایجاد کنید و در روز مشخص از طریق لینک های مربوطه وارد اتاق آنلاین شده و محتوا های مورد نظر خود را ارائه کنید. توجه داشته باشید شما امکان تعریف سخنران دیگری به عنوان ارائه دهنده را نیز دارید.',
        useCases: [
          'برای یک دوره آنلاین دو ساعته',
          'برای یک کارگاه آموزشی',
          'برای یک همایش یک روزه یک جلسه ای',
          'برای یک کلاس آنلاین',
        ],
      ),
      _TypeOption(
        title: 'وبینار چندجلسه‌ای',
        shortDesc:
            'مجموعه وبیناری که در چند جلسهٔ متوالی و با سرفصل‌های مستقل برگزار می‌شود.',
        icon: Icons.desktop_windows_outlined,
        details:
            'در این نوع، وبینار شما در چند جلسه تعریف می‌شود و برای هر جلسه می‌توانید زمان، سخنران و محتوای مجزا تعیین کنید. شرکت‌کنندگان لینک ورود تمام جلسات را دریافت می‌کنند.',
        useCases: [
          'برای یک دورهٔ آموزشی چند هفته‌ای',
          'برای سری وبینارهای تخصصی',
          'برای کلاس‌های آنلاین مستمر',
        ],
      ),
      _TypeOption(
        title: 'رویداد حضوری',
        shortDesc:
            'رویدادی که به‌صورت حضوری و در یک مکان فیزیکی مشخص برگزار می‌شود.',
        icon: Icons.place_outlined,
        details:
            'رویداد حضوری با تعریف مکان، ظرفیت و بلیت‌فروشی ساخته می‌شود؛ شرکت‌کنندگان پس از ثبت‌نام، کد ورود به رویداد را دریافت می‌کنند.',
        useCases: [
          'برای یک همایش حضوری',
          'برای نمایشگاه یا گردهمایی',
          'برای کارگاه آموزشی حضوری',
        ],
      ),
      _TypeOption(
        title: 'رویداد حضوری و آنلاین',
        shortDesc:
            'رویدادی هم‌زمان در محل حضوری و به‌صورت آنلاین برگزار می‌شود.',
        icon: Icons.gps_fixed_outlined,
        details:
            'این نوع رویداد ترکیبی از حضور فیزیکی و پخش آنلاین است؛ هم مخاطب حضوری و هم مخاطب آنلاین می‌تواند در رویداد شما شرکت کند.',
        useCases: [
          'برای همایش‌های ترکیبی (هیبرید)',
          'برای وبینارهایی با میزبان حضوری',
          'برای رویدادهای شبکه‌سازی ملی',
        ],
      ),
    ],
  ),
  _Category(
    label: 'دوره',
    types: [
      _TypeOption(
        title: 'دوره ویدیویی',
        shortDesc:
            'دوره‌ای خودخوان با مجموعه ویدیوی آموزش‌دیده و آزمون پایان دوره.',
        icon: Icons.play_circle_outline_rounded,
        details:
            'ویدیوها، فایل‌ها و تکالیف دوره را بارگذاری کنید؛ مخاطب در هر زمانی به آن دسترسی دارد و روند یادگیری‌اش پیگیری می‌شود.',
        useCases: [
          'برای آموزش skill محور',
          'برای مرور پیش‌نیازها',
          'برای بازآموزی',
        ],
      ),
      _TypeOption(
        title: 'دوره زنده',
        shortDesc:
            'دوره‌ای با کلاس‌های زندهٔ وبیناری و حضور مدرس در زمان مشخص.',
        icon: Icons.live_tv_rounded,
        details:
            'کلاس‌های دوره در ساعات مشخص به‌صورت زنده برگزار می‌شود و مخاطب امکان پرسش و پاسخ مستقیم با مدرس را دارد.',
        useCases: [
          'برای کلاس‌های زبان',
          'برای مشاورهٔ گروهی',
          'برای بوت‌کمپ‌های شغلی',
        ],
      ),
      _TypeOption(
        title: 'دوره ترکیبی',
        shortDesc: 'ترکیب محتوای خودخوان و جلسات زنده در یک بستهٔ آموزشی.',
        icon: Icons.blur_circular_rounded,
        details:
            'مخاطب ابتدا پیش‌نیازها را به‌صورت خودخوان می‌گذراند و سپس در جلسات زنده شرکت می‌کند؛ مناسب آموزش‌های پروژه‌محور.',
        useCases: [
          'برای دوره‌های پروژه‌محور',
          'برای آموزش‌های حرفه‌ای',
          'برای گواهینامه‌دار کردن',
        ],
      ),
      _TypeOption(
        title: 'کارگاه عملی',
        shortDesc:
            'کارگاه کوتاه‌مدت و تمرین‌محور با خروجی مشخص برای شرکت‌کننده.',
        icon: Icons.build_circle_outlined,
        details:
            'در کارگاه عملی، تمرکز روی انجام دادن است؛ شرکت‌کنندگان در همان جلسه تمرین انجام می‌دهند و بازخورد دریافت می‌کنند.',
        useCases: [
          'برای کارگاه‌های هنری',
          'برای تمرین‌های فنی',
          'برای شبیه‌سازی محیط کار',
        ],
      ),
    ],
  ),
  _Category(
    label: 'مشاوره',
    types: [
      _TypeOption(
        title: 'مشاوره تلفنی',
        shortDesc: 'جلسهٔ مشاورهٔ کوتاه با هماهنگی وقت و گفت‌وگوی تلفنی.',
        icon: Icons.call_outlined,
        details:
            'مخاطب وقت مشاوره را رزرو می‌کند و در زمان مقرر تماس تلفنی برقرار می‌شود؛ مناسب مشاوره‌های سریع و کوتاه.',
        useCases: [
          'برای پیش‌گفت‌وگوی کوتاه',
          'برای ارزیابی اولیه',
          'برای پیگیری نتیجه',
        ],
      ),
      _TypeOption(
        title: 'مشاوره تصویری',
        shortDesc: 'جلسهٔ مشاورهٔ حضوری‌مانند در اتاق تصویری آنلاین.',
        icon: Icons.videogame_asset_outlined,
        details:
            'مشاوره در اتاق تصویری اختصاصی برگزار می‌شود؛ امکان ارسال فایل، اشتراک صفحه و ضبط جلسه هم فراهم است.',
        useCases: ['برای مشاورهٔ تخصصی', 'برای منتورینگ', 'برای جلسهٔ دونفره'],
      ),
      _TypeOption(
        title: 'مشاوره حضوری',
        shortDesc: 'جلسهٔ مشاوره در محل مشخص با رزرو نوبت.',
        icon: Icons.people_outline_rounded,
        details:
            'مخاطب با انتخاب زمان و مکان، نوبت مشاورهٔ حضوری می‌گیرد و در صورت نیاز پرداخت آنلاین انجام می‌دهد.',
        useCases: [
          'برای دفاتر مشاوره',
          'برای کلینیک‌ها',
          'برای جلسات خانوادگی',
        ],
      ),
      _TypeOption(
        title: 'مشاوره متنی',
        shortDesc: 'گفت‌وگوی متنی نامتقارن با ثبت سؤال و پاسخ گام‌به‌گام.',
        icon: Icons.chat_bubble_outline_rounded,
        details:
            'سوالات در چت متنی ثبت می‌شوند و مشاور در بازهٔ زمانی توافق‌شده پاسخ می‌دهد؛ مناسب پرسش‌های ثبت‌شده و قابل مرور.',
        useCases: [
          'برای جمع‌بندی پرسش‌ها',
          'برای پشتیبانی تخصصی',
          'برای مشاوره کم‌هزینه',
        ],
      ),
    ],
  ),
  _Category(
    label: 'اتاق',
    types: [
      _TypeOption(
        title: 'اتاق وبینار',
        shortDesc: 'اتاق آنلاین برگزاری وبینار با سخنران و شرکت‌کننده.',
        icon: Icons.meeting_room_outlined,
        details:
            'اتاق وبینار میزبان سخنرانان و شرکت‌کنندگان است؛ مدیریت میکروفون، چت و اشتراک صفحه از همان اتاق انجام می‌شود.',
        useCases: [
          'برای برگزاری وبینار',
          'برای کلاس آنلاین',
          'برای وبینار داخلی',
        ],
      ),
      _TypeOption(
        title: 'اتاق مشاوره',
        shortDesc: 'اتاق خصوصی گفت‌وگوی تصویری یک‌به‌یک.',
        icon: Icons.room_preferences_outlined,
        details:
            'اتاق مشاوره فقط به مشاور و مراجع اجازه ورود می‌دهد و برای گفت‌وگوهای محرمانه بهینه شده است.',
        useCases: [
          'برای جلسهٔ خصوصی',
          'برای ارزیابی‌ها',
          'برای پیگیری‌های کوتاه',
        ],
      ),
      _TypeOption(
        title: 'اتاق جلسات',
        shortDesc: 'اتاق چندنفره برای جلسات کاری و گروهی.',
        icon: Icons.groups_outlined,
        details:
            'برای جلسات کاری تیمی با ظرفیت بیشتر؛ امکان زمان‌بندی، دعوت‌نامه و صورت‌جلسه در آن وجود دارد.',
        useCases: [
          'برای جلسات تیمی',
          'برای جلسهٔ هیئت‌مدیره',
          'برای بازنگری پروژه',
        ],
      ),
      _TypeOption(
        title: 'اتاق ضبط',
        shortDesc: 'اتاق اختصاصی ضبط و استریم محتوای ویدیویی.',
        icon: Icons.sensors_rounded,
        details:
            'اتاق ضبط برای تولید محتوای ویدیویی و پخش زندهٔ باکیفیت طراحی شده و امکان ضبط خودکار را دارد.',
        useCases: ['برای ضبط ویدیو', 'برای پخش زنده', 'برای ساخت محتوای دوره'],
      ),
    ],
  ),
];

// ============================================================
// 📄 صفحهٔ میزبان — فقط Route داخل شل + باز شدن خودکار Modal
// (طبق اسپک: هیچ Dashboard/محتوایی پشت دیالوگ ساخته نمی‌شود)
// ============================================================

class ProgramTypeSelectorView extends StatefulWidget {
  const ProgramTypeSelectorView({super.key});

  @override
  State<ProgramTypeSelectorView> createState() =>
      _ProgramTypeSelectorViewState();
}

class _ProgramTypeSelectorViewState extends State<ProgramTypeSelectorView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showProgramTypeSelectorDialog(context);
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.palette.scaffoldBackground,
        body: const SizedBox.expand(),
      ),
    );
  }
}

/// ورودی استاندارد برای باز کردن از هر جای پنل.
/// با `loadCourseTypes` تب «دوره» از نوع‌های واقعی بک‌اند ساخته می‌شود.
/// `courseOnly` (جریان ایجاد دوره): انواع ثابت از کد نمایش داده می‌شوند
/// و در صورت وجود loader، شناسهٔ API به گزینه وصل می‌شود.
/// نتیجه: انتخاب کاربر (عنوان + شناسه/کلید نوع) یا null در صورت انصراف.
Future<ProgramTypeSelection?> showProgramTypeSelectorDialog(
  BuildContext context, {
  Future<List<ProgramTypeApiOption>> Function()? loadCourseTypes,
  bool courseOnly = false,
}) {
  final dialog = ProgramTypeSelectorDialog(
    loadCourseTypes: loadCourseTypes,
    courseOnly: courseOnly,
  );
  if (!DialogKit.isDesktopShell(context)) {
    return showMobileDialog<ProgramTypeSelection>(context, dialog);
  }
  return DialogKit.show<ProgramTypeSelection>(context, (_) => dialog);
}

/// نگاشت عنوان نوع برنامه به کلید `CourseType.type` در API دوره‌ها؛
/// انواع مشاوره/اتاق معادل دوره ندارند → null (فرم نوع را از کاربر می‌گیرد).
String? courseTypeKeyForProgramTitle(String title) {
  for (final t in kStaticCourseTypes) {
    if (t.title == title) return t.code;
  }
  const map = <String, String>{
    'وبینار یک جلسه ای': 'webinar',
    'وبینار چندجلسه‌ای': 'webinar',
    'رویداد حضوری': 'offline',
    'رویداد حضوری و آنلاین': 'hybrid_webinar',
    'دوره ویدیویی': 'online',
    'دوره زنده': 'webinar',
    'دوره ترکیبی': 'hybrid_webinar',
    'کارگاه عملی': 'workshop',
    'آموزش آنلاین': 'online',
    'آموزش حضوری': 'offline',
    'آموزش ترکیبی': 'hybrid_webinar',
    'کارگاه آموزشی': 'workshop',
  };
  return map[title];
}

// ============================================================
// 🪟 دیالوگ واحد — «برنامه ات چیه؟»
// ============================================================

class ProgramTypeSelectorDialog extends StatefulWidget {
  const ProgramTypeSelectorDialog({
    super.key,
    this.loadCourseTypes,
    this.courseOnly = false,
  });

  /// در صورت ارائه، تب «دوره» به‌جای داده استاتیک از بک‌اند پر می‌شود
  final Future<List<ProgramTypeApiOption>> Function()? loadCourseTypes;

  /// حالت «ایجاد دوره»: فقط نوع‌های واقعی API؛ بدون تب‌های استاتیک
  final bool courseOnly;

  @override
  State<ProgramTypeSelectorDialog> createState() =>
      _ProgramTypeSelectorDialogState();
}

class _ProgramTypeSelectorDialogState extends State<ProgramTypeSelectorDialog> {
  int _categoryIndex = 0;
  int _typeIndex = 0;

  List<ProgramTypeApiOption> _apiTypes = const [];
  bool _apiLoading = false;
  bool _apiFailed = false;

  @override
  void initState() {
    super.initState();
    if (widget.courseOnly || widget.loadCourseTypes != null) {
      _fetchCourseTypes();
    }
  }

  void _fetchCourseTypes() {
    final loader = widget.loadCourseTypes;
    if (loader == null) {
      setState(() {
        _apiLoading = false;
        _apiFailed = true;
      });
      return;
    }
    setState(() {
      _apiLoading = true;
      _apiFailed = false;
    });
    loader()
        .then((value) {
          if (!mounted) return;
          setState(() {
            _apiTypes = value;
            _apiLoading = false;
            _apiFailed = false;
          });
        })
        .catchError((Object _) {
          if (!mounted) return;
          setState(() {
            _apiLoading = false;
            _apiFailed = true;
          });
        });
  }

  // ── تب «دوره»: انواع ثابت (+ شناسه API در صورت لود موفق) ─────
  List<_Category> get _categories {
    if (widget.courseOnly) {
      return [_Category(label: 'دوره', types: _staticCourseTypeOptions)];
    }
    final options = _courseTypeOptionsFromApi;
    if (options.isEmpty) return _kCategories;
    return [
      for (final c in _kCategories)
        if (c.label == 'دوره') _Category(label: c.label, types: options) else c,
    ];
  }

  List<_TypeOption> get _staticCourseTypeOptions {
    final byKey = {for (final o in _apiTypes) o.key: o};
    return [
      for (final t in kStaticCourseTypes)
        _TypeOption(
          title: t.title,
          shortDesc: t.shortDesc,
          icon: t.icon,
          details: t.details,
          useCases: t.useCases,
          apiId: byKey[t.code]?.id,
          typeKey: t.code,
        ),
    ];
  }

  List<_TypeOption> get _courseTypeOptionsFromApi {
    if (_apiTypes.isEmpty) return _staticCourseTypeOptions;
    final byKey = {for (final o in _apiTypes) o.key: o};
    // اگر API همان انواع ثابت را برگرداند، از تعریف استاتیک استفاده کن
    final matched = [
      for (final t in kStaticCourseTypes)
        if (byKey.containsKey(t.code))
          _TypeOption(
            title: t.title,
            shortDesc: t.shortDesc,
            icon: t.icon,
            details: t.details,
            useCases: t.useCases,
            apiId: byKey[t.code]!.id,
            typeKey: t.code,
          ),
    ];
    if (matched.isNotEmpty) return matched;
    return [
      for (final o in _apiTypes)
        _TypeOption(
          title: o.title,
          shortDesc: staticCourseTypeByCode(o.key)?.shortDesc ??
              'نوع ثبت‌شده در سامانه',
          icon: staticCourseTypeByCode(o.key)?.icon ?? Icons.school_outlined,
          details: staticCourseTypeByCode(o.key)?.details ?? '',
          useCases: staticCourseTypeByCode(o.key)?.useCases ?? const [],
          apiId: o.id,
          typeKey: o.key,
        ),
    ];
  }

  _Category get _category => _categories[_categoryIndex];

  _TypeOption get _selected {
    final types = _category.types;
    final safeIndex = _typeIndex.clamp(0, types.length - 1);
    return types[safeIndex];
  }

  void _close() => Navigator.of(context).pop(null);

  void _submit() => Navigator.of(context).pop(
    ProgramTypeSelection(
      title: _selected.title,
      courseTypeId: _selected.apiId,
      courseTypeKey: _selected.typeKey ??
          courseTypeKeyForProgramTitle(_selected.title),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (!DialogKit.isDesktopShell(context)) {
      return _buildMobile(context);
    }
    final palette = context.palette;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: KitModal(
        title: widget.courseOnly ? 'نوع دوره را انتخاب کنید' : 'برنامه ات چیه؟',
        headerLeading: const KitLeadingIcon(
          icon: Icons.menu_book_rounded,
          size: 34,
          iconSize: 17,
        ),
        titleFontSize: 13,
        titleColor: _kHeaderText,
        titleFontWeight: FontWeight.w600,
        onClose: _close,
        width: _kModalWidth,
        height: _kModalHeight,
        headerHeight: _kHeaderH,
        footerHeight: _kFooterH,
        bodyPadding: const EdgeInsets.fromLTRB(_kHPadding, 22, _kHPadding, 14),
        footerPadding: const EdgeInsets.symmetric(horizontal: _kHPadding),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.courseOnly) _buildTabs(palette),
            if (!widget.courseOnly) const SizedBox(height: 22),
            _buildTypeCards(palette),
          ],
        ),
        footer: Row(
          children: [
            Expanded(
              child: Text(
                'اگر سوال بیشتری درباره رویداد، دوره یا مشاوره داری با '
                'پشتیبان ما از طریق چت آنلاین ارتباط بگیرید!!',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: _kHelpText,
                  height: 1.7,
                ),
              ),
            ),
            const SizedBox(width: 16),
            KitPrimaryButton(
              label: 'ایجاد ${_selected.title}',
              width: 0,
              height: 43,
              radius: 5,
              fontSize: 13,
              background: palette.primary500,
              onPressed: _submit,
            ),
            const SizedBox(width: 16),
            KitSecondaryButton(
              label: 'انصراف',
              width: 0,
              height: 43,
              radius: 5,
              fontSize: 13,
              background: _kSecondaryBg,
              foregroundColor: _kSecondaryText,
              onPressed: _close,
            ),
          ],
        ),
      ),
    );
  }

  // ── حالت «ایجاد دوره»: لودینگ / خطای واقعی با تلاش مجدد (بدون داده جعلی) ──
  Widget _courseOnlyStatus(Palette palette) {
    if (_apiLoading) {
      return const SizedBox(
        height: 240,
        child: Center(
          child: SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }
    return SizedBox(
      height: 240,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _apiFailed ? Icons.cloud_off_rounded : Icons.category_outlined,
              size: 38,
              color: palette.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              _apiFailed
                  ? 'نوع‌های دوره از سرور دریافت نشد.\n'
                        'اتصال خود را بررسی کنید و دوباره تلاش کنید.'
                  : 'هنوز هیچ نوع دوره‌ای در سامانه ثبت نشده است.\n'
                        'ابتدا از بخش «انواع دوره» نوع اضافه کنید، سپس دوباره تلاش کنید.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                height: 1.9,
                color: palette.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            KitSecondaryButton(
              label: 'تلاش مجدد',
              icon: Icons.refresh_rounded,
              width: 0,
              height: 40,
              fontSize: 13,
              onPressed: _fetchCourseTypes,
            ),
          ],
        ),
      ),
    );
  }

  // ── ۲. تب‌های دسته‌بندی ───────────────────────────────────────

  Widget _buildTabs(Palette palette) {
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: SizedBox(
          width: constraints.maxWidth < 550 ? constraints.maxWidth : 550,
          height: 63,
          child: Container(
            decoration: BoxDecoration(
              color: palette.dialogBackground,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: _kTabBorder),
            ),
            padding: const EdgeInsets.all(3),
            child: Row(
              children: [
                for (var i = 0; i < _categories.length; i++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _categoryIndex = i;
                        _typeIndex = 0;
                      }),
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        decoration: BoxDecoration(
                          color: i == _categoryIndex
                              ? _kActiveTabBg
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(26),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _categories[i].label,
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 12,
                            fontWeight: i == _categoryIndex
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: i == _categoryIndex
                                ? palette.primary500
                                : _kTabIdleText,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── موبایل: شیت پایین + کارت‌های عمودی/دو ستونه ───────────────

  Widget _buildMobile(BuildContext context) {
    final palette = context.palette;
    final title =
        widget.courseOnly ? 'نوع دوره را انتخاب کنید' : 'برنامه ات چیه؟';
    final hasTypes = _category.types.isNotEmpty;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: palette.dialogBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.92,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.outlineVariant,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 4, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: palette.onSurface,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _close,
                        icon: Icon(
                          Icons.close_rounded,
                          color: palette.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!widget.courseOnly) _buildTabs(palette),
                        if (!widget.courseOnly) const SizedBox(height: 16),
                        _buildTypeCards(palette),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'اگر سوال بیشتری درباره رویداد، دوره یا مشاوره داری '
                        'با پشتیبان ما از طریق چت آنلاین ارتباط بگیرید.',
                        style: TextStyle(
                          fontFamily: DialogKit.font,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          height: 1.6,
                          color: palette.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: KitPrimaryButton(
                          label: hasTypes
                              ? 'ایجاد ${_selected.title}'
                              : 'انتخاب نوع',
                          width: double.infinity,
                          height: 46,
                          radius: 8,
                          fontSize: 14,
                          background: palette.primary500,
                          onPressed: hasTypes ? _submit : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: KitSecondaryButton(
                          label: 'انصراف',
                          width: double.infinity,
                          height: 46,
                          radius: 8,
                          fontSize: 14,
                          onPressed: _close,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── ۳. کارت‌های انتخاب نوع برنامه ────────────────────────────

  Widget _buildTypeCards(Palette palette) {
    final types = _category.types;
    if (_apiLoading && types.isEmpty) {
      return const SizedBox(
        height: 96,
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720;
        if (wide) {
          return Row(
            children: [
              for (var i = 0; i < types.length; i++) ...[
                if (i > 0) SizedBox(width: types.length > 4 ? 10 : 20),
                Expanded(
                  child: _TypeCard(
                    option: types[i],
                    selected: i == _typeIndex,
                    palette: palette,
                    onTap: () => setState(() => _typeIndex = i),
                  ),
                ),
              ],
            ],
          );
        }
        const gap = 12.0;
        final cols = constraints.maxWidth >= 480 ? 3 : 2;
        final cardW = (constraints.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < types.length; i++)
              SizedBox(
                width: cardW,
                child: _TypeCard(
                  option: types[i],
                  selected: i == _typeIndex,
                  palette: palette,
                  onTap: () => setState(() => _typeIndex = i),
                ),
              ),
          ],
        );
      },
    );
  }

}

// ============================================================
// 🧩 اجزای داخلی
// ============================================================

typedef Palette = AppColorPalette;

/// کارت انتخاب نوع برنامه (۴ عدد در یک ردیف)
class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.option,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final _TypeOption option;
  final bool selected;
  final Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 178,
        decoration: BoxDecoration(
          color: palette.dialogBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? palette.primary500 : _kCardBorderSoft,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: palette.primary500.withValues(alpha: 0.12),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ]
              : const [],
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _TwoToneIcon(
              icon: option.icon,
              gray: palette.onSurfaceVariant,
              accent: palette.primary500,
            ),
            const SizedBox(height: 16),
            Text(
              option.title,
              maxLines: 2,
              softWrap: true,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _kCardText,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// آیکن خطی دو-لحن: بالا خاکستری، پایین لهجهٔ آبی (بدون Emoji)
class _TwoToneIcon extends StatelessWidget {
  const _TwoToneIcon({
    required this.icon,
    required this.gray,
    required this.accent,
  });

  final IconData icon;
  final Color gray;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: ShaderMask(
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [gray, gray, accent, accent],
          stops: const [0, 0.62, 0.62, 1],
        ).createShader(rect),
        child: Icon(icon, size: 48, color: Colors.white),
      ),
    );
  }
}

