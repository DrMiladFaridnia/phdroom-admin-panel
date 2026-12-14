// lib/app/pages/dashboard/pages/_ecommerce_admin_dashboard/components/_region_map_card.dart
//
// ویت `map_regions`: نقشهٔ واقعی ایران (Syncfusion SfMaps) — «ProgressBar جای
// نقشه قابل قبول نیست» (اسپک).
//
// هیچ داده‌ای اینجا ساخته نمی‌شود:
//   هندسه   ← همان assets/images/iran_provinces.json که کارت نمونهٔ ادمین
//             می‌خواند.
//   پیوند   ← `shapeDataField: 'name_fa'`؛ کلیدِ shape خودِ فایل است، پس یک
//             جدول «نام استان → کد» دوباره نوشته نمی‌شود.
//   مقدار    ← /map/ → provinces[].value (تعداد متقاضی هر استان)
//   تراشه‌ها ← /map/ → regions[] و centers[] با شمارش‌های واقعی
//
// چرا فیلتر با تراشه است و نه با کلیک روی استان: `CloudRegion` هیچ رابطه‌ای
// با استان ندارد (فقط نام و آدرس)، پس استان ↔ منطقه در مدل وجود ندارد و
// کلیک روی polygon نمی‌تواند دامنه را عوض کند. دامنه از همان whitelist سرور
// (regions/centers) انتخاب می‌شود.

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:syncfusion_flutter_maps/maps.dart';

import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

import 'package:smart_admin_app/shared/_host/app/models/dashboard/dashboard_models.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_dashboard_format.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_widget_states.dart';

/// GeoJSON ۲MB از سرور (media/app_assets/images/iran_provinces.json) — داخل APK نیست.
const String _shapeAsset = 'assets/images/iran_provinces.json';

/// نام‌های `name_fa` داخل iran_provinces.json — برای جدا کردن سطل‌های روی نقشه.
const Set<String> _knownProvinceFa = {
  'البرز',
  'اردبیل',
  'آذربایجان غربی',
  'آذربایجان شرقی',
  'بوشهر',
  'چهارمحال و بختیاری',
  'فارس',
  'گیلان',
  'گلستان',
  'همدان',
  'هرمزگان',
  'ایلام',
  'اصفهان',
  'کرمان',
  'کرمانشاه',
  'خراسان رضوی',
  'خراسان جنوبی',
  'خراسان شمالی',
  'خوزستان',
  'کهگیلویه و بویراحمد',
  'کردستان',
  'لرستان',
  'مرکزی',
  'مازندران',
  'قزوین',
  'قم',
  'سمنان',
  'سیستان و بلوچستان',
  'تهران',
  'یزد',
  'زنجان',
};

/// کارت نقشهٔ مناطق و مراکز.
class DashboardRegionMapCard extends StatelessWidget {
  const DashboardRegionMapCard({
    super.key,
    required this.payload,
    required this.onRegion,
    required this.onCenter,
    this.onClear,
    this.selectedRegionId = -1,
    this.selectedCenterId = -1,
    this.geoMode = 'residence',
    this.onGeoMode,
  });

  final MapPayload payload;
  final ValueChanged<int?> onRegion;
  final ValueChanged<int> onCenter;
  final VoidCallback? onClear;

  /// دامنهٔ فعال برای هایلایت تراشه؛ از provider می‌آید (نه حدس).
  final int selectedRegionId;
  final int selectedCenterId;

  /// residence | birth — فیلتر سمت چپ نقشه.
  final String geoMode;
  final ValueChanged<String>? onGeoMode;

  @override
  Widget build(BuildContext context) {
    final data = payload;
    if (data.isEmpty) return WidgetEmptyState(
      title: 'نقشهٔ موسسه‌ها');
    final modes = data.geoModes.isNotEmpty
        ? data.geoModes
        : const [
            MapGeoMode(value: 'residence', label: 'محل سکونت'),
            MapGeoMode(value: 'birth', label: 'محل تولد'),
          ];
    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // فیلترهای جغرافیایی سمت چپ نقشه
                if (onGeoMode != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: _GeoModeRail(
                      modes: modes,
                      selected: geoMode,
                      onSelected: onGeoMode!,
                    ),
                  ),
                Expanded(child: _IranMap(provinces: data.provinces)),
              ],
            ),
          ),
          // تراشه‌های منطقه/مرکز فقط اگر سرور در این دامنه فرستاده باشد
          if (data.regions.isNotEmpty || data.centers.isNotEmpty)
            _ScopeChips(
              payload: data,
              onRegion: onRegion,
              onCenter: onCenter,
              onClear: onClear,
              selectedRegionId: selectedRegionId,
              selectedCenterId: selectedCenterId,
            ),
        ],
      ),
    );
  }
}

