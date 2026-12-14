// دیالوگ یکپارچه ساخت/مدیریت بازی — استایل زنده مثل تخفیف و بخش گردونه.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/games_admin_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/campaign_appearance_form.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/fa_number_field.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/games/pages/game_fx.dart';
import 'package:smart_admin_app/shared/wheel/pages/wheel_appearance.dart';
import 'package:smart_admin_app/app/admin/features/shop_admin/pages/games_visual_editors.dart';

/// ساخت بازی جدید — برمی‌گرداند id.
Future<int?> showGameCreateDialog(BuildContext context) {
  final formKey = GlobalKey<_GameSpecsFormState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<int>(
    context,
    title: 'بازی جدید',
    subtitle: 'نوع را انتخاب کنید و مشخصات را کامل کنید',
    icon: Icons.sports_esports_outlined,
    width: 720,
    height: 760,
    body: _GameSpecsForm(key: formKey, busy: busy),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        width: 110,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ساخت بازی',
        icon: Icons.add_rounded,
        onPressed: () => formKey.currentState?.submitCreate(),
      ),
    ],
  ).whenComplete(busy.dispose);
}

/// مدیریت کامل: مشخصات + قطعات جایزه + تاریخچه.
Future<bool?> showGameManageDialog(
  BuildContext context, {
  required int gameId,
}) {
  final hostKey = GlobalKey<_GameManageHostState>();
  final busy = ValueNotifier<bool>(false);
  final tab = ValueNotifier<int>(0);
  return showAdminDialog<bool>(
    context,
    title: 'مدیریت بازی',
    subtitle: 'مشخصات، جوایز و تاریخچه در یکجا',
    icon: Icons.tune_rounded,
    width: 860,
    height: 780,
    body: _GameManageHost(
      key: hostKey,
      gameId: gameId,
      busy: busy,
      tab: tab,
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        width: 110,
        onPressed: () =>
            Navigator.of(context, rootNavigator: true).pop(true),
      ),
      const SizedBox(width: 10),
      ValueListenableBuilder<int>(
        valueListenable: tab,
        builder: (context, step, _) {
          if (step != 0) return const SizedBox.shrink();
          return AdminPrimaryButton(
            busy: busy,
            label: 'ذخیره مشخصات',
            icon: Icons.check_rounded,
            onPressed: () => hostKey.currentState?.saveSpecs(),
          );
        },
      ),
    ],
  ).whenComplete(() {
    busy.dispose();
    tab.dispose();
  });
}

// =============================================================================

class _GameTypeOpt {
  const _GameTypeOpt(this.code, this.label, this.hint, this.icon);
  final String code;
  final String label;
  final String hint;
  final IconData icon;
}

const _kGameTypes = <_GameTypeOpt>[
  _GameTypeOpt(GameTypes.slot, 'ماشین شانس', 'سه حلقه نماد', Icons.view_week_rounded),
  _GameTypeOpt(GameTypes.mystery, 'صندوق شانسی', 'انتخاب یک صندوق', Icons.inventory_2_rounded),
  _GameTypeOpt(GameTypes.nine, 'نه کارت', 'برگرداندن کارت', Icons.grid_view_rounded),
  _GameTypeOpt(GameTypes.dice, 'مسیر و تاس', 'حرکت روی خانه', Icons.casino_rounded),
  _GameTypeOpt(GameTypes.wheel, 'گردونه شانس', 'چرخش قطاع', Icons.album_rounded),
];

class _PrizeOpt {
  const _PrizeOpt(
    this.code,
    this.label,
    this.icon, {
    this.amountLabel = '',
    this.needsAmount = false,
    this.needsReference = false,
    this.isMoney = false,
    this.refLabel = '',
    this.note = '',
  });

  final String code;
  final String label;
  final IconData icon;
  final String amountLabel;
  final bool needsAmount;
  final bool needsReference;
  final bool isMoney;
  final String refLabel;
  final String note;
}

const _kPrizes = <_PrizeOpt>[
  _PrizeOpt(
    'NOTHING',
    'بدون جایزه',
    Icons.sentiment_neutral_rounded,
    note: 'سرور چیزی اهدا نمی‌کند؛ فقط ظاهر این قطعه دیده می‌شود.',
  ),
  _PrizeOpt(
    'DISCOUNT',
    'کد تخفیف',
    Icons.local_offer_outlined,
    amountLabel: 'مقدار تخفیف',
    needsAmount: true,
    note:
        'برای برنده یک کوپن شخصی ساخته می‌شود و در «تخفیف‌های من» می‌آید. '
        'تا ۱۰۰ = درصد، بیشتر = مبلغ ثابت (تومان).',
  ),
  _PrizeOpt(
    'WALLET_CREDIT',
    'شارژ کیف‌پول',
    Icons.account_balance_wallet_outlined,
    amountLabel: 'مبلغ (تومان)',
    needsAmount: true,
    isMoney: true,
    note: 'مبلغ واقعاً به کیف‌پول مشتری واریز می‌شود؛ سقف برنده را مشخص کنید.',
  ),
  _PrizeOpt(
    'COURSE',
    'دوره رایگان',
    Icons.school_outlined,
    needsReference: true,
    refLabel: 'دوره آموزشی',
    note: 'برنده به‌صورت رایگان در دورهٔ انتخاب‌شده ثبت‌نام می‌شود.',
  ),
  _PrizeOpt(
    'SUBSCRIPTION',
    'اشتراک',
    Icons.workspace_premium_outlined,
    needsReference: true,
    refLabel: 'پلن اشتراک',
    note: 'پلن اشتراک فعال برای برنده خرید/فعال می‌شود.',
  ),
  _PrizeOpt(
    'ADDON',
    'افزودنی',
    Icons.add_box_outlined,
    needsReference: true,
    refLabel: 'پلن افزودنی',
    note: 'افزودنی روی اشتراک مشتری اضافه می‌شود.',
  ),
  _PrizeOpt(
    'POINTS',
    'امتیاز',
    Icons.stars_rounded,
    amountLabel: 'تعداد امتیاز',
    needsAmount: true,
    note: 'امتیاز به دفتر امتیاز مشتری اضافه می‌شود.',
  ),
  _PrizeOpt(
    'FREE_SPIN',
    'شانس دوباره',
    Icons.autorenew_rounded,
    amountLabel: 'تعداد شانس',
    needsAmount: true,
    note: 'یک یا چند شانس بازی واقعی به مشتری داده می‌شود.',
  ),
  _PrizeOpt(
    'PHYSICAL',
    'جایزه فیزیکی',
    Icons.card_giftcard_rounded,
    note: 'اهدای خودکار ندارد؛ وضعیت «در انتظار تحویل» ثبت می‌شود.',
  ),
];

