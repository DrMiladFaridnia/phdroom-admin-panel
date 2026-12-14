// مسیر مشتری در کمپین — دیالوگ قابل‌فهم به‌جای گراف فنی گره/یال.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/app/services/services/commerce/games_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

/// باز کردن مسیر کمپین در دیالوگ مدرن.
Future<bool?> showCampaignFlowDialog(
  BuildContext context, {
  required int campaignId,
}) {
  final hostKey = GlobalKey<_FlowEditorState>();
  final busy = ValueNotifier<bool>(false);

  Future<void> close() async {
    final editor = hostKey.currentState;
    if (editor != null && editor.hasUnsavedChanges) {
      final r = await showAdminConfirm(
        context,
        title: 'خروج بدون ذخیره؟',
        message: 'تغییرات مسیر ذخیره‌نشده از بین می‌رود.',
        confirmLabel: 'خروج',
        danger: true,
        icon: Icons.warning_amber_rounded,
      );
      if (!r.confirmed) return;
    }
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop(true);
    }
  }

  return showAdminDialog<bool>(
    context,
    title: 'مسیر مشتری در کمپین',
    subtitle: 'مراحل را به ترتیب بگذارید؛ مشتری از بالا به پایین جلو می‌رود',
    icon: Icons.route_rounded,
    width: 820,
    height: 760,
    body: _FlowEditor(
      key: hostKey,
      campaignId: campaignId,
      busy: busy,
    ),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        width: 110,
        onPressed: close,
      ),
      const SizedBox(width: 10),
      AdminPrimaryButton(
        busy: busy,
        label: 'ذخیره مسیر',
        icon: Icons.check_rounded,
        onPressed: () => hostKey.currentState?.save(),
      ),
    ],
  ).whenComplete(busy.dispose);
}

/// صفحهٔ مسیر — فقط ورودی کمپین و باز کردن دیالوگ.
class CampaignFlowBuilderView extends StatefulWidget {
  const CampaignFlowBuilderView({super.key, this.campaignId});

  final int? campaignId;

  @override
  State<CampaignFlowBuilderView> createState() =>
      _CampaignFlowBuilderViewState();
}

