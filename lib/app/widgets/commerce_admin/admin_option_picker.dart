// lib/app/widgets/commerce_admin/admin_option_picker.dart
//
// جعبۀ انتخاب چندمقداری با جستجو — یک کادر که روی همان رجیستری‌های بک‌اند
// کار می‌کند: گزینه‌ها یا از `load` (سرچ سمت سرور) می‌آیند یا از `staticOptions`
// (واژگان کوتاهِ از پیش رسیده). هیچ دامنه‌ای اینجا نام برده نمی‌شود؛ فرم‌ها
// فقط می‌گویند «برای این کلید این loader را صدا بزن».

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

/// پرس‌وجوی گزینه‌ها با متن کاربر.
typedef OptionLoader = Future<List<TaxonomyOption>> Function(String query);

class AdminOptionPicker extends StatefulWidget {
  const AdminOptionPicker({
    super.key,
    required this.label,
    required this.selected,
    required this.onChanged,
    this.load,
    this.staticOptions = const [],
    this.multiple = true,
    this.icon = Icons.search_rounded,
    this.hint = 'انتخاب کنید',
    this.searchHint = 'جستجو…',
    this.required = false,
    this.enabled = true,
  });

  final String label;
  final List<TaxonomyOption> selected;
  final ValueChanged<List<TaxonomyOption>> onChanged;

  /// سرچ سمت سرور؛ اگر null باشد `staticOptions` کلاینتی فیلتر می‌شود.
  final OptionLoader? load;
  final List<TaxonomyOption> staticOptions;
  final bool multiple;
  final IconData icon;
  final String hint;
  final String searchHint;
  final bool required;
  final bool enabled;

  @override
  State<AdminOptionPicker> createState() => _AdminOptionPickerState();
}

class _AdminOptionPickerState extends State<AdminOptionPicker> {
  final GlobalKey<_OptionPanelState> _panel = GlobalKey<_OptionPanelState>();

  String get _summary {
    if (widget.selected.isEmpty) return widget.hint;
    final names = widget.selected
        .take(2)
        .map((o) => o.label.isEmpty ? '${o.value}' : o.label)
        .join('، ');
    final rest = widget.selected.length - 2;
    return rest > 0 ? '$names · +$rest مورد دیگر' : names;
  }