/// ریل عمودی انتخاب «محل سکونت / محل تولد» سمت چپ نقشه.
class _GeoModeRail extends StatelessWidget {
  const _GeoModeRail({
    required this.modes,
    required this.selected,
    required this.onSelected,
  });

  final List<MapGeoMode> modes;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 98,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'پراکندگی',
            style: AdminText.ts(11, FontWeight.w800, AdminTokens.muted),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < modes.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _GeoModeChip(
              label: modes[i].label,
              selected: modes[i].value == selected,
              onTap: () => onSelected(modes[i].value),
            ),
          ],
        ],
      ),
    );
  }
}

class _GeoModeChip extends StatelessWidget {
  const _GeoModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 8,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFF22D3EE), Color(0xFF818CF8)],
                )
              : null,
          color: selected ? null : AdminTokens.headerBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? const Color(0xFF818CF8)
                : AdminTokens.border,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFF818CF8).withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AdminText.ts(
            11,
            selected ? FontWeight.w800 : FontWeight.w500,
            selected ? Colors.white : AdminTokens.ink,
          ),
        ),
      ),
    );
  }
}

/// نقشهٔ رنگی استان‌ها از روی نام فارسی و مقدار — برای کاوشگر جغرافیا هم.
class IranProvinceChoropleth extends StatelessWidget {
  const IranProvinceChoropleth({
    super.key,
    required this.provinces,
    this.metricLabel = 'تعداد',
  });

  final List<MapProvince> provinces;
  final String metricLabel;

  @override
  Widget build(BuildContext context) {
    return _IranMap(provinces: provinces, metricLabel: metricLabel);
  }
}

class _IranMap extends StatefulWidget {
  const _IranMap({required this.provinces, this.metricLabel = 'متقاضیان'});

  final String metricLabel;
  final List<MapProvince> provinces;

  /// رمپ شب‌تاب: عمق دریایی → نئون صورتی
  static const List<Color> _ramp = [
    Color(0xFF0E7490),
    Color(0xFF0891B2),
    Color(0xFF06B6D4),
    Color(0xFF22D3EE),
    Color(0xFFA78BFA),
    Color(0xFFF472B6),
  ];

  @override
  State<_IranMap> createState() => _IranMapState();
}

class _IranMapState extends State<_IranMap> {
  /// منبع شکل فقط وقتی داده عوض شود ساخته می‌شود.
  MapShapeSource? _source;
  List<MapProvince> _onMap = const [];
  List<MapProvince> _offMap = const [];
  List<MapProvince> _unrecorded = const [];
  List<MapProvince> _top = const [];
  int _total = 0;
  int _max = 0;
  int _step = 1;
  int _bandCount = 1;
  int _selectedIndex = -1;

  /// تا وقتی اسکرول تند است SfMaps را mount نکن؛ بعد از settle دیگر unmount نشود
  /// (جلوگیری از لگ اسکرول + جلوگیری از parse دوبارهٔ GeoJSON).
  bool _heavyReady = false;

  @override
  void initState() {
    super.initState();
    _ingest(widget.provinces);
    WidgetsBinding.instance.addPostFrameCallback((_) => _armHeavyWhenIdle());
  }

