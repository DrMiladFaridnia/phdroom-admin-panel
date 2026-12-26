// lib/app/pages/regions/components/_subscription_assign_field.dart
/*
 * انتخابگر «اشتراک سازمان» + «منوهای مجاز» — همان چیزی که در فرم ایجاد/ویرایش
 * مرکز و منطقه کنار نام و لوگو می‌نشیند.
 *
 * سه قاعده از سرور اینجا تکرار می‌شود تا ادمین چیز بی‌نتیجه انتخاب نکند:
 * ۱) اشتراک مرکز و منطقه فقط از «مدیریت کل» (center=-1، region=0) ساخته
 *    می‌شود؛ برای بقیهٔ دامنه‌ها کل ردیف پنهان است (سرور هم ۴۰۳ می‌دهد).
 * ۲) فهرست از پلن‌هایی است که سرور برای همین مخاطب قابل‌فروش می‌دهد —
 *    افزودنی‌ها پایهٔ اشتراک نیستند.
 * ۳) اعطا بعد از ذخیرهٔ موفق سازمان انجام می‌شود، با id همان رکورد تازه؛
 *    در «ایجاد» تا قبل از پاسخ سرور id‌ای وجود ندارد.
 *
 * «منوهای مجاز» هم همین‌جا نوشته می‌شود: فهرست روی خودِ اشتراک می‌نشیند و
 * هر منویی که بیرونش بماند، برای آن سازمان نه دیده می‌شود نه قابل عملیات.
 * تا وقتی فهرستی ثبت نشده هیچ رفتاری عوض نمی‌شود، پس کادر باید «ثبت‌نشده» را
 * از «هیچ» جدا نشان دهد.
 */

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/models/menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/menu_service.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';

/// حالتِ انتخابگر + اعطا؛ خودِ دیالوگ فقط این را می‌سازد و در `_submit`
/// `grant(...)` را صدا می‌زند.
class OrgGrantController extends ChangeNotifier {
  OrgGrantController({SubscriptionAdminService? service, MenuService? menus})
    : _service = service ?? SubscriptionAdminService(),
      _menus = menus ?? MenuService();

  final SubscriptionAdminService _service;
  final MenuService _menus;

  List<PlanModel> _plans = const [];
  /// پلن تازه‌ای که ادمین در این نشست انتخاب کرده. null یعنی دست نزده.
  int? _planId;
  /// اشتراک پایهٔ فعالِ همین سازمان (فقط ویرایش).
  int? _activePlanId;
  String? _activePlanTitle;
  bool _loading = true;
  String? _loadError;

  List<PlanModel> get plans => _plans;
  int? get planId => _planId;
  int? get activePlanId => _activePlanId;
  String? get activePlanTitle => _activePlanTitle;

  /// مقداری که دراپ‌داون نشان می‌دهد: انتخاب این نشست، وگرنه اشتراک فعال.
  int? get displayPlanId => _planId ?? _activePlanId;
  bool get loading => _loading;
  String? get loadError => _loadError;

  Future<void>? _pending;
  String? _loadedAudience;

  // ---------------- منوهای مجاز ----------------
  /// دامنهٔ نشست؛ endpoint ادمین بی‌center_id/region_id پاسخ نمی‌دهد.
  int? _centerId;
  int? _regionId;

  /// پاسخ سرور؛ null یعنی «هنوز فهرستی ثبت نشده» (با [] قاطی نشود).
  List<int>? _declared;

  /// انتخاب ادمین؛ null یعنی دست نزده — پس چیزی هم نمی‌فرستیم.
  List<int>? _menuIds;

  List<ParentChoice>? _options;
  bool _menusLoading = false;
  bool _phdRoomPresetSelected = false;
  String? _menusError;
  String? _menusLoadedFor;

  /// دامنهٔ نشست را از ویجت می‌گیرد (build بی‌صدا مقدار می‌نویسد، notify نه).
  void setScope(int? centerId, int? regionId) {
    if (_centerId == centerId && _regionId == regionId) return;
    _centerId = centerId;
    _regionId = regionId;
  }

  List<int> get menuIds => _menuIds ?? _declared ?? const [];
  bool get menusTouched => _menuIds != null;

  /// آیا همین حالا وتو فعال است؟ (فهرست ثبت‌شدهٔ سرور یا انتخاب این نشست)
  bool get menusRestricted => _declared != null || _menuIds != null;

  bool get menusLoading => _menusLoading;
  String? get menusError => _menusError;

  /// پلن فقط وقتی «تغییر» است که با اشتراک فعال فرق داشته باشد.
  bool get planChanged => _planId != null && _planId != _activePlanId;