_PrizeOpt _prizeOf(String code) =>
    _kPrizes.firstWhere((p) => p.code == code, orElse: () => _kPrizes.first);

Color _prizeTint(BuildContext context, String code) => switch (code) {
      'WALLET_CREDIT' => context.success,
      'DISCOUNT' => context.warning,
      'POINTS' => context.info,
      'FREE_SPIN' => context.primary,
      'PHYSICAL' => context.pink,
      'COURSE' => context.purpleColor,
      'SUBSCRIPTION' || 'ADDON' => context.brandSecondary,
      _ => context.onSurfaceVariant,
    };

Future<List<TaxonomyOption>> _loadPrizeRefs(String code) async {
  if (code == 'COURSE') {
    final r = await CourseService().getAllCourses();
    final rows = r['data'];
    if (rows is! List) return const [];
    return [
      for (final c in rows.whereType<Course>())
        if (c.isActive) TaxonomyOption(value: c.id, label: c.title),
    ];
  }
  if (code == 'SUBSCRIPTION' || code == 'ADDON') {
    final addon = code == 'ADDON';
    final plans = await SubscriptionAdminService().listPlans();
    return [
      for (final p in plans)
        if (p.isActive && (p.planType == 'ADDON') == addon)
          TaxonomyOption(value: p.id, label: '${p.title} (${p.code})'),
    ];
  }
  return const [];
}

// =============================================================================

class _GameManageHost extends StatefulWidget {
  const _GameManageHost({
    super.key,
    required this.gameId,
    required this.busy,
    required this.tab,
  });

  final int gameId;
  final ValueNotifier<bool> busy;
  final ValueNotifier<int> tab;

  @override
  State<_GameManageHost> createState() => _GameManageHostState();
}

class _GameManageHostState extends State<_GameManageHost> {
  final _api = GamesAdminService();
  final _specsKey = GlobalKey<_GameSpecsFormState>();
  GameModel? _game;
  List<GamePrizeSlotModel> _slots = const [];
  List<GamePlayLogModel> _plays = const [];
  bool _loading = true;
  String _error = '';
  int _step = 0;

  List<String> _stepLabels(String gameType) => [
        'مشخصات',
        _PieceTheme.of(gameType).stepLabel,
        'تاریخچه',
      ];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final game = await _api.detail(widget.gameId);
      final slots = await _api.listSlots(widget.gameId);
      List<GamePlayLogModel> plays = const [];
      try {
        plays = (await _api.listPlays(widget.gameId)).results;
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _game = game;
        _slots = slots;
        _plays = plays;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is CommerceApiException ? e.message : 'خطا در دریافت بازی';
      });
    }
  }

  Future<void> saveSpecs() => _specsKey.currentState?.submitUpdate() ?? Future.value();

  void _goto(int i) {
    setState(() => _step = i);
    widget.tab.value = i;
  }

  Future<void> _editSlot({
    GamePrizeSlotModel? slot,
    int? index,
    String? cellType,
  }) async {
    final ok = await showGameSlotDialog(
      context,
      gameId: widget.gameId,
      existing: slot,
      gameType: _game?.gameType ?? '',
      presetSlotIndex: index,
      presetCellType: cellType,
    );
    if (ok == true) _reload();
  }

  Future<void> _resizeDice(int side) async {
    final game = _game;
    if (game == null) return;
    final rules = Map<String, dynamic>.from(game.rules);
    rules['cells_per_side'] = side.clamp(3, 10);
    try {
      await _api.update(game.id, {'rules_config': rules});
      await _reload();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e is CommerceApiException ? e.message : 'تغییر اندازه نشد'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error.isNotEmpty || _game == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error.isEmpty ? 'بازی یافت نشد' : _error),
            const SizedBox(height: 12),
            KitSecondaryButton(label: 'تلاش دوباره', onPressed: _reload),
          ],
        ),
      );
    }
    final game = _game!;
    final accent = gameTypeColor(context, game.gameType);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GameHeroBanner(game: game, accent: accent, slotCount: _slots.length),
        const SizedBox(height: 12),
        AdminWizardSteps(
          labels: _stepLabels(game.gameType),
          current: _step,
          onTap: _goto,
        ),
        const SizedBox(height: 10),
        Expanded(
          child: switch (_step) {
            0 => _GameSpecsForm(
                key: _specsKey,
                busy: widget.busy,
                existing: game,
                onSaved: () async {
                  await _reload();
                  if (!mounted) return;
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(content: Text('مشخصات ذخیره شد')),
                  );
                },
              ),
            1 => GameVisualSlotsEditor(
                game: game,
                slots: _slots,
                onOpen: ({slot, index, cellType}) => _editSlot(
                  slot: slot,
                  index: index,
                  cellType: cellType,
                ),
                onDiceSide: _resizeDice,
                onAdd: () => _editSlot(
                  index: _slots.length,
                ),
              ),
            _ => _PlaysPane(plays: _plays),
          },
        ),
      ],
    );
  }
}

class _GameHeroBanner extends StatelessWidget {
  const _GameHeroBanner({
    required this.game,
    required this.accent,
    required this.slotCount,
  });

  final GameModel game;
  final Color accent;
  final int slotCount;