  @override
  void didUpdateWidget(covariant _IranMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameProvinceData(oldWidget.provinces, widget.provinces)) {
      _selectedIndex = -1;
      _ingest(widget.provinces);
    }
  }

  void _armHeavyWhenIdle() {
    if (!mounted || _heavyReady) return;
    if (Scrollable.recommendDeferredLoadingForContext(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _armHeavyWhenIdle());
      return;
    }
    setState(() => _heavyReady = true);
  }

  bool _sameProvinceData(List<MapProvince> a, List<MapProvince> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].name != b[i].name || a[i].value != b[i].value) return false;
    }
    return true;
  }

  void _ingest(List<MapProvince> provinces) {
    final onMap = <MapProvince>[];
    final offMap = <MapProvince>[];
    final unrecorded = <MapProvince>[];
    for (final p in provinces) {
      if (p.name == notRecorded) {
        if (p.value > 0) unrecorded.add(p);
        continue;
      }
      if (p.value <= 0) continue;
      if (_knownProvinceFa.contains(p.name)) {
        onMap.add(p);
      } else {
        offMap.add(p);
      }
    }
    onMap.sort((a, b) => b.value.compareTo(a.value));
    offMap.sort((a, b) => b.value.compareTo(a.value));

    final ranked = [...onMap, ...offMap]
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = ranked.fold<int>(0, (a, p) => a + p.value);
    final max = ranked.isEmpty
        ? 0
        : ranked.map((p) => p.value).reduce((a, b) => a > b ? a : b);
    final mappers = _colorMappers(max);
    final bandCount = mappers.isEmpty ? 1 : mappers.length;
    final step = max <= 0
        ? 1
        : (max / bandCount).ceil().clamp(1, 1 << 30);

    _onMap = onMap;
    _offMap = offMap;
    _unrecorded = unrecorded;
    _top = ranked.take(5).toList(growable: false);
    _total = total;
    _max = max;
    _step = step;
    _bandCount = bandCount;
    _source = onMap.isEmpty
        ? null
        : MapShapeSource.network(
            SmartImage.toUrl(_shapeAsset),
            shapeDataField: 'name_fa',
            dataCount: onMap.length,
            primaryValueMapper: (int i) => onMap[i].name,
            shapeColorValueMapper: (int i) => onMap[i].value.toDouble(),
            shapeColorMappers: mappers,
          );
  }

  /// Syncfusion الزام دارد `from < to`؛ فرمول قبلی با step=1 می‌ترکید.
  List<MapColorMapper> _colorMappers(int max) {
    if (max <= 0) return const [];
    final ramp = _IranMap._ramp;
    final bandCount = max <= 1 ? 1 : (max < ramp.length ? max : ramp.length);
    final mappers = <MapColorMapper>[];
    for (var band = 0; band < bandCount; band++) {
      final from = band == 0 ? 0.0 : (max * band / bandCount);
      var to = max * (band + 1) / bandCount;
      if (band == bandCount - 1) {
        to = max + 0.001; // سقف را inclusive نگه دار
      }
      if (to <= from) {
        to = from + 1;
      }
      mappers.add(
        MapColorMapper(
          from: from,
          to: to,
          color: ramp[
              (band * (ramp.length / bandCount)).floor().clamp(
                    0,
                    ramp.length - 1,
                  )],
        ),
      );
    }
    return mappers;
  }

  @override
  Widget build(BuildContext context) {
    if (_onMap.isEmpty && _offMap.isEmpty) {
      return const WidgetEmptyState(title: 'پراکندگی استان‌ها');
    }

    final source = _source;
    final selected =
        _selectedIndex >= 0 && _selectedIndex < _onMap.length
            ? _onMap[_selectedIndex]
            : null;

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                final showBoard = c.maxWidth >= 420;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 7,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFF0B1220),
                                    Color(0xFF082F49),
                                    Color(0xFF0F172A),
                                  ],
                                ),
                              ),
                            ),
                            // حلقه‌های ثابت تزئینی — بدون انیمیشن
                            const IgnorePointer(
                              child: CustomPaint(
                                painter: _RadarRingsPainter(),
                              ),
                            ),
                            if (source != null && _heavyReady)
                              Padding(
                                padding: const EdgeInsets.all(8),
                                child: RepaintBoundary(
                                  child: SfMaps(
                                    layers: [
                                      MapShapeLayer(
                                        source: source,
                                        color: const Color(0xFF1E3A5F),
                                        strokeColor: Colors.white.withValues(
                                          alpha: 0.55,
                                        ),
                                        strokeWidth: 0.9,
                                        showDataLabels: false,
                                        selectedIndex: _selectedIndex,
                                        onSelectionChanged: (index) {
                                          setState(() {
                                            _selectedIndex =
                                                _selectedIndex == index
                                                    ? -1
                                                    : index;
                                          });
                                        },
                                        shapeTooltipBuilder:
                                            (context, index) => _Tooltip(
                                          name: _onMap[index].name,
                                          value: _onMap[index].value,
                                          metricLabel: widget.metricLabel,
                                        ),
                                        selectionSettings:
                                            const MapSelectionSettings(
                                          color: Color(0xFFF472B6),
                                          strokeColor: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else if (source != null)
                              const Center(
                                child: SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Color(0xFF22D3EE),
                                  ),
                                ),
                              ),
                            // بج‌های ثابت — بدون ticker (علت اصلی لگ اسکرول)
                            PositionedDirectional(
                              start: 12,
                              top: 12,
                              child: _LivePulseBadge(
                                total: _total,
                                pulse: 1,
                                metricLabel: widget.metricLabel,
                              ),
                            ),
                            if (_top.isNotEmpty)
                              PositionedDirectional(
                                end: 12,
                                top: 12,
                                child: _HotProvinceChip(
                                  province: _top.first,
                                  pulse: 1,
                                ),
                              ),
                            PositionedDirectional(
                              start: 10,
                              end: 10,
                              bottom: 10,
                              child: _SelectedProvinceBanner(
                                province: selected,
                                metricLabel: widget.metricLabel,
                                hint: source == null
                                    ? 'نام استان با نقشه هم‌خوان نیست'
                                    : 'برای دیدن عدد، استان را لمس کنید',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (showBoard) ...[
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 176,
                        child: _TopProvincesBoard(
                          top: _top,
                          max: _max <= 0 ? 1 : _max,
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          _Legend(
            max: _max,
            step: _step,
            bandCount: _bandCount,
            unrecorded: _unrecorded,
            offMap: _offMap,
          ),
        ],
      ),
    );
  }
}

class _LivePulseBadge extends StatelessWidget {
  const _LivePulseBadge({
    required this.total,
    required this.pulse,
    required this.metricLabel,
  });

  final int total;
  final double pulse;
  final String metricLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 12, 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Color(0xFF22D3EE).withValues(alpha: 0.45 + 0.35 * pulse),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF22D3EE).withValues(alpha: 0.25 * pulse),
            blurRadius: 16,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color.lerp(
                const Color(0xFF22D3EE),
                const Color(0xFFF472B6),
                pulse,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF22D3EE).withValues(alpha: 0.8 * pulse),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'زنده · $metricLabel',
                style: AdminText.ts(
                  10,
                  FontWeight.w600,
                  Colors.white.withValues(alpha: 0.75),
                ),
              ),
              Text(
                faNumber(total),
                style: AdminText.ts(16, FontWeight.w800, Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HotProvinceChip extends StatelessWidget {
  const _HotProvinceChip({required this.province, required this.pulse});

  final MapProvince province;
  final double pulse;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 10, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFFF472B6).withValues(alpha: 0.85),
            Color(0xFFA78BFA).withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF472B6).withValues(alpha: 0.35 * pulse),
            blurRadius: 14,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'داغ‌ترین نقطه',
            style: AdminText.ts(
              10,
              FontWeight.w600,
              Colors.white.withValues(alpha: 0.85),
            ),
          ),
          Text(
            '${province.name} · ${faNumber(province.value)}',
            style: AdminText.ts(12, FontWeight.w800, Colors.white),
          ),
        ],
      ),
    );
  }
}

