// lib/app/widgets/topbar/_center_selection_button.dart
//
// دکمهٔ «تنظیم مرکز» در هدر + دیالوگ انتخاب مرکز/منطقه.
// ظاهر دیالوگ از همان کیت مشترک دیالوگ‌های پنل ساخته می‌شود که
// «ایجاد تخفیف» و «اطلاعات تخفیف» استفاده می‌کنند (`showAdminDialog`
// → KitModal روی دسکتاپ / شیت موبایل): هدر آیکون‌دار + کارت‌های
// خلاصهٔ رنگی + KitNotice + کارت بخش (KitSectionCard) + کارت گزینه
// (AdminChoiceCard) و فوتر با دکمه‌های استاندارد کیت.
// خودِ دکمهٔ هدر یک چیپ تک‌لایه است (بدون مربع تودرتو) — قد ۴۰ و
// گوشهٔ ۱۲ — هم‌اندازهٔ کاشی خانه در ابتدای نوار — با کاشی آیکن
// گرادیانی به رنگ همان مرکز/منطقه (تم اختصاصی از بک‌اند)، نام گزینه
// و یک فلش جمع‌شونده؛ زیر ۷۶۹px (همان جایی که نوار ۵۶ پیکسلی می‌شود)
// به آیکن تنها می‌رسد.

part of '_topbar.dart';

// ============================================================
// CenterSelectionButton
// ============================================================
class CenterSelectionButton extends StatefulWidget {
  const CenterSelectionButton({super.key, this.iconOnly = false});

  /// در هدر فقط آیکن واضح نشان داده می‌شود (بدون برچسب متنی).
  final bool iconOnly;

  @override
  State<CenterSelectionButton> createState() => _CenterSelectionButtonState();
}

class _CenterSelectionButtonState extends State<CenterSelectionButton> {
  bool _isLoading = false;
  bool _initialized = false;

  // 📐 هم‌خانوادهٔ کاشی خانه در همان نوار: قد ۴۰، گوشهٔ ۱۲.
  static const double _chipHeight = 40;
  static const double _chipRadius = 12;
  static const double _iconTile = 28;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadOptions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectionProvider = Provider.of<CenterSelectionProvider>(context);
    final busy = _isLoading || selectionProvider.isLoading;
    final selected = selectionProvider.selectedOption;
    final label = selected?.title ?? 'تنظیم مرکز';
    // رنگ تم همان گزینه (hex بک‌اند) — هویت رنگی دکمه را می‌سازد.
    final tint = selected == null
        ? context.primary500
        : selectionColor(context, selected);
    // زیرِ همان نقطه‌ای که تاپ‌بار از ۷۰ به ۵۶ پیکسل می‌افتد نوار شلوغ است،
    // پس نام حذف می‌شود و فقط آیکن می‌ماند (در Tooltip خوانده می‌شود).
    final narrow = MediaQuery.sizeOf(context).width < 768;

    // اگر کاربر فقط یک دامنه دارد اصلاً دکمه دیده نشود.
    if (selectionProvider.isInitialized &&
        !busy &&
        !selectionProvider.hasMultiple) {
      return const SizedBox.shrink();
    }