  @override
  Widget build(BuildContext context) {
    final piece = _PieceTheme.of(game.gameType);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [
            accent.withValues(alpha: 0.18),
            accent.withValues(alpha: 0.04),
            context.surfaceContainerLow,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(gameTypeIcon(game.gameType), color: accent, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  game.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.onSurface,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${gameTypeFa(game.gameType, game.gameTypeLabel)} · کد ${game.code}',
                  style: TextStyle(
                    color: context.onSurfaceVariant,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          _MiniStat(
            label: piece.noun,
            value: NumberHelper.toPersian(slotCount),
            color: accent,
          ),
          const SizedBox(width: 8),
          _MiniStat(
            label: 'وضعیت',
            value: game.isActive ? 'فعال' : 'خاموش',
            color: game.isActive ? context.success : context.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: context.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================

class _GameSpecsForm extends StatefulWidget {
  const _GameSpecsForm({
    super.key,
    required this.busy,
    this.existing,
    this.onSaved,
  });

  final ValueNotifier<bool> busy;
  final GameModel? existing;
  final Future<void> Function()? onSaved;

  @override
  State<_GameSpecsForm> createState() => _GameSpecsFormState();
}

class _GameSpecsFormState extends State<_GameSpecsForm> {
  final _api = GamesAdminService();
  late final TextEditingController _title;
  late final TextEditingController _code;
  late final TextEditingController _desc;
  late final TextEditingController _start;
  late final TextEditingController _end;
  late final TextEditingController _maxC;
  late final TextEditingController _maxD;
  late final TextEditingController _campaign;
  late final TextEditingController _boxCount;
  late final TextEditingController _pickCount;
  late final TextEditingController _matchCount;
  late final TextEditingController _cellsSide;
  late String _type;
  late bool _featured;
  late bool _active;
  String _error = '';

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final g = widget.existing;
    final now = DateTime.now();
    _title = TextEditingController(text: g?.title ?? '');
    _code = TextEditingController(text: g?.code ?? '');
    _desc = TextEditingController(text: g?.description ?? '');
    _start = TextEditingController(text: _iso(g?.startsAt?.toLocal() ?? now));
    _end = TextEditingController(
      text: _iso(g?.endsAt?.toLocal() ?? now.add(const Duration(days: 90))),
    );
    _maxC = TextEditingController(
      text: '${g?.maxPlaysPerCustomer == 0 ? 15 : g?.maxPlaysPerCustomer ?? 15}',
    );
    _maxD = TextEditingController(
      text: '${g?.maxPlaysPerDay == 0 ? 3 : g?.maxPlaysPerDay ?? 3}',
    );
    _campaign = TextEditingController(
      text: g?.campaignId == null ? '' : '${g!.campaignId}',
    );
    final rules = g?.rules ?? const <String, dynamic>{};
    _boxCount = TextEditingController(text: '${rules['box_count'] ?? 6}');
    _pickCount = TextEditingController(text: '${rules['pick_count'] ?? 3}');
    _matchCount = TextEditingController(text: '${rules['match_count'] ?? 3}');
    _cellsSide = TextEditingController(text: '${rules['cells_per_side'] ?? 6}');
    _type = g?.gameType.isNotEmpty == true ? g!.gameType : GameTypes.slot;
    _featured = g?.isFeatured ?? true;
    _active = g?.isActive ?? true;
  }

  @override
  void dispose() {
    _title.dispose();
    _code.dispose();
    _desc.dispose();
    _start.dispose();
    _end.dispose();
    _maxC.dispose();
    _maxD.dispose();
    _campaign.dispose();
    _boxCount.dispose();
    _pickCount.dispose();
    _matchCount.dispose();
    _cellsSide.dispose();
    super.dispose();
  }

  String _iso(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}T${two(d.hour)}:${two(d.minute)}:00';
  }

  Map<String, dynamic> _rulesForType() {
    switch (_type) {
      case GameTypes.slot:
        return {'stop_delays_ms': [2000, 2400, 2800]};
      case GameTypes.mystery:
        return {'box_count': int.tryParse(_boxCount.text.trim()) ?? 6};
      case GameTypes.nine:
        return {
          'pick_count': int.tryParse(_pickCount.text.trim()) ?? 3,
          'match_count': int.tryParse(_matchCount.text.trim()) ?? 3,
        };
      case GameTypes.dice:
        return {
          'cells_per_side': int.tryParse(_cellsSide.text.trim()) ?? 6,
          'points_per_roll': 2,
        };
      default:
        return <String, dynamic>{};
    }
  }

  Map<String, dynamic>? _payloadOrNull() {
    final title = _title.text.trim();
    final code = _code.text.trim();
    final start = DateTime.tryParse(_start.text.trim());
    final end = DateTime.tryParse(_end.text.trim());
    if (title.isEmpty || code.isEmpty || start == null || end == null) {
      setState(() => _error = 'عنوان، کد و تاریخ معتبر لازم است.');
      return null;
    }
    if (end.isBefore(start)) {
      setState(() => _error = 'تاریخ پایان باید بعد از شروع باشد.');
      return null;
    }
    setState(() => _error = '');
    final campaignId = int.tryParse(_campaign.text.trim());
    return {
      'game_type': _type,
      'title': title,
      'code': code,
      'description': _desc.text.trim(),
      'starts_at': start.toUtc().toIso8601String(),
      'ends_at': end.toUtc().toIso8601String(),
      'max_plays_per_customer': int.tryParse(_maxC.text.trim()) ?? 1,
      'max_plays_per_day': int.tryParse(_maxD.text.trim()) ?? 1,
      'rules_config': _rulesForType(),
      'is_featured': _featured,
      'is_active': _active,
      'show_in_list': true,
      'campaign': ?campaignId,
      if (_isEdit && _campaign.text.trim().isEmpty) 'campaign': null,
    };
  }

  Future<void> submitCreate() async {
    if (widget.busy.value) return;
    final payload = _payloadOrNull();
    if (payload == null) return;
    widget.busy.value = true;
    try {
      final created = await _api.create(payload);
      if (mounted) Navigator.of(context, rootNavigator: true).pop(created.id);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(() => _error = _err(e));
    }
  }

  Future<void> submitUpdate() async {
    if (widget.busy.value) return;
    final id = widget.existing?.id;
    if (id == null) return;
    final payload = _payloadOrNull();
    if (payload == null) return;
    widget.busy.value = true;
    try {
      await _api.update(id, payload);
      widget.busy.value = false;
      await widget.onSaved?.call();
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(() => _error = _err(e));
    }
  }

  Widget _typeExtras() {
    switch (_type) {
      case GameTypes.mystery:
        return KitTextField(
          controller: _boxCount,
          label: 'تعداد صندوق',
          icon: Icons.inventory_2_outlined,
          keyboardType: TextInputType.number,
        );
      case GameTypes.nine:
        return Column(
          children: [
            KitTextField(
              controller: _pickCount,
              label: 'تعداد انتخاب کارت',
              icon: Icons.touch_app_outlined,
              keyboardType: TextInputType.number,
            ),
            KitTextField(
              controller: _matchCount,
              label: 'تعداد لازم برای جور شدن',
              icon: Icons.grid_on_outlined,
              keyboardType: TextInputType.number,
            ),
          ],
        );
      case GameTypes.dice:
        return KitTextField(
          controller: _cellsSide,
          label: 'خانه‌های هر ضلع مسیر',
          icon: Icons.square_foot_outlined,
          keyboardType: TextInputType.number,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const KitFieldLabel('نوع بازی'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in _kGameTypes)
                      _TypeCard(
                        opt: t,
                        selected: _type == t.code,
                        enabled: !_isEdit,
                        onTap: _isEdit
                            ? null
                            : () => setState(() => _type = t.code),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                KitSectionCard(
                  icon: Icons.description_outlined,
                  title: 'اطلاعات اصلی',
                  child: Column(
                    children: [
                      KitTextField(
                        controller: _title,
                        label: 'عنوان',
                        icon: Icons.title_rounded,
                        required: true,
                      ),
                      KitTextField(
                        controller: _code,
                        label: 'کد یکتا',
                        icon: Icons.tag_rounded,
                        required: true,
                        ltr: true,
                        hint: 'hatef-slot-spring',
                      ),
                      KitTextField(
                        controller: _desc,
                        label: 'توضیح برای مشتری',
                        icon: Icons.notes_rounded,
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                KitSectionCard(
                  icon: Icons.schedule_rounded,
                  title: 'بازه و سقف بازی',
                  child: Column(
                    children: [
                      KitTextField(
                        controller: _start,
                        label: 'شروع',
                        icon: Icons.play_circle_outline,
                        ltr: true,
                        required: true,
                      ),
                      KitTextField(
                        controller: _end,
                        label: 'پایان',
                        icon: Icons.stop_circle_outlined,
                        ltr: true,
                        required: true,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: KitTextField(
                              controller: _maxC,
                              label: 'سقف هر مشتری',
                              icon: Icons.person_outline,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: KitTextField(
                              controller: _maxD,
                              label: 'سقف روزانه',
                              icon: Icons.today_outlined,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      KitTextField(
                        controller: _campaign,
                        label: 'شناسه کمپین (اختیاری)',
                        icon: Icons.campaign_outlined,
                        keyboardType: TextInputType.number,
                        ltr: true,
                      ),
                      _typeExtras(),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(Icons.star_rounded, color: context.warning),
                  title: const Text('شاخص در میدان بازی'),
                  value: _featured,
                  onChanged: (v) => setState(() => _featured = v),
                ),
                if (_isEdit)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.power_settings_new_rounded,
                      color: _active ? context.success : context.error,
                    ),
                    title: const Text('بازی فعال باشد'),
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                  ),
              ],
            ),
          ),
        ),
        if (_error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error,
              style: TextStyle(color: context.error, fontSize: 13),
            ),
          ),
      ],
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.opt,
    required this.selected,
    required this.enabled,
    this.onTap,
  });

  final _GameTypeOpt opt;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = gameTypeColor(context, opt.code);
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 128,
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.16)
              : context.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accent : context.outlineVariant,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(opt.icon, color: accent, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              opt.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
                color: context.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              opt.hint,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شکل بصری قطعه — برای هر بازی فرق دارد.
class _PieceGlyph extends StatelessWidget {
  const _PieceGlyph({
    super.key,
    required this.shape,
    required this.color,
    required this.icon,
    this.size = 120,
  });

  final _PieceShape shape;
  final Color color;
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final iconSize = size * 0.42;
    final shadow = [
      BoxShadow(
        color: color.withValues(alpha: 0.38),
        blurRadius: size > 60 ? 16 : 8,
        offset: Offset(0, size > 60 ? 8 : 3),
      ),
    ];
    final fill = BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color, Color.lerp(color, Colors.black, 0.22)!],
      ),
      boxShadow: shadow,
    );

    switch (shape) {
      case _PieceShape.reel:
        return Container(
          width: size * 1.15,
          height: size,
          decoration: fill.copyWith(
            borderRadius: BorderRadius.circular(size * 0.18),
          ),
          child: Row(
            children: [
              for (var i = 0; i < 3; i++)
                Expanded(
                  child: Container(
                    margin: EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: size * 0.08,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: i == 1 ? 0.22 : 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: i == 1
                        ? Icon(icon, color: Colors.white, size: iconSize)
                        : null,
                  ),
                ),
            ],
          ),
        );
      case _PieceShape.chest:
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: size * 0.08,
                child: Container(
                  width: size * 0.72,
                  height: size * 0.28,
                  decoration: BoxDecoration(
                    color: Color.lerp(color, Colors.white, 0.18),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(size * 0.2),
                    ),
                    boxShadow: shadow,
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                child: Container(
                  width: size,
                  height: size * 0.72,
                  decoration: fill.copyWith(
                    borderRadius: BorderRadius.circular(size * 0.16),
                  ),
                  child: Icon(icon, color: Colors.white, size: iconSize),
                ),
              ),
            ],
          ),
        );
      case _PieceShape.card:
        return Transform.rotate(
          angle: -0.06,
          child: Container(
            width: size * 0.78,
            height: size * 1.1,
            decoration: fill.copyWith(
              borderRadius: BorderRadius.circular(size * 0.12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 2,
              ),
            ),
            child: Icon(icon, color: Colors.white, size: iconSize),
          ),
        );
      case _PieceShape.board:
        return Container(
          width: size,
          height: size,
          decoration: fill.copyWith(
            borderRadius: BorderRadius.circular(size * 0.22),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 2,
              strokeAlign: BorderSide.strokeAlignInside,
            ),
          ),
          child: Icon(icon, color: Colors.white, size: iconSize),
        );
      case _PieceShape.wedge:
        return Container(
          width: size,
          height: size,
          decoration: fill.copyWith(shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: iconSize),
        );
    }
  }
}

