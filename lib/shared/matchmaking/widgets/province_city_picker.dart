// lib/app/widgets/matchmaking/common/province_city_picker.dart
//
// انتخاب استان و شهر با سرچ — همه استان‌ها و شهرهای ایران
// - انتخاب استان → نمایش شهرهای زیرمجموعه (با سرچ)
// - حالت showProvince=false فقط شهر (مثل محل تولد)
// داده از `iran_cities_data.dart` (sync) می‌آید تا روی وب با شکست AssetBundle
// دیالوگ «موردی یافت نشد» خالی نماند.

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/matchmaking/widgets/iran_cities_data.dart';

const String _pickerFont = 'Vazirmatn';

class ProvinceCityPicker extends StatefulWidget {
  final String label;
  final IconData icon;
  final String? province;
  final String? city;
  final ValueChanged<String?> onProvinceChanged;
  final ValueChanged<String?> onCityChanged;
  final bool showProvince;
  final double fontSize;
  final String? errorText;
  const ProvinceCityPicker({
    super.key,
    required this.label, required this.icon,
    this.province, this.city,
    required this.onProvinceChanged, required this.onCityChanged,
    this.showProvince = true, this.fontSize = 14, this.errorText,
  });

  @override
  State<ProvinceCityPicker> createState() => _ProvinceCityPickerState();
}

class _ProvinceCityPickerState extends State<ProvinceCityPicker> {
  Map<String, List<String>> get _data => kIranProvincesCities;

  /// سرور برای فیلدهای خالی گاهی رشتهٔ "None" می‌فرستد — در UI خالی حساب شود.
  String? get _province {
    final v = widget.province?.trim();
    if (v == null || v.isEmpty || v == 'None') return null;
    return v;
  }

  String? get _city {
    final v = widget.city?.trim();
    if (v == null || v.isEmpty || v == 'None') return null;
    return v;
  }

  List<String> get _provinceNames => _data.keys.toList();

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(widget.icon, size: 16, color: hasError ? context.error : context.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(widget.label, style: TextStyle(fontFamily: _pickerFont, fontSize: 12.5, fontWeight: FontWeight.w700, color: hasError ? context.error : context.onSurface, height: 1.4)),
        ]),
        const SizedBox(height: 8),
        if (widget.showProvince) ...[
          _buildSelector(
            title: 'استان',
            icon: Icons.map_outlined,
            selected: _province,
            options: _provinceNames,
            hint: 'استان را انتخاب کنید...',
            onPick: (p) {
              if (p == _province) return;
              widget.onProvinceChanged(p);
              widget.onCityChanged(null);
            },
          ),
          const SizedBox(height: 12),
          _buildSelector(
            title: 'شهر',
            icon: Icons.location_city_outlined,
            selected: _city,
            options: _province == null ? [] : (_data[_province] ?? const []),
            hint: _province == null ? 'اول استان را انتخاب کنید' : 'شهر را انتخاب کنید...',
            enabled: _province != null,
            onPick: widget.onCityChanged,
          ),
        ] else ...[
          _buildSelector(
            title: 'شهر',
            icon: Icons.location_city_outlined,
            selected: _city,
            options: _allCities(),
            hint: 'شهر را انتخاب کنید...',
            onPick: widget.onCityChanged,
          ),
        ],
        if (hasError) ...[
          const SizedBox(height: 5),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.error_outline_rounded, size: 14, color: context.error),
            const SizedBox(width: 4),
            Expanded(child: Text(widget.errorText!, style: TextStyle(fontFamily: _pickerFont, fontSize: 11.5, color: context.error, height: 1.4))),
          ]),
        ],
      ],
    );
  }

  List<String> _allCities() {
    final all = <String>[];
    _data.forEach((_, cities) => all.addAll(cities));
    all.sort();
    return all;
  }

  Widget _buildSelector({
    required String title,
    required IconData icon,
    required String? selected,
    required List<String> options,
    required String hint,
    required ValueChanged<String?> onPick,
    bool enabled = true,
  }) {
    final dim = context.onSurfaceVariant.withValues(alpha: 0.4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(icon, size: 15, color: enabled ? context.onSurfaceVariant : dim),
          const SizedBox(width: 5),
          Text(title, style: TextStyle(fontFamily: _pickerFont, fontSize: 11.5, fontWeight: FontWeight.w600, color: enabled ? context.onSurfaceVariant : dim)),
        ]),
        const SizedBox(height: 5),
        GestureDetector(
          onTap: enabled
              ? () {
                  final fresh = title == 'استان'
                      ? _provinceNames
                      : (widget.showProvince
                          ? (_province == null ? <String>[] : (_data[_province] ?? const <String>[]))
                          : _allCities());
                  _openPicker(context, title, icon, fresh, hint, selected, onPick);
                }
              : null,
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: enabled ? context.cardBackground : context.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: enabled ? context.outlineVariant : context.outlineVariant.withValues(alpha: 0.5)),
            ),
            child: Row(children: [
              Expanded(child: Text(
                selected ?? hint,
                style: TextStyle(fontFamily: _pickerFont, fontSize: widget.fontSize,
                  color: selected != null ? context.onSurface : context.onSurfaceVariant.withValues(alpha: 0.55)),
                maxLines: 1, overflow: TextOverflow.ellipsis,
              )),
              Icon(Icons.arrow_drop_down_rounded, color: enabled ? context.onSurfaceVariant : dim),
            ]),
          ),
        ),
      ],
    );
  }

  void _openPicker(BuildContext context, String title, IconData icon, List<String> options, String hint, String? selected, ValueChanged<String?> onPick) {
    // روی صفحه‌های پهن (دسکتاپ) دیالوگ روی شل مشترک پنل ادمین (KitModal)
    // باز می‌شود — هماهنگ دیالوگ‌های تخفیف؛ روی موبایل bottom sheet می‌ماند.
    final bool asDialog = DialogKit.isDesktopShell(context);
    if (asDialog) {
      showAdminDialog<String>(
        context,
        title: title,
        subtitle: hint,
        icon: icon,
        width: 560,
        height: 620,
        body: _SearchableListSheet(
          title: title, options: options, hint: hint, selected: selected,
          bare: true,
          onPick: (v) {
            Navigator.of(context, rootNavigator: true).pop(v);
          },
        ),
        actions: [
          KitSecondaryButton(
            label: 'بستن',
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(),
          ),
        ],
      ).then((picked) {
        if (picked != null) onPick(picked);
      });
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: context.cardBackground,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (ctx) {
          return _SearchableListSheet(
            title: title, options: options, hint: hint, selected: selected,
            onPick: (v) {
              Navigator.pop(ctx);
              onPick(v);
            },
          );
        },
      );
    }
  }
}