class _CampaignFlowBuilderViewState extends State<CampaignFlowBuilderView> {
  final _campaign = TextEditingController();
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    final id = widget.campaignId;
    if (id != null) {
      _campaign.text = '$id';
      WidgetsBinding.instance.addPostFrameCallback((_) => _open(id));
    }
  }

  @override
  void dispose() {
    _campaign.dispose();
    super.dispose();
  }

  Future<void> _open(int id) async {
    if (_opened) return;
    _opened = true;
    await showCampaignFlowDialog(context, campaignId: id);
    if (mounted) setState(() => _opened = false);
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      loading: false,
      error: '',
      empty: false,
      kpis: const [],
      filter: AdminFilterBar(
        children: [
          SizedBox(
            width: 180,
            child: TextField(
              controller: _campaign,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'شناسه کمپین',
                hintText: 'مثلاً ۲۰',
              ),
            ),
          ),
          AdminButton(
            label: 'باز کردن مسیر',
            icon: Icons.route_rounded,
            onPressed: () {
              final id = int.tryParse(_campaign.text.trim());
              if (id == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('شناسه کمپین را وارد کنید')),
                );
                return;
              }
              _open(id);
            },
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: context.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.route_rounded,
                    size: 42,
                    color: context.primary,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'مسیر مشتری چیست؟',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: context.onSurface,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'مثل یک سناریو: مشتری اول «شروع» را می‌بیند، بعد مأموریت، '
                  'بعد بازی یا جایزه، و در نهایت «پایان». '
                  'اینجا همان مراحل را به زبان ساده می‌چینید — بدون گره و یال فنی.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    height: 1.6,
                    color: context.onSurfaceVariant,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final t in _kStepKinds.take(5))
                      Chip(
                        avatar: Icon(t.icon, size: 16, color: t.colorOf(context)),
                        label: Text(t.label),
                        backgroundColor:
                            t.colorOf(context).withValues(alpha: 0.12),
                        side: BorderSide.none,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================

class _StepKind {
  const _StepKind(this.code, this.label, this.hint, this.icon, this.colorOf);
  final String code;
  final String label;
  final String hint;
  final IconData icon;
  final Color Function(BuildContext) colorOf;
}

final _kStepKinds = <_StepKind>[
  _StepKind(
    'START',
    'شروع',
    'ورود مشتری به مسیر',
    Icons.flag_rounded,
    (c) => c.success,
  ),
  _StepKind(
    'MISSION',
    'مأموریت',
    'باید کار مشخصی را تمام کند',
    Icons.task_alt_rounded,
    (c) => c.warning,
  ),
  _StepKind(
    'EARN_CHANCE',
    'شانس بازی',
    'شانس چرخش یا بازی می‌گیرد',
    Icons.casino_outlined,
    (c) => c.pink,
  ),
  _StepKind(
    'CHOOSE_GAME',
    'انتخاب بازی',
    'یکی از بازی‌ها را برمی‌گزیند',
    Icons.sports_esports_outlined,
    (c) => c.info,
  ),
  _StepKind(
    'PLAY',
    'بازی کردن',
    'باید بازی این مرحله را انجام دهد',
    Icons.videogame_asset_rounded,
    (c) => c.purpleColor,
  ),
  _StepKind(
    'REWARD',
    'جایزه',
    'جایزه یا اعتبار می‌گیرد',
    Icons.card_giftcard_rounded,
    (c) => c.brandSecondary,
  ),
  _StepKind(
    'GATE',
    'شرط',
    'فقط اگر شرط برقرار باشد ادامه می‌دهد',
    Icons.lock_outline_rounded,
    (c) => c.onSurfaceVariant,
  ),
  _StepKind(
    'END',
    'پایان',
    'مسیر تمام می‌شود',
    Icons.emoji_events_rounded,
    (c) => c.primary,
  ),
];

_StepKind _kindOf(String code) =>
    _kStepKinds.firstWhere((k) => k.code == code, orElse: () => _kStepKinds.first);

class _StepDraft {
  _StepDraft(this.id, this.type, this.title);
  final String id;
  String type;
  String title;
}

class _FlowEditor extends StatefulWidget {
  const _FlowEditor({
    super.key,
    required this.campaignId,
    required this.busy,
  });

  final int campaignId;
  final ValueNotifier<bool> busy;

  @override
  State<_FlowEditor> createState() => _FlowEditorState();
}

class _FlowEditorState extends State<_FlowEditor> {
  final _api = GamesAdminService();
  final Map<String, TextEditingController> _titles = {};
  final List<_StepDraft> _steps = [];
  CampaignFlowModel? _flow;
  bool _published = false;
  bool _loading = true;
  String _error = '';
  String _notice = '';
  bool _dirty = false;

  bool get hasUnsavedChanges => _dirty;

  void _markDirty() {
    if (!_dirty) _dirty = true;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _titles.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _titleOf(_StepDraft step) => _titles.putIfAbsent(
        step.id,
        () => TextEditingController(text: step.title),
      );

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final flow = await _api.flow(widget.campaignId);
      for (final c in _titles.values) {
        c.dispose();
      }
      _titles.clear();
      final ordered = _orderedSteps(flow.nodes, flow.edges);
      _steps
        ..clear()
        ..addAll(ordered);
      if (!mounted) return;
      setState(() {
        _flow = flow;
        _published = flow.isPublished;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is CommerceApiException ? e.message : 'مسیر خوانده نشد';
      });
    }
  }

  List<_StepDraft> _orderedSteps(
    List<Map<String, dynamic>> nodes,
    List<Map<String, dynamic>> edges,
  ) {
    if (nodes.isEmpty) return [];
    final byId = <String, Map<String, dynamic>>{
      for (final n in nodes) '${n['id'] ?? ''}': n,
    };
    byId.remove('');
    final next = <String, String>{};
    for (final e in edges) {
      final s = '${e['source'] ?? ''}';
      final t = '${e['target'] ?? ''}';
      if (s.isNotEmpty && t.isNotEmpty) next[s] = t;
    }
    String? startId;
    for (final n in nodes) {
      if ('${n['type']}' == 'START') {
        startId = '${n['id']}';
        break;
      }
    }
    startId ??= '${nodes.first['id']}';

    final out = <_StepDraft>[];
    final seen = <String>{};
    String? cur = startId;
    while (cur != null && cur.isNotEmpty && !seen.contains(cur)) {
      final id = cur;
      seen.add(id);
      final n = byId[id];
      if (n != null) {
        out.add(_StepDraft(id, '${n['type'] ?? 'START'}', _nodeTitle(n)));
      }
      cur = next[id];
    }
    for (final n in nodes) {
      final id = '${n['id'] ?? ''}';
      if (id.isEmpty || seen.contains(id)) continue;
      out.add(_StepDraft(id, '${n['type'] ?? 'START'}', _nodeTitle(n)));
    }
    return out;
  }

  String _nodeTitle(Map<String, dynamic> node) {
    final config = node['config'];
    if (config is Map && config['title'] != null) return '${config['title']}';
    if (node['title'] != null) return '${node['title']}';
    return '';
  }

  void _add(String type) {
    final id = 'n${DateTime.now().microsecondsSinceEpoch}';
    final kind = _kindOf(type);
    setState(() {
      _steps.add(_StepDraft(id, type, kind.label));
      _titleOf(_steps.last).text = kind.label;
      _markDirty();
    });
  }

  void _remove(int index) {
    final step = _steps[index];
    _titles.remove(step.id)?.dispose();
    setState(() {
      _steps.removeAt(index);
      _markDirty();
    });
  }

  void _move(int index, int delta) {
    final next = index + delta;
    if (next < 0 || next >= _steps.length) return;
    setState(() {
      final item = _steps.removeAt(index);
      _steps.insert(next, item);
      _markDirty();
    });
  }

  Future<void> save() async {
    if (widget.busy.value) return;
    setState(() => _notice = '');
    widget.busy.value = true;
    final nodes = [
      for (final s in _steps)
        {
          'id': s.id,
          'type': s.type,
          'config': {'title': _titleOf(s).text.trim()},
        },
    ];
    final edges = <Map<String, dynamic>>[
      for (var i = 0; i < _steps.length - 1; i++)
        {
          'source': _steps[i].id,
          'target': _steps[i + 1].id,
          'condition': {'action': 'next'},
        },
    ];
    try {
      final saved = await _api.saveFlow(widget.campaignId, {
        'graph': {'nodes': nodes, 'edges': edges},
        'is_published': _published,
      });
      if (!mounted) return;
      setState(() {
        _flow = saved;
        _published = saved.isPublished;
        _dirty = false;
      });
      widget.busy.value = false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('مسیر مشتری ذخیره شد')),
      );
    } catch (e) {
      if (!mounted) return;
      widget.busy.value = false;
      setState(() {
        _notice = e is CommerceApiException ? e.message : 'ذخیره ناموفق بود';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, color: context.error, size: 40),
            const SizedBox(height: 10),
            Text(_error, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            KitSecondaryButton(label: 'تلاش دوباره', onPressed: _load),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FlowHero(
          campaignId: widget.campaignId,
          version: _flow?.version ?? 1,
          stepCount: _steps.length,
          published: _published,
          onPublished: (v) => setState(() => _published = v),
        ),
        const SizedBox(height: 12),
        const KitFieldLabel('افزودن مرحله'),
        const SizedBox(height: 8),
        SizedBox(
          height: 86,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _kStepKinds.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final k = _kStepKinds[i];
              return _AddStepCard(
                kind: k,
                onTap: () => _add(k.code),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _steps.isEmpty
              ? _EmptyPath(onAddStart: () => _add('START'))
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 8),
                  itemCount: _steps.length,
                  separatorBuilder: (_, _) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Center(
                      child: Icon(
                        Icons.arrow_downward_rounded,
                        size: 18,
                        color: context.primary.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                  itemBuilder: (context, i) {
                    final step = _steps[i];
                    return _StepCard(
                      index: i,
                      total: _steps.length,
                      step: step,
                      titleCtrl: _titleOf(step),
                      onType: (t) => setState(() => step.type = t),
                      onUp: () => _move(i, -1),
                      onDown: () => _move(i, 1),
                      onRemove: () => _remove(i),
                    );
                  },
                ),
        ),
        if (_notice.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_notice, style: TextStyle(color: context.error)),
          ),
      ],
    );
  }
}