class _PlaysPane extends StatelessWidget {
  const _PlaysPane({required this.plays});

  final List<GamePlayLogModel> plays;

  @override
  Widget build(BuildContext context) {
    if (plays.isEmpty) {
      return Center(
        child: Text(
          'هنوز بازی‌ای ثبت نشده.',
          style: TextStyle(color: context.onSurfaceVariant),
        ),
      );
    }
    return ListView.separated(
      itemCount: plays.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final p = plays[i];
        return ListTile(
          dense: true,
          leading: CircleAvatar(
            backgroundColor: (p.isWin ? context.success : context.outlineVariant)
                .withValues(alpha: 0.2),
            child: Icon(
              p.isWin ? Icons.emoji_events_rounded : Icons.close_rounded,
              size: 18,
              color: p.isWin ? context.success : context.onSurfaceVariant,
            ),
          ),
          title: Text(
            p.customerName.isEmpty ? 'مشتری #${p.id}' : p.customerName,
          ),
          subtitle: Text(p.status),
          trailing: Text(
            p.isWin
                ? (p.rewardType.isEmpty ? 'برد' : p.rewardType)
                : 'بدون جایزه',
            style: TextStyle(
              color: p.isWin ? context.success : context.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        );
      },
    );
  }
}

// =============================================================================
// قطعهٔ داخلی بازی — استایل جدا برای هر نوع (قابل فهم‌تر)

enum _PieceShape { reel, chest, card, board, wedge }

class _PieceTheme {
  const _PieceTheme({
    required this.noun,
    required this.plural,
    required this.createTitle,
    required this.editTitle,
    required this.subtitle,
    required this.saveLabel,
    required this.addLabel,
    required this.paneHint,
    required this.emptyTitle,
    required this.emptyHint,
    required this.titleLabel,
    required this.indexLabel,
    required this.previewCaption,
    required this.notice,
    required this.specialLabel,
    required this.comboLabel,
    required this.showCombo,
    required this.showCellType,
    required this.defaultHex,
    required this.shape,
    required this.stepLabel,
  });