class _TopProvincesBoard extends StatelessWidget {
  const _TopProvincesBoard({
    required this.top,
    required this.max,
  });

  final List<MapProvince> top;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0F172A), Color(0xFF164E63)],
        ),
        border: Border.all(
          color: const Color(0xFF22D3EE).withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'رقابت استان‌ها',
            style: AdminText.ts(13.5, FontWeight.w800, Colors.white),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              physics: const NeverScrollableScrollPhysics(),
              itemCount: top.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final p = top[i];
                final ratio = max <= 0 ? 0.0 : p.value / max;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          faNumber(i + 1),
                          style: AdminText.ts(
                            13,
                            FontWeight.w800,
                            const Color(0xFF22D3EE),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AdminText.ts(
                              13,
                              FontWeight.w700,
                              Colors.white,
                            ),
                          ),
                        ),
                        Text(
                          faNumber(p.value),
                          style: AdminText.ts(
                            13,
                            FontWeight.w800,
                            const Color(0xFFF472B6),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: ratio.clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor:
                            Colors.white.withValues(alpha: 0.12),
                        color: Color.lerp(
                          const Color(0xFF22D3EE),
                          const Color(0xFFF472B6),
                          i / (top.length.clamp(1, 99)),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// حلقه‌های ثابت تزئینی — بدون جاروی چرخان (علت اصلی لگ).
class _RadarRingsPainter extends CustomPainter {
  const _RadarRingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.52, size.height * 0.48);
    final radius = size.shortestSide * 0.42;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.1);
    for (var i = 1; i <= 3; i++) {
      canvas.drawCircle(center, radius * (i / 3), ring);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarRingsPainter oldDelegate) => false;
}

/// بنر ثابت جزئیات استان انتخاب‌شده — با لمس می‌ماند، نمی‌پرد.
class _SelectedProvinceBanner extends StatelessWidget {
  const _SelectedProvinceBanner({
    required this.province,
    required this.metricLabel,
    required this.hint,
  });

  final MapProvince? province;
  final String metricLabel;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final selected = province;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: selected == null
          ? Container(
              key: const ValueKey('hint'),
              padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Text(
                hint,
                textAlign: TextAlign.center,
                style: AdminText.ts(
                  11.5,
                  FontWeight.w600,
                  Colors.white.withValues(alpha: 0.8),
                ),
              ),
            )
          : Container(
              key: ValueKey(selected.name),
              padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFF472B6).withValues(alpha: 0.7),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF472B6).withValues(alpha: 0.25),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          selected.name,
                          style: AdminText.ts(
                            14,
                            FontWeight.w800,
                            Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          metricLabel,
                          style: AdminText.ts(
                            11,
                            FontWeight.w600,
                            Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    faNumber(selected.value),
                    style: AdminText.ts(
                      22,
                      FontWeight.w900,
                      const Color(0xFFF472B6),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _Tooltip extends StatelessWidget {
  const _Tooltip({
    required this.name,
    required this.value,
    this.metricLabel = 'متقاضیان',
  });

  final String name;
  final int value;
  final String metricLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
      decoration: AdminTokens.box(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: AdminText.ts(12.5, FontWeight.w700, AdminTokens.ink)),
          const SizedBox(height: 4),
          Text(
            '$metricLabel: ${faNumber(value)}',
            style: AdminText.ts(11.5, FontWeight.w500, AdminTokens.muted),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.max,
    required this.step,
    required this.bandCount,
    required this.unrecorded,
    required this.offMap,
  });

  final int max;
  final int step;
  final int bandCount;
  final List<MapProvince> unrecorded;
  final List<MapProvince> offMap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 4, 2),
      child: Wrap(
        spacing: 16,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'راهنمای رنگ',
            style: AdminText.ts(12.5, FontWeight.w800, AdminTokens.ink),
          ),
          for (var band = 0; band < bandCount; band++)
            _LegendSwatch(
              color: _IranMap._ramp[
                  (band * (_IranMap._ramp.length / bandCount)).floor().clamp(
                        0,
                        _IranMap._ramp.length - 1,
                      )],
              label: band == bandCount - 1
                  ? '${faNumber(band * step + 1)}+'
                  : '${faNumber(band * step + 1)}–${faNumber((band + 1) * step)}',
            ),
          Text(
            'بیشترین: ${faNumber(max)}',
            style: AdminText.ts(12, FontWeight.w700, AdminTokens.muted),
          ),
          for (final p in unrecorded)
            Text(
              '${p.name}: ${faNumber(p.value)}',
              style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
            ),
          // نام‌هایی که استان نقشه نیستند (مثلاً شهر در محل تولد)
          for (final p in offMap)
            Text(
              '${p.name}: ${faNumber(p.value)}',
              style: AdminText.ts(12, FontWeight.w600, AdminTokens.muted),
            ),
        ],
      ),
    );
  }
}