  Future<void> _open() async {
    if (!widget.enabled) return;
    final picked = await showAdminDialog<List<TaxonomyOption>>(
      context,
      title: widget.label,
      subtitle: widget.multiple
          ? 'با جستجو چند مورد انتخاب کنید'
          : 'یک مورد انتخاب کنید',
      icon: widget.icon,
      width: 580,
      height: 640,
      body: _OptionPanel(
        key: _panel,
        initial: widget.selected,
        load: widget.load,
        staticOptions: widget.staticOptions,
        multiple: widget.multiple,
        searchHint: widget.searchHint,
      ),
      actions: [
        KitSecondaryButton(
          label: 'انصراف',
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(),
        ),
        const SizedBox(width: 10),
        AdminButton(
          label: 'پاک کردن',
          icon: Icons.layers_clear_outlined,
          kind: AdminButtonKind.ghost,
          onPressed: () =>
              Navigator.of(context, rootNavigator: true).pop(const []),
        ),
        const SizedBox(width: 10),
        AdminPrimaryButton(
          busy: ValueNotifier(false),
          label: 'ثبت انتخاب',
          icon: Icons.check_rounded,
          onPressed: () => Navigator.of(context, rootNavigator: true)
              .pop(_panel.currentState?.result ?? const []),
        ),
      ],
    );
    if (picked == null) return;
    widget.onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitFieldLabel(widget.label, required: widget.required),
        InkWell(
          onTap: widget.enabled ? _open : null,
          borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
          child: Container(
            constraints: const BoxConstraints(minHeight: DialogKit.inputHeight),
            decoration: BoxDecoration(
              color: widget.enabled
                  ? context.cardBackground
                  : context.surfaceContainerLow,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(color: context.outlineVariant),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: context.primary.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(widget.icon, size: 20, color: context.primary),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 13.5,
                      fontWeight: widget.selected.isEmpty
                          ? FontWeight.w400
                          : FontWeight.w600,
                      color: widget.selected.isEmpty
                          ? DialogKit.muted
                          : context.onSurface,
                    ),
                  ),
                ),
                if (widget.enabled && widget.selected.isNotEmpty)
                  IconButton(
                    tooltip: 'پاک کردن',
                    onPressed: () => widget.onChanged(const []),
                    icon: Icon(Icons.close_rounded,
                        size: 18, color: context.onSurfaceVariant),
                  ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: context.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// بدنة دیالوگ: جستجو + فهرست چک‌باکس + چیپ‌های انتخاب‌شده.
class _OptionPanel extends StatefulWidget {
  const _OptionPanel({
    super.key,
    required this.initial,
    required this.load,
    required this.staticOptions,
    required this.multiple,
    required this.searchHint,
  });

  final List<TaxonomyOption> initial;
  final OptionLoader? load;
  final List<TaxonomyOption> staticOptions;
  final bool multiple;
  final String searchHint;

  @override
  State<_OptionPanel> createState() => _OptionPanelState();
}

class _OptionPanelState extends State<_OptionPanel> {
  final _search = TextEditingController();
  Timer? _debounce;
  int _seq = 0;

  late final List<TaxonomyOption> _picked = List.of(widget.initial);
  List<TaxonomyOption> _rows = const [];
  bool _loading = true;
  String _err = '';

  List<TaxonomyOption> get result => List.unmodifiable(_picked);

  bool _isSelected(TaxonomyOption o) => _picked.contains(o);

  @override
  void initState() {
    super.initState();
    _fetch('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onQuery(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _fetch(q.trim()));
  }

  Future<void> _fetch(String q) async {
    final seq = ++_seq;
    setState(() {
      _loading = true;
      _err = '';
    });
    try {
      final rows = widget.load != null
          ? await widget.load!(q)
          : [
              for (final o in widget.staticOptions)
                if (q.isEmpty ||
                    o.label.toLowerCase().contains(q.toLowerCase()) ||
                    '${o.value}'.contains(q))
                  o,
            ];
      if (!mounted || seq != _seq) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _rows = const [];
        _loading = false;
        _err = e.message;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _rows = const [];
        _loading = false;
        _err = 'گزینه‌ها بارگذاری نشدند.';
      });
    }
  }

  void _toggle(TaxonomyOption o) {
    if (!widget.multiple) {
      Navigator.of(context, rootNavigator: true).pop([o]);
      return;
    }
    setState(() {
      if (_picked.contains(o)) {
        _picked.remove(o);
      } else {
        _picked.add(o);
      }
    });
  }

  void _addAllResults() {
    setState(() {
      for (final o in _rows) {
        if (!_picked.contains(o)) _picked.add(o);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // KitModal gives a bounded Expanded body; mobile sheets may pass
    // unbounded height via SliverFillRemaining — never put bare Expanded
    // in a Column without checking maxHeight (stuck modal barrier).
    return LayoutBuilder(
      builder: (context, constraints) {
        final bounded = constraints.maxHeight.isFinite;
        final header = <Widget>[
          AdminSearchField(
            controller: _search,
            hint: widget.searchHint,
            onChanged: _onQuery,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '${_picked.length} انتخاب‌شده',
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: DialogKit.labelMuted,
                ),
              ),
              const Spacer(),
              if (widget.multiple && _rows.isNotEmpty)
                AdminButton(
                  label: 'افزودن نتایج',
                  icon: Icons.playlist_add_rounded,
                  kind: AdminButtonKind.ghost,
                  onPressed: _addAllResults,
                ),
            ],
          ),
          if (_picked.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final o in _picked)
                  _SelectedChip(
                    label: o.label.isEmpty ? '${o.value}' : o.label,
                    onRemove: () => setState(() => _picked.remove(o)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
        ];
        if (bounded) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...header,
              Expanded(child: _list()),
            ],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...header,
            SizedBox(height: 320, child: _list()),
          ],
        );
      },
    );
  }

  Widget _list() {
    if (_loading) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.4),
        ),
      );
    }
    if (_err.isNotEmpty) {
      return Center(
        child: Text(
          _err,
          style: const TextStyle(
            fontFamily: DialogKit.font,
            fontSize: 12.5,
            color: DialogKit.required,
          ),
        ),
      );
    }
    if (_rows.isEmpty) {
      return const Center(
        child: Text(
          'موردی با این جستجو نیست.',
          style: TextStyle(fontFamily: DialogKit.font, fontSize: 12.5),
        ),
      );
    }
    return Material(
      type: MaterialType.transparency,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          for (final o in _rows)
            ListTile(
              dense: true,
              onTap: () => _toggle(o),
              leading: widget.multiple
                  ? Checkbox(
                      value: _isSelected(o),
                      onChanged: (_) => _toggle(o),
                      activeColor: context.primary,
                      visualDensity: VisualDensity.compact,
                    )
                  : Icon(
                      _isSelected(o)
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 18,
                      color: _isSelected(o)
                          ? context.primary
                          : context.onSurfaceVariant,
                    ),
              title: Text(
                o.label.isEmpty ? '${o.value}' : o.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SelectedChip extends StatelessWidget {
  const _SelectedChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.only(start: 10, end: 4),
      decoration: BoxDecoration(
        color: context.primaryContainer,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: context.primary.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.primary,
              ),
            ),
          ),
          IconButton(
            onPressed: onRemove,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            icon: const Icon(Icons.close_rounded, size: 14),
            color: context.primary,
          ),
        ],
      ),
    );
  }
}