  final String noun;
  final String plural;
  final String createTitle;
  final String editTitle;
  final String subtitle;
  final String saveLabel;
  final String addLabel;
  final String paneHint;
  final String emptyTitle;
  final String emptyHint;
  final String titleLabel;
  final String indexLabel;
  final String previewCaption;
  final String notice;
  final String specialLabel;
  final String comboLabel;
  final bool showCombo;
  final bool showCellType;
  final String defaultHex;
  final _PieceShape shape;
  final String stepLabel;

  static _PieceTheme of(String gameType) => switch (gameType) {
        GameTypes.slot => const _PieceTheme(
            noun: 'نماد',
            plural: 'نمادها',
            createTitle: 'نماد جدید',
            editTitle: 'ویرایش نماد',
            subtitle: 'سه حلقه با نمادهای رنگی می‌چرخند — مثل ماشین شانس',
            saveLabel: 'ذخیره نماد',
            addLabel: 'نماد جدید',
            paneHint: 'نمادهایی که روی حلقه‌های ماشین شانس دیده می‌شوند',
            emptyTitle: 'هنوز نمادی نیست',
            emptyHint: 'قلب، ستاره، سکه… با رنگ و آیکن اضافه کنید.',
            titleLabel: 'نام نماد',
            indexLabel: 'جایگاه حلقه (اختیاری)',
            previewCaption: 'پیش‌نمایش نماد حلقه',
            notice: 'همین نماد روی حلقه‌های ماشین شانس مشتری ظاهر می‌شود.',
            specialLabel: 'نماد ویژه (درخشان)',
            comboLabel: 'بخش ترکیب برنده',
            showCombo: true,
            showCellType: false,
            defaultHex: '#F59E0B',
            shape: _PieceShape.reel,
            stepLabel: 'نمادها',
          ),
        GameTypes.mystery => const _PieceTheme(
            noun: 'صندوق',
            plural: 'صندوق‌ها',
            createTitle: 'صندوق شانسی جدید',
            editTitle: 'ویرایش صندوق',
            subtitle: 'هر صندوق یک رنگ، آیکن و جایزهٔ مخفی دارد',
            saveLabel: 'ذخیره صندوق',
            addLabel: 'صندوق جدید',
            paneHint: 'صندوق‌هایی که مشتری یکی را انتخاب می‌کند',
            emptyTitle: 'هنوز صندوقی نیست',
            emptyHint: 'چند صندوق رنگی با جایزه‌های مختلف بسازید.',
            titleLabel: 'نام صندوق',
            indexLabel: 'شماره صندوق',
            previewCaption: 'پیش‌نمایش صندوق',
            notice: 'مشتری فقط ظاهر صندوق را می‌بیند؛ جایزه بعد از باز شدن معلوم می‌شود.',
            specialLabel: 'صندوق ویژه',
            comboLabel: '',
            showCombo: false,
            showCellType: false,
            defaultHex: '#EC4899',
            shape: _PieceShape.chest,
            stepLabel: 'صندوق‌ها',
          ),
        GameTypes.nine => const _PieceTheme(
            noun: 'کارت',
            plural: 'کارت‌ها',
            createTitle: 'کارت جدید',
            editTitle: 'ویرایش کارت',
            subtitle: 'روی کارت‌ها برمی‌گردند — جفت یا جایزه را تنظیم کنید',
            saveLabel: 'ذخیره کارت',
            addLabel: 'کارت جدید',
            paneHint: 'کارت‌های پشت‌ورو که مشتری برمی‌گرداند',
            emptyTitle: 'هنوز کارتی نیست',
            emptyHint: 'کارت‌های جفت یا جایزه‌دار با آیکن بسازید.',
            titleLabel: 'روی کارت',
            indexLabel: 'شماره کارت',
            previewCaption: 'پیش‌نمایش کارت',
            notice: 'ظاهر پشت/روی کارت در صفحهٔ نه کارت مشتری همین است.',
            specialLabel: 'کارت ویژه',
            comboLabel: 'جفت برنده',
            showCombo: true,
            showCellType: false,
            defaultHex: '#3B82F6',
            shape: _PieceShape.card,
            stepLabel: 'کارت‌ها',
          ),
        GameTypes.dice => const _PieceTheme(
            noun: 'خانه',
            plural: 'خانه‌ها',
            createTitle: 'خانهٔ مسیر جدید',
            editTitle: 'ویرایش خانه',
            subtitle: 'خانهٔ مسیر تاس: نوع خانه، رنگ و جایزه را مشخص کنید',
            saveLabel: 'ذخیره خانه',
            addLabel: 'خانه جدید',
            paneHint: 'خانه‌های مسیر که تاس رویشان می‌ایستد',
            emptyTitle: 'هنوز خانه‌ای نیست',
            emptyHint: 'خانهٔ جایزه، شانس اضافه، ضریب… با رنگ بسازید.',
            titleLabel: 'نام خانه',
            indexLabel: 'شماره خانه روی مسیر',
            previewCaption: 'پیش‌نمایش خانه',
            notice: 'نوع خانه رفتار سرور را عوض می‌کند؛ رنگ فقط ظاهر مسیر است.',
            specialLabel: 'خانه ویژه',
            comboLabel: '',
            showCombo: false,
            showCellType: true,
            defaultHex: '#10B981',
            shape: _PieceShape.board,
            stepLabel: 'خانه‌ها',
          ),
        GameTypes.wheel => const _PieceTheme(
            noun: 'قطاع',
            plural: 'قطاع‌ها',
            createTitle: 'قطاع گردونه',
            editTitle: 'ویرایش قطاع',
            subtitle: 'مثل بخش گردونه: رنگ، آیکن و جایزهٔ قطاع',
            saveLabel: 'ذخیره قطاع',
            addLabel: 'قطاع جدید',
            paneHint: 'قطاع‌های رنگی گردونه',
            emptyTitle: 'هنوز قطاعی نیست',
            emptyHint: 'قطاع‌ها را مثل گردونه با پالت رنگ بسازید.',
            titleLabel: 'عنوان قطاع',
            indexLabel: 'ترتیب قطاع',
            previewCaption: 'پیش‌نمایش قطاع',
            notice: 'همین رنگ و آیکن روی قطاع گردونه دیده می‌شود.',
            specialLabel: 'قطاع ویژه',
            comboLabel: '',
            showCombo: false,
            showCellType: false,
            defaultHex: '#0D9488',
            shape: _PieceShape.wedge,
            stepLabel: 'قطاع‌ها',
          ),
        _ => const _PieceTheme(
            noun: 'جایزه',
            plural: 'جوایز',
            createTitle: 'جایزه جدید',
            editTitle: 'ویرایش جایزه',
            subtitle: 'رنگ و آیکن را برای گزینهٔ جایزه تنظیم کنید',
            saveLabel: 'ذخیره جایزه',
            addLabel: 'جایزه جدید',
            paneHint: 'گزینه‌های جایزهٔ بازی',
            emptyTitle: 'هنوز جایزه‌ای نیست',
            emptyHint: 'رنگ، آیکن و نوع جایزه اضافه کنید.',
            titleLabel: 'عنوان جایزه',
            indexLabel: 'شماره',
            previewCaption: 'پیش‌نمایش جایزه',
            notice: 'همین ظاهر در صفحهٔ بازی مشتری دیده می‌شود.',
            specialLabel: 'جایزه ویژه',
            comboLabel: 'ترکیب برنده',
            showCombo: true,
            showCellType: false,
            defaultHex: '#0D9488',
            shape: _PieceShape.reel,
            stepLabel: 'جوایز',
          ),
      };
}

Future<bool?> showGameSlotDialog(
  BuildContext context, {
  required int gameId,
  GamePrizeSlotModel? existing,
  String gameType = '',
  int? presetSlotIndex,
  String? presetCellType,
}) {
  final theme = _PieceTheme.of(gameType);
  final formKey = GlobalKey<_SlotEditorState>();
  final busy = ValueNotifier<bool>(false);
  return showAdminDialog<bool>(
    context,
    title: existing == null ? theme.createTitle : theme.editTitle,
    subtitle: theme.subtitle,
    icon: gameTypeIcon(gameType),
    width: 920,
    height: 760,
    body: _SlotEditor(
      key: formKey,
      gameId: gameId,
      existing: existing,
      busy: busy,
      gameType: gameType,
      presetSlotIndex: presetSlotIndex,
      presetCellType: presetCellType,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        width: 110,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: theme.saveLabel,
        icon: Icons.check_rounded,
        onPressed: () => formKey.currentState?.save(),
      ),
    ],
  ).whenComplete(busy.dispose);
}