class _LegendSwatch extends StatelessWidget {
  const _LegendSwatch({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: AdminText.ts(12.5, FontWeight.w700, AdminTokens.ink),
        ),
      ],
    );
  }
}

/// تراشه‌های منطقه/مرکز — فیلتر دامنه از whitelist همان `/map/`.
class _ScopeChips extends StatelessWidget {
  const _ScopeChips({
    required this.payload,
    required this.onRegion,
    required this.onCenter,
    required this.selectedRegionId,
    required this.selectedCenterId,
    this.onClear,
  });

  final MapPayload payload;
  final ValueChanged<int?> onRegion;
  final ValueChanged<int> onCenter;
  final int selectedRegionId;
  final int selectedCenterId;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      if (onClear != null && (selectedCenterId > 0 || selectedRegionId > 0))
        _Chip(label: 'حذف فیلتر', selected: false, onTap: onClear!),
      for (final region in payload.regions)
        _Chip(
          label:
              '${region.name} · '
              '${faNumber(region.customerCount ?? region.caseCount ?? 0)} نفر',
          selected: region.id == selectedRegionId,
          onTap: () => onRegion(region.id),
        ),
      for (final center in payload.centers)
        _Chip(
          label:
              '${center.name} · '
              '${faNumber(center.customerCount ?? center.caseCount ?? 0)} نفر',
          selected: center.id == selectedCenterId,
          onTap: () => onCenter(center.id),
        ),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 14),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final chip in chips)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 10),
                child: chip,
              ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AdminTokens.radius),
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: selected ? AdminTokens.bluePale : AdminTokens.card,
          borderRadius: BorderRadius.circular(AdminTokens.radius),
          border: Border.all(
            color: selected ? AdminTokens.blue : AdminTokens.border,
          ),
        ),
        child: Text(
          label,
          style: AdminText.ts(
            13,
            FontWeight.w700,
            selected ? AdminTokens.blue : AdminTokens.ink,
          ),
        ),
      ),
    );
  }
}