  /// «چیزی برای ثبت هست؟» — همان چیزی که دیالوگ بعد از ذخیره با آن درخواست
  /// می‌فرستد؛ فهرست منو بدون پلن تازه هم مسیر خودش را دارد.
  bool get hasChanges => planChanged || _menuIds != null;

  /// سه حالتِ سرور را سه جور می‌نویسد، وگرنه ادمین «ثبت‌نشده» را «هیچ» می‌پندارد.
  String get menusSummary {
    if (_declared == null && _menuIds == null) return 'همهٔ منوها (محدود نشده)';
    final n = menuIds.length;
    if (n == 0) return 'هیچ منویی مجاز نیست';
    return _phdRoomPresetSelected
        ? 'پیش‌فرض PhDRoom · ${DialogKit.fa(n)} منوی مجاز'
        : '${DialogKit.fa(n)} منوی مجاز';
  }

  /// خواندن هنوز تمام نشده؟ تست و فراخوان می‌توانند همین را await کنند.
  Future<void> get ready => _pending ?? Future<void>.value();

  /// یک بار برای هر مخاطب؛ دوباره‌خوانیِ همان مخاطب (rebuild یا
  /// didUpdateWidget) درخواست تازه نمی‌فرستد.
  Future<void> load(String audienceType) {
    if (_loadedAudience == audienceType) return ready;
    _loadedAudience = audienceType;
    final future = _fetch(audienceType);
    _pending = future;
    return future;
  }

  Future<void> _fetch(String audienceType) async {
    _loading = true;
    _loadError = null;
    notifyListeners();
    try {
      final all = await _service.listPlans(
        centerId: _centerId,
        regionId: _regionId,
      );
      _plans = [
        for (final p in all)
          if (p.audienceType == audienceType && !p.isAddon) p,
      ];
    } catch (e) {
      _plans = const [];
      _loadError = describeError(e);
    }
    _loading = false;
    notifyListeners();
  }

  void select(int? id) {
    // برگشت به همان اشتراک فعال یعنی تغییری نیست و اعطای دوباره نمی‌رود.
    final next = (id == null || id == _activePlanId) ? null : id;
    if (next == _planId) return;
    _planId = next;
    notifyListeners();
  }

  String? _activeLoadedFor;

  /// اشتراک پایهٔ فعال سازمان را برای پیش‌نمایشِ ویرایش می‌خواند.
  Future<void> loadActivePlan(String audienceType, Object? owner) async {
    final ownerId = _idOf(owner);
    if (ownerId == null) return;
    final key = '$audienceType:$ownerId';
    if (_activeLoadedFor == key) return;
    _activeLoadedFor = key;
    try {
      final active = await _service.activeOrgSubscription(
        audienceType: audienceType,
        ownerId: ownerId,
        centerId: _centerId,
        regionId: _regionId,
      );
      _activePlanId = active.planId;
      _activePlanTitle = active.title;
    } catch (_) {
      _activePlanId = null;
      _activePlanTitle = null;
    }
    notifyListeners();
  }

  /// خواندن فهرست ثبت‌شده — فقط برای سازمانی که id دارد («ویرایش»);
  /// در «ایجاد» هنوز اشتراکی نیست که چیزی ثبت شده باشد.
  Future<void> loadMenus(String audienceType, Object? owner) async {
    final ownerId = _idOf(owner);
    if (ownerId == null) return;
    final key = '$audienceType:$ownerId';
    if (_menusLoadedFor == key) return;
    _menusLoadedFor = key;
    _menusLoading = true;
    _menusError = null;
    notifyListeners();
    try {
      final grant = await _service.scopeMenus(
        audienceType: audienceType,
        ownerId: ownerId,
        centerId: _centerId,
        regionId: _regionId,
      );
      // انتخابِ انجام‌شدهٔ ادمین را پاسخ سرور بازنویسی نمی‌کند.
      _declared = grant.declared;
    } catch (e) {
      _menusError = describeError(e);
    }
    _menusLoading = false;
    notifyListeners();
  }

  /// رجیستری منوها — همان ترتیب درختیِ سرور، یک‌بار خوانده و نگه داشته می‌شود.
  /// `null` یعنی خطا؛ دیالوگ با فهرست خالی باز نمی‌شود.
  Future<List<ParentChoice>?> menuOptions() async {
    final cached = _options;
    if (cached != null) return cached;
    _menusLoading = true;
    _menusError = null;
    notifyListeners();
    List<ParentChoice> rows;
    try {
      rows = await _menus.getParentChoices(
        centerId: _centerId,
        regionId: _regionId,
        withFallback: false,
      );
    } catch (e) {
      _menusError = describeError(e);
      rows = const [];
    }
    _menusLoading = false;
    if (_menusError != null) {
      notifyListeners();
      return null; // خطا → دیالوگ باز نمی‌شود و چیزی کش نمی‌شود
    }
    _options = [
      for (final r in rows)
        if (r.id != null) r,
    ];
    notifyListeners();
    return _options;
  }