class _SlotEditor extends StatefulWidget {
  const _SlotEditor({
    super.key,
    required this.gameId,
    required this.busy,
    required this.gameType,
    this.existing,
    this.presetSlotIndex,
    this.presetCellType,
  });

  final int gameId;
  final ValueNotifier<bool> busy;
  final String gameType;
  final GamePrizeSlotModel? existing;
  final int? presetSlotIndex;
  final String? presetCellType;

  @override
  State<_SlotEditor> createState() => _SlotEditorState();
}

class _SlotEditorState extends State<_SlotEditor> {
  final _api = GamesAdminService();
  late final TextEditingController _title;
  late final TextEditingController _symbol;
  late final TextEditingController _weight;
  late final TextEditingController _value;
  late final TextEditingController _maxWins;
  late final TextEditingController _index;
  late final TextEditingController _hex;
  late final TextEditingController _iconSearch;
  String _icon = '';
  String _reward = 'NOTHING';
  String _cell = '';
  bool _special = false;
  bool _combo = false;
  String _error = '';
  List<TaxonomyOption> _refOptions = const [];
  List<TaxonomyOption> _reference = const [];
  bool _refLoading = false;
  final Map<String, List<TaxonomyOption>> _refCache = {};

  static const _cells = <(String, String)>[
    ('', '—'),
    ('EMPTY', 'خالی'),
    ('PRIZE', 'جایزه'),
    ('PRIZE_SPECIAL', 'ویژه'),
    ('EXTRA_CHANCE', 'شانس اضافه'),
    ('EXTRA_MOVE', 'حرکت اضافه'),
    ('RANDOM_PRIZE', 'تصادفی'),
    ('INSTANT', 'فوری'),
    ('MULTIPLIER', 'ضریب'),
    ('START', 'شروع'),
  ];

  Color? get _colorValue => segmentColorOrNull(_hex.text.trim());

  _PieceTheme get _theme => _PieceTheme.of(widget.gameType);

  _PrizeOpt get _prize => _prizeOf(_reward);