    if (widget.iconOnly) {
      final theme = Theme.of(context);
      final cs = theme.colorScheme;
      return IconButton(
        tooltip: busy ? 'در حال بارگذاری…' : 'تغییر مرکز',
        onPressed: busy ? null : () => _showSelectionDialog(context),
        style: IconButton.styleFrom(
          backgroundColor: cs.primary.withValues(alpha: 0.07),
          foregroundColor: cs.primary,
        ),
        icon: busy
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: cs.primary,
                ),
              )
            : const Icon(Icons.swap_horiz_rounded),
      );
    }

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 4),
      child: Tooltip(
        message: busy ? 'در حال بارگذاری…' : label,
        waitDuration: const Duration(milliseconds: 350),
        child: Material(
          // چیپ تک‌لایه: یک سطح رنگ + یک حلقه؛ خبری از کادر تودرتو نیست.
          color: context.surfaceContainerLow,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_chipRadius),
            side: BorderSide(color: tint.withValues(alpha: 0.30)),
          ),
          child: InkWell(
            onTap: busy ? null : () => _showSelectionDialog(context),
            child: SizedBox(
              height: _chipHeight,
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: 6,
                  end: narrow ? 6 : 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _levelTile(tint, busy, selected),
                    if (!narrow) ...[
                      const SizedBox(width: 9),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 170),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: selected == null
                                ? context.onSurfaceVariant
                                : context.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.expand_more_rounded,
                        size: 18,
                        color: context.onSurfaceVariant,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// کاشی آیکن: گرادیان نرم به رنگ گزینه + آیکن سطح دسترسی
  /// (سراسری / منطقه / مرکز). هنگام بارگذاری اسپینر همان رنگ.
  Widget _levelTile(Color tint, bool busy, SelectionOption? selected) {
    return Container(
      width: _iconTile,
      height: _iconTile,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tint.withValues(alpha: 0.22), tint.withValues(alpha: 0.08)],
        ),
        border: Border.all(color: tint.withValues(alpha: 0.25)),
      ),
      child: busy
          ? Padding(
              padding: const EdgeInsets.all(6.5),
              child: CircularProgressIndicator(strokeWidth: 2, color: tint),
            )
          : Icon(
              selected?.icon ?? Icons.swap_horiz_rounded,
              size: 15,
              color: tint,
            ),
    );
  }

  void _loadOptions() {
    if (_initialized) return;
    _initialized = true;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    // ✅ متقاضی نباید گزینه‌های مرکز ادمین را بارگذاری کند
    if ((authProvider.userType == 'customer')) return;

    final selectionProvider = Provider.of<CenterSelectionProvider>(
      context,
      listen: false,
    );
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    setState(() => _isLoading = true);

    selectionProvider
        .loadOptions(
          currentCenterId: centerProvider.centerId,
          currentRegionId: centerProvider.regionId,
        )
        .then((_) {
          if (mounted) setState(() => _isLoading = false);
        })
        .catchError((e) {
          if (mounted) setState(() => _isLoading = false);
        });
  }

  Future<void> _showSelectionDialog(BuildContext context) async {
    final selectionProvider = Provider.of<CenterSelectionProvider>(
      context,
      listen: false,
    );

    if (selectionProvider.options.isEmpty) {
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );
      setState(() => _isLoading = true);
      await selectionProvider.loadOptions(
        currentCenterId: centerProvider.centerId,
        currentRegionId: centerProvider.regionId,
      );
      if (mounted) setState(() => _isLoading = false);
    }

    if (selectionProvider.options.isEmpty) return;
    if (!mounted) return;

    await showCenterSelectionDialog(
      this.context,
      options: selectionProvider.options,
      current: selectionProvider.selectedOption,
      onSelected: (option) => _handleSelection(this.context, option),
    );
  }

  void _handleSelection(BuildContext context, SelectionOption option) async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    // رنگ تم قبل از اولین await خوانده می‌شود (context بعد از await امن نیست).
    final primaryFallback = context.primary;
    final selectionProvider = Provider.of<CenterSelectionProvider>(
      context,
      listen: false,
    );
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);
    final themeProvider = Provider.of<DynamicThemeProvider>(
      context,
      listen: false,
    );
    final brandProvider = Provider.of<BrandProvider>(context, listen: false);
    final sidebarProvider = Provider.of<SidebarMenuProvider>(
      context,
      listen: false,
    );

    try {
      final (finalCenterId, finalRegionId) = centerRegionIdsFor(option);

      final result = await selectionProvider.selectOption(
        option: option,
        nextUrl: '/dashboard',
        centerId: finalCenterId,
        regionId: finalRegionId,
      );

      if (result['success']) {
        final token = result['token'];

        centerProvider.setCenter(
          centerId: finalCenterId,
          regionId: finalRegionId,
          token: token,
        );

        applyOptionTheme(themeProvider, primaryFallback, option);
        applyOptionBrand(brandProvider, option);

        await sidebarProvider.loadMenus(
          centerId: finalCenterId,
          regionId: finalRegionId,
        );

        if (mounted) {
          setState(() => _isLoading = false);

          context.go(adminSafeRedirect(result['redirect_url']));
        }
      } else {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['error'] ?? 'خطا در تغییر مرکز'),
              backgroundColor: Theme.of(context).colorScheme.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا: ${e.toString()}'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}

// ============================================================
// 🧰 ابزار مشترک (هم برای دکمهٔ هدر، هم برای نگهبان اجباری)
// ============================================================

/// مرکز/منطقهٔ نهایی هر گزینه — منطق یکسانی برای هر دو مسیر فراخوانی.
(int, int) centerRegionIdsFor(SelectionOption option) {
  if (option.isGlobal) return (-1, 0);
  if (option.isRegion) return (-1, option.regionId);
  // مرکز: region واقعی را نگه دار (نه -1 ثابت) تا منو/perm با URC جور شود.
  if (option.isCenter) {
    final region = option.regionId > 0 ? option.regionId : -1;
    return (option.centerId, region);
  }
  return (-1, 0);
}

/// رنگ تم آن گزینه (hex بک‌اند) با fallback روی رنگ تم جاری.
Color selectionColor(BuildContext context, SelectionOption option) =>
    _hexColor(option.primaryColor, context.primary);

Color _hexColor(String? hex, Color fallback) {
  final normalized = (hex ?? '').replaceAll('#', '').trim();
  if (normalized.isEmpty) return fallback;
  final digits = normalized.length == 6 ? 'FF$normalized' : normalized;
  final parsed = int.tryParse(digits, radix: 16);
  return parsed == null ? fallback : Color(parsed);
}

/// رنگ پویای پنل را با گزینهٔ انتخاب‌شده هم‌خانواده می‌کند.
/// [fallback] رنگ تم جاری است (باید قبل از await خوانده شود).
void applyOptionTheme(
  DynamicThemeProvider themeProvider,
  Color fallback,
  SelectionOption option,
) {
  final hex = option.primaryColor;
  if (hex == null || hex.isEmpty) {
    themeProvider.resetToDefault();
    return;
  }
  themeProvider.updatePrimaryColor(_hexColor(hex, fallback));
}

/// نام و لوگوی تب مرورگر را با گزینهٔ انتخاب‌شده هم‌تراز می‌کند.
void applyOptionBrand(BrandProvider brand, SelectionOption option) {
  if (option.isGlobal) {
    brand.applyGlobal();
    return;
  }
  brand.applyBrand(
    name: option.title.trim().isEmpty
        ? (option.isRegion ? 'موسسه' : 'مرکز')
        : option.title.trim(),
    logoUrl: MediaUrl.resolve(option.logoUrl),
    primaryColor: option.primaryColor,
    centerId: option.isCenter ? option.centerId : -1,
    regionId: option.isRegion
        ? option.regionId
        : (option.isCenter ? option.regionId : -1),
    source: option.type,
  );
}

// ============================================================
// 🪟 دیالوگ انتخاب مرکز / منطقه — روی Shell مشترک دیالوگ‌ها
// ============================================================

Future<void> showCenterSelectionDialog(
  BuildContext context, {
  required List<SelectionOption> options,
  SelectionOption? current,
  required ValueChanged<SelectionOption> onSelected,

  /// حالت اجباری (نگهبان ورود): دکمهٔ انصراف ندارد و بستن با ضربدر
  /// فقط یادآوری می‌کند که باید یک گزینه انتخاب شود.
  bool mandatory = false,
}) {
  final pending = ValueNotifier<SelectionOption?>(null);
  final busy = ValueNotifier<bool>(false);

  void close() => Navigator.of(context, rootNavigator: true).pop();

  void apply() {
    final option = pending.value;
    if (option == null || busy.value) return;
    close();
    onSelected(option);
  }

  return showAdminDialog<void>(
    context,
    title: 'انتخاب مرکز / موسسه',
    subtitle:
        current?.title ??
        (mandatory
            ? 'برای ورود، مرکز یا موسسهٔ کاری‌تان را مشخص کنید'
            : 'مرکز یا موسسهٔ کاری‌تان را تغییر دهید'),
    icon: Icons.swap_horiz_rounded,
    width: 640,
    height: 680,
    onClose: mandatory
        ? () => ToastService().showWarningGlobal('ابتدا یک گزینه را انتخاب کنید')
        : close,
    body: _CenterSelectionBody(
      options: options,
      current: current,
      pending: pending,
      mandatory: mandatory,
    ),
    actions: [
      if (!mandatory) ...[
        KitSecondaryButton(label: 'انصراف', onPressed: close),
        const SizedBox(width: 10),
      ],
      ListenableBuilder(
        listenable: Listenable.merge([pending, busy]),
        builder: (ctx, _) => AdminPrimaryButton(
          busy: busy,
          enabled: pending.value != null,
          label: 'اعمال و ورود',
          icon: Icons.login_rounded,
          onPressed: apply,
        ),
      ),
    ],
  ).whenComplete(() {
    pending.dispose();
    busy.dispose();
  });
}

class _CenterSelectionBody extends StatefulWidget {
  const _CenterSelectionBody({
    required this.options,
    required this.current,
    required this.pending,
    required this.mandatory,
  });

  final List<SelectionOption> options;
  final SelectionOption? current;
  final ValueNotifier<SelectionOption?> pending;
  final bool mandatory;

  @override
  State<_CenterSelectionBody> createState() => _CenterSelectionBodyState();
}

class _CenterSelectionBodyState extends State<_CenterSelectionBody> {
  /// منطقه‌هایی که لیست مراکز زیرمجموعه‌شان باز شده.
  final Set<int> _expanded = <int>{};

  void _pick(SelectionOption option) {
    widget.pending.value = option;
    setState(() {});
  }

  void _toggle(int id) {
    setState(() {
      if (!_expanded.add(id)) _expanded.remove(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final globals = widget.options.where((o) => o.isGlobal).toList();
    final regions = widget.options.where((o) => o.isRegion).toList();
    final centers = widget.options.where((o) => o.isCenter).toList();

    // shrinkWrap الزامی است: روی موبایل شلِ ادمین بدنه را داخل
    // SingleChildScrollView می‌گذارد؛ ListView بدون shrinkWrap ارتفاع
    // نامحدود می‌گیرد، شیت خالی می‌ماند و فقط هالهٔ barrier دیده می‌شود.
    // روی دسکتاپ هم KitModal بدنه را در Expanded می‌گذارد و با
    // shrinkWrap + Clamping اسکرولِ داخلی درست کار می‌کند.
    return ListView(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(),
      children: [
        KitNotice(
          title: 'راهنمای انتخاب',
          message: widget.mandatory
              ? 'یک گزینه را انتخاب کنید و «اعمال و ورود» را بزنید — تا آن لحظه وارد هیچ مرکزی نشده‌اید.'
              : 'یک گزینه را انتخاب کنید و «اعمال و ورود» را بزنید؛ تا آن لحظه مرکز فعلی تغییر نمی‌کند.',
        ),
        if (globals.isNotEmpty) ...[
          const SizedBox(height: 14),
          _sectionCard(
            icon: Icons.public_rounded,
            title: 'دسترسی سراسری',
            children: [for (final o in globals) _choice(o)],
          ),
        ],
        if (regions.isNotEmpty) ...[
          const SizedBox(height: 14),
          _sectionCard(
            icon: Icons.location_city_rounded,
            title: 'موسسه‌ها',
            children: [
              for (final region in regions)
                _regionBlock(
                  region,
                  centers
                      .where((c) => c.regionId == region.regionId)
                      .toList(),
                ),
            ],
          ),
        ],
        // اگر کاربر منطقه‌ای در دسترس ندارد، مراکز مستقیم لیست می‌شوند.
        if (regions.isEmpty && centers.isNotEmpty) ...[
          const SizedBox(height: 14),
          _sectionCard(
            icon: Icons.business_center_rounded,
            title: 'مراکز',
            children: [for (final o in centers) _choice(o)],
          ),
        ],
        const SizedBox(height: 4),
      ],
    );
  }

  /// کارت بخش با هدر آیکن‌دار — همان KitSectionCard دیالوگ‌های جزئیات.
  Widget _sectionCard({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return KitSectionCard(
      icon: icon,
      title: title,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              children[i],
            ],
          ],
        ),
      ),
    );
  }

  /// کارت گزینه — همان AdminChoiceCard فرم «ایجاد تخفیف».
  /// تیک فقط و فقط به خودِ همان گزینه می‌خورد (نه والدش) — کلید
  /// مقایسه در `_sameOption` ساخته می‌شود.
  Widget _choice(SelectionOption option, {int nestedCenters = 0}) {
    final tint = selectionColor(context, option);
    return AdminChoiceCard(
      choice: AdminChoice(
        label: option.title,
        description: _describe(option, nestedCenters: nestedCenters),
        icon: option.icon,
        tint: tint,
        tintPale: tint.withValues(alpha: 0.10),
      ),
      selected: _sameOption(widget.pending.value, option),
      onTap: () => _pick(option),
    );
  }

  /// 🎯 هویت یکتای یک گزینه = نوع + جفت (مرکز، منطقه).
  /// `id` به‌تنهایی کافی نیست: idهای جدول منطقه با idهای جدول مرکز
  /// از دو تابلوی جدا می‌آیند و می‌توانند برابر باشند (منطقهٔ ۳ و
  /// مرکز ۳). با مقایسهٔ id خالص، انتخاب یک مرکزِ زیرمجموعه تیک
  /// کارتِ والدش (همان منطقه) را هم روشن می‌کرد — پس کلید سطح‌دار.
  bool _sameOption(SelectionOption? a, SelectionOption? b) {
    if (a == null || b == null) return false;
    if (a.type != b.type) return false;
    final (aCenter, aRegion) = centerRegionIdsFor(a);
    final (bCenter, bRegion) = centerRegionIdsFor(b);
    return aCenter == bCenter && aRegion == bRegion;
  }

  String _describe(SelectionOption option, {int nestedCenters = 0}) {
    if (option.isGlobal) return 'همهٔ موسسه‌ها و مراکز زیر نظر شما';
    if (option.isRegion) {
      return nestedCenters == 0
          ? 'حوزهٔ موسسه'
          : '${DialogKit.fa(nestedCenters)} مرکز زیرمجموعه';
    }
    final role = option.role;
    return (role == null || role.isEmpty) ? 'مجموعهٔ تحت پوشش' : 'نقش: $role';
  }

  /// بلوک یک منطقه: کارت انتخاب + فلش بازشو + مراکز زیرمجموعه.
  Widget _regionBlock(SelectionOption region, List<SelectionOption> nested) {
    final open = _expanded.contains(region.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _choice(region, nestedCenters: nested.length)),
            if (nested.isNotEmpty)
              IconButton(
                onPressed: () => _toggle(region.id),
                tooltip: open ? 'بستن مراکز' : 'نمایش مراکز این موسسه',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  open
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 22,
                  color: context.onSurfaceVariant,
                ),
              ),
          ],
        ),
        if (nested.isNotEmpty)
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional.topStart,
            child: open
                ? Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 22,
                      top: 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < nested.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          _choice(nested[i]),
                        ],
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
      ],
    );
  }
}