  void pickMenus(Iterable<int> ids) {
    final next = (ids.toSet().toList())..sort();
    final wasPreset = _phdRoomPresetSelected;
    _phdRoomPresetSelected = false;
    if (_menuIds != null && _menuIds!.join(',') == next.join(',')) {
      if (wasPreset) notifyListeners();
      return;
    }
    _menuIds = next;
    notifyListeners();
  }

  /// Explicit selection only. The normal manual picker can override it.
  Future<void> applyPhdRoomDefaults() async {
    if (_menusLoading) return;
    _menusLoading = true;
    _menusError = null;
    notifyListeners();
    try {
      final preset = await _service.phdRoomDefaults(
        centerId: _centerId,
        regionId: _regionId,
      );
      final raw = preset['menu_ids'];
      if (raw is! List || raw.isEmpty ||
          raw.any((v) => v is! num || v <= 0)) {
        throw const FormatException('پیش‌فرض منوها آماده نیست');
      }
      final selected = raw.map((v) => (v as num).toInt()).toSet().toList()..sort();
      _menuIds = selected;
      _phdRoomPresetSelected = true;
      // Refresh menu choices before any subsequent manual adjustment.
      _options = null;
    } catch (e) {
      _menusError = describeError(e);
    } finally {
      _menusLoading = false;
      notifyListeners();
    }
  }

  /// `owner` همان مدلِ مرکز/منطقه است (از پاسخ سرور یا رکورد ویرایش).
  /// `null` یعنی خطایی نبود — یا چیزی انتخاب نشده بود.
  Future<String?> grant({
    required String audienceType,
    required Object? owner,
  }) async {
    final plan = _planId;
    final ownerId = _idOf(owner);
    if ((plan == null || plan == _activePlanId) && !menusTouched) return null;
    if (ownerId == null) return 'شناسهٔ سازمان مشخص نشد.';
    try {
      if (plan != null) {
        await _service.grantSubscription(
          audienceType: audienceType,
          ownerId: ownerId,
          planId: plan,
          menuIds: menusTouched ? menuIds : null,
          centerId: _centerId,
          regionId: _regionId,
        );
      } else {
        // پلن تازه‌ای نیست: فقط فهرستِ اشتراک(های) فعال همین دامنه عوض می‌شود.
        await _service.setScopeMenus(
          audienceType: audienceType,
          ownerId: ownerId,
          menuIds: menuIds,
          centerId: _centerId,
          regionId: _regionId,
        );
      }
      return null;
    } catch (e) {
      return describeError(e);
    }
  }

  static int? _idOf(Object? owner) {
    if (owner == null) return null;
    final id = (owner as dynamic).id;
    if (id is int) return id;
    return int.tryParse('$id');
  }
}

String describeError(Object e) =>
    e is CommerceApiException ? e.message : 'خطا در ارتباط با سرور';

class SubscriptionAssignField extends StatefulWidget {
  const SubscriptionAssignField({
    super.key,
    required this.audienceType,
    required this.controller,
    this.owner,
    this.label = 'اشتراک سازمان',
    this.menusLabel = 'منوهای مجاز',
  });

  /// 'CENTER' | 'REGION'
  final String audienceType;
  final OrgGrantController controller;
  final String label;
  final String menusLabel;

  /// رکورد مرکز/منطقه در حالت «ویرایش»؛ `null` یعنی هنوز ساخته نشده.
  final Object? owner;

  @override
  State<SubscriptionAssignField> createState() =>
      _SubscriptionAssignFieldState();
}