  @override
  void initState() {
    super.initState();
    final s = widget.existing;
    final defaults = _PieceTheme.of(widget.gameType);
    _title = TextEditingController(text: s?.title ?? '');
    _symbol = TextEditingController(text: s?.symbolKey ?? '');
    _weight = TextEditingController(text: '${s?.weight ?? 10}');
    _value = TextEditingController(
      text: s?.rewardValue?.toString() ??
          (s?.rewardType == 'FREE_SPIN' ? '1' : ''),
    );
    _maxWins = TextEditingController(
      text: s?.maxWins?.toString() ?? '',
    );
    final presetIndex = s?.slotIndex ?? widget.presetSlotIndex;
    _index = TextEditingController(
      text: presetIndex == null ? '' : '$presetIndex',
    );
    _hex = TextEditingController(text: s?.color ?? defaults.defaultHex);
    _iconSearch = TextEditingController();
    _icon = s?.icon.isNotEmpty == true
        ? s!.icon
        : (s?.symbolKey ?? '');
    _reward = s?.rewardType.isNotEmpty == true ? s!.rewardType : 'NOTHING';
    _cell = (s?.cellType.isNotEmpty == true)
        ? s!.cellType
        : (widget.presetCellType ?? '');
    _special = s?.isSpecial ?? false;
    _combo = s?.isWinningCombo ?? false;
    if (s == null &&
        _title.text.trim().isEmpty &&
        widget.presetSlotIndex != null) {
      _title.text =
          '${defaults.noun} ${NumberHelper.toPersian(widget.presetSlotIndex! + 1)}';
    }
    _title.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadReference());
  }

  @override
  void dispose() {
    _title.dispose();
    _symbol.dispose();
    _weight.dispose();
    _value.dispose();
    _maxWins.dispose();
    _index.dispose();
    _hex.dispose();
    _iconSearch.dispose();
    super.dispose();
  }

  Future<void> _loadReference() async {
    final code = _reward;
    if (!_prizeOf(code).needsReference) {
      if (mounted) {
        setState(() {
          _refOptions = const [];
          _reference = const [];
          _refLoading = false;
        });
      }
      return;
    }
    final cached = _refCache[code];
    if (cached != null) {
      setState(() {
        _refOptions = cached;
        _refLoading = false;
        _reference = _resolveRef(cached);
      });
      return;
    }
    setState(() => _refLoading = true);
    List<TaxonomyOption> options = const [];
    try {
      options = await _loadPrizeRefs(code);
      _refCache[code] = options;
    } catch (_) {
      options = const [];
    }
    if (!mounted) return;
    setState(() {
      _refOptions = options;
      _refLoading = false;
      _reference = _resolveRef(options);
    });
  }

  List<TaxonomyOption> _resolveRef(List<TaxonomyOption> options) {
    final id = widget.existing?.rewardReferenceId;
    if (id == null) return const [];
    for (final o in options) {
      if (o.sameValue(id)) return [o];
    }
    return [TaxonomyOption(value: id, label: 'شناسه $id')];
  }

  void _pickReward(String code) {
    if (code == _reward) return;
    setState(() {
      _reward = code;
      _error = '';
      if (!_prizeOf(code).needsReference) _reference = const [];
      if (!_prizeOf(code).needsAmount) _value.clear();
      if (code == 'FREE_SPIN' && _value.text.trim().isEmpty) {
        _value.text = '1';
      }
    });
    _loadReference();
  }

  String? _validate() {
    if (_title.text.trim().isEmpty) return 'عنوان لازم است.';
    final prize = _prize;
    final amount = int.tryParse(_value.text.trim());
    if (prize.needsAmount && amount == null) {
      return '«${prize.amountLabel}» را وارد کنید.';
    }
    if (prize.isMoney && (amount ?? 0) <= 0) {
      return 'مبلغ جایزه باید بیشتر از صفر باشد.';
    }
    if (prize.code == 'DISCOUNT' && (amount ?? 0) <= 0) {
      return 'مقدار تخفیف باید بیشتر از صفر باشد.';
    }
    if (prize.needsReference && _reference.isEmpty) {
      return '«${prize.refLabel}» را از فهرست انتخاب کنید.';
    }
    if (prize.isMoney &&
        widget.existing == null &&
        int.tryParse(_maxWins.text.trim()) == null) {
      return 'برای شارژ کیف‌پول «حداکثر برنده» لازم است.';
    }
    return null;
  }

  Future<void> save() async {
    if (widget.busy.value) return;
    final error = _validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() => _error = '');
    widget.busy.value = true;
    final prize = _prize;
    final symbol = _symbol.text.trim().isEmpty
        ? (_icon.isEmpty ? 'slot' : _icon)
        : _symbol.text.trim();
    int? refId;
    if (prize.needsReference && _reference.isNotEmpty) {
      refId = int.tryParse('${_reference.first.value}');
    }
    final amount = int.tryParse(_value.text.trim());
    final maxWins = int.tryParse(_maxWins.text.trim());
    final payload = <String, dynamic>{
      'title': _title.text.trim(),
      'symbol_key': symbol,
      'icon': _icon.isEmpty ? symbol : _icon,
      'color': _hex.text.trim(),
      'weight': int.tryParse(_weight.text.trim()) ?? 1,
      'reward_type': prize.code,
      'reward_value': prize.needsAmount ? amount : null,
      'reward_reference_id': prize.needsReference ? refId : null,
      'max_wins': maxWins,
      'is_special': _special,
      'is_winning_combo': _combo,
      'is_active': true,
      if (_index.text.trim().isEmpty)
        'slot_index': null
      else if (int.tryParse(_index.text.trim()) != null)
        'slot_index': int.parse(_index.text.trim()),
      if (_cell.isNotEmpty) 'cell_type': _cell,
      'reward_payload': prize.code == 'DISCOUNT'
          ? {
              'discount_type': (amount ?? 0) <= 100 ? 'PERCENT' : 'FIXED',
            }
          : <String, dynamic>{},
    };
    try {
      final existing = widget.existing;
      if (existing == null) {
        await _api.createSlot(widget.gameId, payload);
      } else {
        await _api.updateSlot(widget.gameId, existing.id, payload);
      }
      if (mounted) Navigator.of(context, rootNavigator: true).pop(true);
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(() => _error = _err(e));
    }
  }

  Widget _preview(BuildContext context) {
    final theme = _theme;
    final accent = gameTypeColor(context, widget.gameType);
    final color = _colorValue ?? accent;
    final icon = segmentIconFor(
      _icon,
      fallback: _kPrizes.where((p) => p.code == _reward).firstOrNull?.icon ??
          gameTypeIcon(widget.gameType),
    );
    final prize = _kPrizes.where((p) => p.code == _reward).firstOrNull;
    return Container(
      width: 248,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: 0.14),
            context.surfaceContainerLow,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(gameTypeIcon(widget.gameType), size: 18, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  theme.previewCaption,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: context.onSurface,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: _PieceGlyph(
              key: ValueKey('${theme.shape}_$_icon${_hex.text}_$_reward'),
              shape: theme.shape,
              color: color,
              icon: icon,
              size: 118,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _title.text.trim().isEmpty ? theme.titleLabel : _title.text.trim(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: context.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _prizeTint(context, _reward).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              prize?.label ?? _reward,
              style: TextStyle(
                color: _prizeTint(context, _reward),
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
          const Spacer(),
          KitNotice(title: 'نکته', message: theme.notice),
        ],
      ),
    );
  }

  Widget _colorField() {
    final accent = gameTypeColor(context, widget.gameType);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel('رنگ ${_theme.noun}'),
        const SizedBox(height: 6),
        Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: _colorValue ?? accent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: context.outlineVariant),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KitTextField(
                controller: _hex,
                label: 'کد رنگ',
                hint: _theme.defaultHex,
                icon: Icons.colorize_outlined,
                ltr: true,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in kSegmentPalette.entries)
              _ColorChip(
                label: e.key,
                hex: e.value,
                selected: _hex.text.trim().toUpperCase() ==
                    e.value.toUpperCase(),
                onTap: () => setState(() => _hex.text = e.value),
              ),
          ],
        ),
      ],
    );
  }

  Widget _iconField() {
    final q = _iconSearch.text.trim();
    final entries = kSegmentIcons.entries.where((e) {
      if (q.isEmpty) return true;
      return e.key.contains(q) ||
          (kSegmentIconLabels[e.key] ?? '').contains(q);
    }).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitFieldLabel('آیکن'),
        const SizedBox(height: 6),
        KitTextField(
          controller: _iconSearch,
          label: 'جست‌وجوی آیکن',
          hint: 'کیف، هدیه، ستاره…',
          icon: Icons.search_rounded,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 140,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: context.outlineVariant),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final e in entries.take(48))
                    _IconPick(
                      icon: e.value,
                      selected: _icon == e.key,
                      tooltip: kSegmentIconLabels[e.key] ?? e.key,
                      onTap: () => setState(() {
                        _icon = e.key;
                        if (_symbol.text.trim().isEmpty) {
                          _symbol.text = e.key;
                        }
                      }),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final theme = _theme;
    final accent = gameTypeColor(context, widget.gameType);
    final form = SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent.withValues(alpha: 0.28)),
            ),
            child: Row(
              children: [
                Icon(gameTypeIcon(widget.gameType), color: accent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    theme.subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: context.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          KitTextField(
            controller: _title,
            label: theme.titleLabel,
            icon: Icons.title_rounded,
            required: true,
          ),
          KitTextField(
            controller: _symbol,
            label: 'کلید نماد',
            icon: Icons.fingerprint_rounded,
            ltr: true,
            hint: 'heart',
          ),
          const SizedBox(height: 8),
          const KitFieldLabel('نوع جایزه'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in _kPrizes)
                _PrizeChip(
                  opt: p,
                  selected: _reward == p.code,
                  onTap: () => _pickReward(p.code),
                ),
            ],
          ),
          if (_prize.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            KitNotice(title: 'رفتار سرور', message: _prize.note),
          ],
          const SizedBox(height: 12),
          if (_prize.needsAmount)
            FaNumberField(
              controller: _value,
              label: _prize.amountLabel,
              icon: _prize.isMoney
                  ? Icons.payments_outlined
                  : Icons.tune_rounded,
              required: true,
              onChanged: (_) => setState(() {}),
            ),
          if (_prize.needsReference) ...[
            const SizedBox(height: 10),
            AdminOptionPicker(
              label: _prize.refLabel,
              required: true,
              multiple: false,
              icon: switch (_prize.code) {
                'COURSE' => Icons.school_outlined,
                'ADDON' => Icons.add_box_outlined,
                _ => Icons.workspace_premium_outlined,
              },
              hint: _refLoading ? 'در حال خواندن…' : 'انتخاب کنید',
              staticOptions: _refOptions,
              selected: _reference,
              onChanged: (v) => setState(() => _reference = v.take(1).toList()),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: KitTextField(
                  controller: _weight,
                  label: 'وزن احتمال',
                  icon: Icons.straighten_outlined,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FaNumberField(
                  controller: _maxWins,
                  label: _prize.isMoney
                      ? 'حداکثر برنده (الزامی)'
                      : 'حداکثر برنده (اختیاری)',
                  icon: Icons.emoji_events_outlined,
                  required: _prize.isMoney,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          KitTextField(
            controller: _index,
            label: theme.indexLabel,
            icon: Icons.pin_outlined,
            keyboardType: TextInputType.number,
          ),
          if (theme.showCellType) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _cells.any((e) => e.$1 == _cell) ? _cell : '',
              decoration: InputDecoration(
                labelText: 'نوع ${_theme.noun} روی مسیر',
                prefixIcon: Icon(Icons.map_outlined, color: accent),
              ),
              items: [
                for (final (value, label) in _cells)
                  DropdownMenuItem(value: value, child: Text(label)),
              ],
              onChanged: (v) => setState(() => _cell = v ?? ''),
            ),
          ],
          const SizedBox(height: 12),
          _colorField(),
          const SizedBox(height: 14),
          _iconField(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(Icons.auto_awesome, color: accent),
            title: Text(theme.specialLabel),
            value: _special,
            onChanged: (v) => setState(() => _special = v),
          ),
          if (theme.showCombo)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                Icons.emoji_events_outlined,
                color: context.success,
              ),
              title: Text(theme.comboLabel),
              value: _combo,
              onChanged: (v) => setState(() => _combo = v),
            ),
          if (_error.isNotEmpty)
            Text(_error, style: TextStyle(color: context.error)),
        ],
      ),
    );

    if (!wide) return form;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _preview(context),
        const SizedBox(width: 16),
        Expanded(child: form),
      ],
    );
  }
}

class _ColorChip extends StatelessWidget {
  const _ColorChip({
    required this.label,
    required this.hex,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String hex;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = segmentColorOrNull(hex) ?? context.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? c : context.outlineVariant,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: context.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconPick extends StatelessWidget {
  const _IconPick({
    required this.icon,
    required this.selected,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: selected
                ? context.primary.withValues(alpha: 0.16)
                : context.surfaceContainerLow,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? context.primary : context.outlineVariant,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: selected ? context.primary : context.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _PrizeChip extends StatelessWidget {
  const _PrizeChip({
    required this.opt,
    required this.selected,
    required this.onTap,
  });

  final _PrizeOpt opt;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = _prizeTint(context, opt.code);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? tint.withValues(alpha: 0.16)
              : context.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? tint : context.outlineVariant,
            width: selected ? 1.7 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(opt.icon, size: 18, color: tint),
            const SizedBox(width: 6),
            Text(
              opt.label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
                color: context.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _err(Object e) =>
    e is CommerceApiException ? e.message : 'خطا در ارتباط با سرور';