class _FlowHero extends StatelessWidget {
  const _FlowHero({
    required this.campaignId,
    required this.version,
    required this.stepCount,
    required this.published,
    required this.onPublished,
  });

  final int campaignId;
  final int version;
  final int stepCount;
  final bool published;
  final ValueChanged<bool> onPublished;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [
            context.primary.withValues(alpha: 0.16),
            context.info.withValues(alpha: 0.06),
            context.surfaceContainerLow,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: context.primary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.map_rounded, color: context.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'کمپین #${NumberHelper.toPersian(campaignId)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: context.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'مراحل را مثل پله بچینید؛ مشتری همان ترتیب را طی می‌کند.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: context.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _HeroChip(
                icon: Icons.stairs_rounded,
                label: '${NumberHelper.toPersian(stepCount)} مرحله',
                color: context.info,
              ),
              const SizedBox(width: 8),
              _HeroChip(
                icon: Icons.history_rounded,
                label: 'نسخه ${NumberHelper.toPersian(version)}',
                color: context.onSurfaceVariant,
              ),
              const Spacer(),
              FilterChip(
                selected: published,
                onSelected: onPublished,
                avatar: Icon(
                  published ? Icons.public_rounded : Icons.public_off_rounded,
                  size: 16,
                  color: published ? context.success : context.onSurfaceVariant,
                ),
                label: Text(published ? 'برای مشتری فعال' : 'پیش‌نویس'),
                selectedColor: context.success.withValues(alpha: 0.16),
                checkmarkColor: context.success,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddStepCard extends StatelessWidget {
  const _AddStepCard({required this.kind, required this.onTap});

  final _StepKind kind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = kind.colorOf(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 108,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(kind.icon, color: color, size: 22),
            const Spacer(),
            Text(
              kind.label,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
                color: context.onSurface,
              ),
            ),
            Text(
              '+ افزودن',
              style: TextStyle(fontSize: 10.5, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPath extends StatelessWidget {
  const _EmptyPath({required this.onAddStart});

  final VoidCallback onAddStart;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.hiking_rounded, size: 48, color: context.primary),
          const SizedBox(height: 10),
          Text(
            'مسیر هنوز خالی است',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: context.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'اول «شروع» را بگذارید، بعد مأموریت و بازی و جایزه.',
            style: TextStyle(color: context.onSurfaceVariant, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          KitPrimaryButton(
            label: 'شروع مسیر',
            icon: Icons.flag_rounded,
            onPressed: onAddStart,
          ),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.index,
    required this.total,
    required this.step,
    required this.titleCtrl,
    required this.onType,
    required this.onUp,
    required this.onDown,
    required this.onRemove,
  });

  final int index;
  final int total;
  final _StepDraft step;
  final TextEditingController titleCtrl;
  final ValueChanged<String> onType;
  final VoidCallback onUp;
  final VoidCallback onDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final kind = _kindOf(step.type);
    final color = kind.colorOf(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(kind.icon, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مرحله ${NumberHelper.toPersian(index + 1)} از ${NumberHelper.toPersian(total)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: context.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      kind.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: context.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'بالا',
                onPressed: index == 0 ? null : onUp,
                icon: const Icon(Icons.keyboard_arrow_up_rounded),
              ),
              IconButton(
                tooltip: 'پایین',
                onPressed: index >= total - 1 ? null : onDown,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
              ),
              IconButton(
                tooltip: 'حذف',
                onPressed: onRemove,
                icon: Icon(Icons.close_rounded, color: context.error),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            kind.hint,
            style: TextStyle(fontSize: 12, color: context.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final k in _kStepKinds)
                ChoiceChip(
                  selected: step.type == k.code,
                  onSelected: (_) => onType(k.code),
                  avatar: Icon(
                    k.icon,
                    size: 14,
                    color: k.colorOf(context),
                  ),
                  label: Text(k.label),
                  selectedColor: k.colorOf(context).withValues(alpha: 0.18),
                ),
            ],
          ),
          const SizedBox(height: 10),
          KitTextField(
            controller: titleCtrl,
            label: 'عنوانی که مشتری می‌بیند',
            icon: Icons.title_rounded,
            hint: kind.label,
          ),
        ],
      ),
    );
  }
}