class _SubscriptionAssignFieldState extends State<SubscriptionAssignField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_rebuild);
    WidgetsBinding.instance.addPostFrameCallback((_) => _read());
  }

  @override
  void didUpdateWidget(covariant SubscriptionAssignField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_rebuild);
      widget.controller.addListener(_rebuild);
    }
    if (oldWidget.controller != widget.controller ||
        oldWidget.owner != widget.owner) {
      _read();
    }
  }

  /// دامنهٔ نشست پیش از هر درخواست نوشته می‌شود؛ endpointهای ادمین بی‌
  /// `center_id`/`region_id` پاسخ نمی‌دهند.
  void _read() {
    final center = Provider.of<CenterProvider?>(context, listen: false);
    widget.controller.setScope(center?.centerId, center?.regionId);
    widget.controller.load(widget.audienceType);
    widget.controller.loadMenus(widget.audienceType, widget.owner);
    widget.controller.loadActivePlan(widget.audienceType, widget.owner);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _pickMenus() async {
    final controller = widget.controller;
    final options = await controller.menuOptions();
    // خطای رجیستری در همان کادر خوانده می‌شود؛ دیالوگ با فهرست خالی باز نمی‌شود.
    if (!mounted || options == null) return;
    final picked = await showOrgMenuPickerDialog(
      context,
      options: options,
      initial: controller.menuIds,
      restricted: controller.menusRestricted,
    );
    if (picked != null) controller.pickMenus(picked);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final controller = widget.controller;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.workspace_premium_outlined,
              size: 16,
              color: p.primary500,
            ),
            const SizedBox(width: 6),
            Text(
              widget.label,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: p.primary500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (controller.loading)
          Text(
            'در حال خواندن پلن‌ها…',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              color: p.onSurfaceVariant,
            ),
          )
        else if (controller.loadError != null)
          Text(
            controller.loadError!,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              color: p.error,
            ),
          )
        else
          if (widget.owner != null) ...[
            Text(
              controller.activePlanTitle == null
                  ? 'اشتراک فعالی ثبت نشده.'
                  : 'اشتراک فعال: ${controller.activePlanTitle}',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: controller.activePlanTitle == null
                    ? p.onSurfaceVariant
                    : p.onSurface,
              ),
            ),
            const SizedBox(height: 8),
          ],
          DropdownButtonFormField<int>(
            key: ValueKey(
              'org-plan-${controller.activePlanId}-${controller.planId}',
            ),
            initialValue: controller.displayPlanId,
            isExpanded: true,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 15,
              color: p.onSurface,
            ),
            decoration: InputDecoration(
              hintText: controller.plans.isEmpty
                  ? 'پلن قابل اعطایی وجود ندارد'
                  : 'بدون اشتراک',
              hintStyle: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14,
                color: p.onSurfaceVariant,
              ),
              filled: true,
              fillColor: p.inputBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.outline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.outline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.primary500, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
            ),
            items: [
              if (controller.activePlanId != null &&
                  !controller.plans.any((p) => p.id == controller.activePlanId))
                DropdownMenuItem(
                  value: controller.activePlanId,
                  child: Text(controller.activePlanTitle ?? 'اشتراک فعال'),
                ),
              for (final plan in controller.plans)
                DropdownMenuItem(value: plan.id, child: Text(plan.title)),
            ],
            onChanged: controller.plans.isEmpty
                ? null
                : (v) => controller.select(v),
          ),
        const SizedBox(height: 4),
        Text(
          'انتخاب نکردن یعنی همین اشتراک فعال بماند. انتخاب پلن دیگر، اشتراک '
          'قبلی را غیرفعال و پلن تازه را فعال می‌کند. سقف کاربر، متقاضی، نقش '
          'و مرکز از پلن جدید حساب می‌شود و مصرف واقعی صفر نمی‌شود.',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            color: p.onSurfaceVariant,
          ),
        ),

        const SizedBox(height: 14),
        Row(
          children: [
            Icon(Icons.menu_open_rounded, size: 16, color: p.primary500),
            const SizedBox(width: 6),
            Text(
              widget.menusLabel,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: p.primary500,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: controller.menusLoading ? null : _pickMenus,
              child: const Text('انتخاب…'),
            ),
          ],
        ),
        if (widget.audienceType == 'REGION') ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: const ValueKey('phdroom-institute-defaults'),
              onPressed: controller.menusLoading
                  ? null
                  : controller.applyPhdRoomDefaults,
              icon: const Icon(Icons.auto_awesome_outlined, size: 18),
              label: const Text('پیش‌فرض PhDRoom'),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'منوهای آموزش و مدیر مؤسسه خودکار انتخاب می‌شوند؛ می‌توانید بعداً آنها را ویرایش کنید.',
            style: TextStyle(
              fontFamily: 'Vazirmatn', fontSize: 12, color: p.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
        ],
        InkWell(
          onTap: controller.menusLoading ? null : _pickMenus,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: p.inputBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: controller.menusError != null ? p.error : p.outline,
              ),
            ),
            child: Row(
              children: [
                Expanded(child: Text(_menusText(controller))),
                const Icon(
                  Icons.keyboard_arrow_left_rounded,
                  size: 20,
                  color: DialogKit.muted,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'منویی که در این فهرست نباشد، برای این سازمان دیده نمی‌شود و هیچ '
          'عملیاتی روی آن باز نیست. انتخابِ فهرست، جایگزین فهرست قبلی می‌شود.',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            color: p.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  String _menusText(OrgGrantController controller) {
    if (controller.menusLoading) return 'در حال خواندن فهرست…';
    if (controller.menusError != null) return controller.menusError!;
    return controller.menusSummary;
  }
}

/// چندانتخابیِ منوها. رجیستری سرور به همان ترتیب درختی می‌آید، پس والد
/// همیشه بالای فرزندش است و ادمین سلسله‌مراتب را از دست نمی‌دهد.
/// خروجی `Set<int>` است؛ `null` یعنی انصراف — فهرست دست‌نخورده می‌ماند.
Future<Set<int>?> showOrgMenuPickerDialog(
  BuildContext context, {
  required List<ParentChoice> options,
  required List<int> initial,
  required bool restricted,
}) {
  final formKey = GlobalKey<_OrgMenuPickerBodyState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<Set<int>>(
    context,
    title: 'منوهای مجاز',
    subtitle: restricted
        ? 'فهرستِ انتخابی جایگزین فهرست ثبت‌شده می‌شود.'
        : 'هنوز فهرستی ثبت نشده؛ همهٔ منوها باز هستند.',
    icon: Icons.menu_open_rounded,
    width: 560,
    height: 660,
    body: _OrgMenuPickerBody(
      key: formKey,
      options: options,
      initial: initial,
      busy: busy,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ثبت فهرست',
        onPressed: () => formKey.currentState?.submit(),
      ),
    ],
  );
}

class _OrgMenuPickerBody extends StatefulWidget {
  const _OrgMenuPickerBody({
    super.key,
    required this.options,
    required this.initial,
    required this.busy,
  });

  final List<ParentChoice> options;
  final List<int> initial;
  final ValueNotifier<bool> busy;

  @override
  State<_OrgMenuPickerBody> createState() => _OrgMenuPickerBodyState();
}

class _OrgMenuPickerBodyState extends State<_OrgMenuPickerBody> {
  final TextEditingController _search = TextEditingController();
  // فقط شناسه‌هایی که در رجیستری فعلی منو هستند؛ idهای حذف‌شده از
  // فهرست کهنهٔ اشتراک نباید موقع «ثبت» دوباره به سرور برگردند.
  late final Set<int> _picked = {
    for (final id in widget.initial)
      if (widget.options.any((o) => o.id == id)) id,
  };

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void submit() {
    if (widget.busy.value) return;
    Navigator.of(context, rootNavigator: true).pop(_picked);
  }

  List<ParentChoice> get _rows {
    final q = _search.text.trim();
    if (q.isEmpty) return widget.options;
    return [
      for (final o in widget.options)
        if (o.label.contains(q) || o.title.contains(q)) o,
    ];
  }

  void _setAll(Iterable<int> ids) => setState(() {
    _picked
      ..clear()
      ..addAll(ids);
  });

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final total = widget.options.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _search,
          style: const TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 13,
            color: DialogKit.labelDark,
          ),
          onChanged: (_) => setState(() {}),
          decoration: kitInputDecoration(context, hintText: 'جستجوی منو…')
              .copyWith(
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: DialogKit.muted,
                ),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 38,
                  minHeight: 38,
                ),
              ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              '${DialogKit.fa(_picked.length)} از ${DialogKit.fa(total)} منو',
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: DialogKit.labelMuted,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => _setAll([
                for (final o in widget.options)
                  if (o.id != null) o.id!,
              ]),
              child: const Text('همه'),
            ),
            TextButton(
              onPressed: () => _setAll(const []),
              child: const Text('هیچ'),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Expanded(
          child: rows.isEmpty
              ? const Center(
                  child: Text(
                    'منویی با این نام یافت نشد',
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 12.5,
                      color: DialogKit.muted,
                    ),
                  ),
                )
              : Material(
                  // کیت مودال بک‌گراندش را با DecoratedBox می‌کشد؛ بی‌این
                  // Material، جوهرِ چک‌باکس‌ها زیر همان باکس پنهان می‌شود.
                  type: MaterialType.transparency,
                  child: ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (context, i) {
                      final row = rows[i];
                      final id = row.id!;
                      return CheckboxListTile(
                        value: _picked.contains(id),
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            _picked.add(id);
                          } else {
                            _picked.remove(id);
                          }
                        }),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        title: Text(
                          row.label,
                          style: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: DialogKit.labelDark,
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