class _SearchableListSheet extends StatefulWidget {
  final String title;
  final List<String> options;
  final String hint;
  final String? selected;
  final ValueChanged<String> onPick;
  /// وقتی true باشد سرعنوان/هندل داخلی کشیده نمی‌شود — چون دیالوگ روی
  /// شل KitModal هدر و فوتر خودش را دارد.
  final bool bare;
  const _SearchableListSheet({required this.title, required this.options, required this.hint, this.selected, required this.onPick, this.bare = false});

  @override
  State<_SearchableListSheet> createState() => _SearchableListSheetState();
}

class _SearchableListSheetState extends State<_SearchableListSheet> {
  final TextEditingController _ctrl = TextEditingController();
  late List<String> _filtered;

  @override
  void initState() {
    super.initState();
    _filtered = List.of(widget.options);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  void _search(String q) {
    setState(() {
      _filtered = widget.options.where((o) => o.contains(q.trim())).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.bare) {
      // بدنهٔ خام داخل شل مشترک؛ ارتفاع توسط KitModal محدود شده است.
      return _buildContent(null);
    }
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (ctx, scrollController) {
        return _buildContent(scrollController);
      },
    );
  }

  Widget _buildContent(ScrollController? scrollController) {
    return Column(
      children: [
        if (!widget.bare) ...[
          const SizedBox(height: 10),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: context.outlineVariant, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 12),
          Text(widget.title, style: TextStyle(fontFamily: _pickerFont, fontSize: 16, fontWeight: FontWeight.w800, color: context.onSurface)),
        ],
        const SizedBox(height: 10),
        if (widget.bare)
          // روی دسکتاپ فیلد جستجو از کیت مشترک پنل ادمین می‌آید
          AdminSearchField(controller: _ctrl, hint: 'جستجو...', onChanged: _search)
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _ctrl,
              onChanged: _search,
              textAlign: TextAlign.right,
              decoration: InputDecoration(
                hintText: 'جستجو...',
                hintStyle: TextStyle(fontFamily: _pickerFont, fontSize: 13, color: context.onSurfaceVariant.withValues(alpha: 0.6)),
                prefixIcon: Icon(Icons.search_rounded, color: context.primary),
                filled: true,
                fillColor: context.accentContainer,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Expanded(
          child: _filtered.isEmpty
              ? Center(child: Text('موردی یافت نشد', style: TextStyle(fontFamily: _pickerFont, fontSize: 13, color: context.onSurfaceVariant)))
              : ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  itemCount: _filtered.length,
                  itemBuilder: (ctx, i) {
                    final o = _filtered[i];
                    final isSel = o == widget.selected;
                    return ListTile(
                      dense: true,
                      title: Text(o, style: TextStyle(fontFamily: _pickerFont, fontSize: 14, color: isSel ? context.primary : context.onSurface)),
                      trailing: isSel ? Icon(Icons.check_rounded, size: 18, color: context.primary) : null,
                      tileColor: isSel ? context.primary.withValues(alpha: 0.08) : null,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      onTap: () => widget.onPick(o),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
