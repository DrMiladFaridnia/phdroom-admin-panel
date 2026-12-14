// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/components/_iran_map_card.dart

import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_maps/maps.dart';

import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_admin_metrics_card.dart';

/// کارت «مراکز فعال به تفکیک استان» — نقشه واقعی ایران با پکیج SyncFusion Maps
///
/// هنگام بردن موس روی هر استان، Tooltip آمار آن استان نمایش داده میشود.
class AdminMetricsIranMapCard extends StatefulWidget {
  const AdminMetricsIranMapCard({super.key, this.showHeader = true});

  /// در حالت موبایل هدر جداگانه بالای کارت نمایش داده می‌شود
  final bool showHeader;

  @override
  State<AdminMetricsIranMapCard> createState() =>
      _AdminMetricsIranMapCardState();
}

class _AdminMetricsIranMapCardState extends State<AdminMetricsIranMapCard> {
  /// تا پایان اسکرول تند، SfMaps mount نشود تا لگ نگیرد؛ بعد ثابت می‌ماند.
  bool _heavyReady = false;

  late final List<_ProvinceStat> _stats = [
    _ProvinceStat('al', 'البرز', 4, '۱۱۲', 78, '۶۲٫۴٪'),
    _ProvinceStat('ar', 'اردبیل', 3, '۹۴', 61, '۵۸٫۹٪'),
    _ProvinceStat(
      'azgh',
      'آذربایجان غربی',
      4,
      '۱۲۰',
      79,
      '۶۵٫۸٪',
      'آذربایجان غربی',
    ),
    _ProvinceStat(
      'azsh',
      'آذربایجان شرقی',
      5,
      '۱۴۵',
      96,
      '۶۶٫۲٪',
      'آذربایجان شرقی',
    ),
    _ProvinceStat('bu', 'بوشهر', 2, '۶۸', 41, '۶۰٫۳٪'),
    _ProvinceStat(
      'ch',
      'چهارمحال و بختیاری',
      2,
      '۵۲',
      33,
      '۶۳٫۵٪',
      'چهارمحال و بختیاری',
    ),
    _ProvinceStat('fa', 'فارس', 8, '۳۴۵', 186, '۶۸٫۵٪'),
    _ProvinceStat('gi', 'گیلان', 5, '۲۱۰', 132, '۶۲٫۹٪'),
    _ProvinceStat('go', 'گلستان', 3, '۹۸', 58, '۵۹٫۲٪'),
    _ProvinceStat('ham', 'همدان', 3, '۸۵', 54, '۶۳٫۵٪'),
    _ProvinceStat('hor', 'هرمزگان', 3, '۱۰۴', 62, '۵۹٫۶٪'),
    _ProvinceStat('il', 'ایلام', 2, '۴۶', 27, '۵۸٫۷٪'),
    _ProvinceStat('esf', 'اصفهان', 6, '۲۸۰', 172, '۶۱٫۴٪'),
    _ProvinceStat('ker', 'کرمان', 4, '۱۳۲', 84, '۶۳٫۶٪'),
    _ProvinceStat('kersh', 'کرمانشاه', 3, '۱۱۰', 68, '۶۱٫۸٪'),
    _ProvinceStat('khr', 'خراسان رضوی', 6, '۲۶۵', 158, '۵۹٫۶٪'),
    _ProvinceStat('khj', 'خراسان جنوبی', 2, '۵۸', 36, '۶۲٫۱٪'),
    _ProvinceStat('khsh', 'خراسان شمالی', 2, '۶۱', 39, '۶۳٫۹٪'),
    _ProvinceStat('khu', 'خوزستان', 5, '۱۸۵', 112, '۶۰٫۵٪'),
    _ProvinceStat(
      'khg',
      'کهگیلویه و بویراحمد',
      2,
      '۴۸',
      28,
      '۵۸٫۳٪',
      'کهگیلویه و بویراحمد',
    ),
    _ProvinceStat('ko', 'کردستان', 3, '۸۹', 56, '۶۲٫۹٪'),
    _ProvinceStat('lo', 'لرستان', 3, '۷۶', 47, '۶۱٫۸٪'),
    _ProvinceStat('mar', 'مرکزی', 3, '۹۲', 57, '۶۲٫۰٪'),
    _ProvinceStat('maz', 'مازندران', 5, '۱۹۵', 121, '۶۲٫۱٪'),
    _ProvinceStat('qaz', 'قزوین', 2, '۷۲', 45, '۶۲٫۵٪'),
    _ProvinceStat('qom', 'قم', 2, '۶۵', 43, '۶۶٫۲٪'),
    _ProvinceStat('sem', 'سمنان', 2, '۵۴', 34, '۶۳٫۰٪'),
    _ProvinceStat(
      'si',
      'سیستان و بلوچستان',
      3,
      '۸۸',
      52,
      '۵۹٫۱٪',
      'سیستان و بلوچستان',
    ),
    _ProvinceStat('teh', 'تهران', 9, '۴۱۲', 236, '۶۹٫۷٪'),
    _ProvinceStat('yaz', 'یزد', 2, '۶۷', 44, '۶۵٫۷٪'),
    _ProvinceStat('za', 'زنجان', 2, '۵۹', 37, '۶۲٫۷٪'),
  ];

  late final MapShapeSource _shapeSource = MapShapeSource.network(
    SmartImage.toUrl('assets/images/iran_provinces.json'),
    shapeDataField: 'abbr',
    dataCount: _stats.length,
    primaryValueMapper: (int index) => _stats[index].abbr,
    dataLabelMapper: (int index) => _stats[index].labelForMap,
    shapeColorValueMapper: (int index) => _stats[index].centers,
    shapeColorMappers: [
      MapColorMapper(
        from: 1,
        to: 3,
        color: const Color(0xFFBFE5D3), // کم
      ),
      MapColorMapper(
        from: 4,
        to: 6,
        color: const Color(0xFF8FD4B2), // متوسط
      ),
      MapColorMapper(
        from: 7,
        to: 9,
        color: const Color(0xFF4FB485), // زیاد
      ),
    ],
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _armHeavyWhenIdle());
  }

  void _armHeavyWhenIdle() {
    if (!mounted || _heavyReady) return;
    if (Scrollable.recommendDeferredLoadingForContext(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _armHeavyWhenIdle());
      return;
    }
    setState(() => _heavyReady = true);
  }

  @override
  Widget build(BuildContext context) {
    return AdminMetricsCard(
      title: widget.showHeader ? 'مراکز فعال به تفکیک استان' : null,
      child: RepaintBoundary(
        child: !_heavyReady
            ? const Center(
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
              )
            : SfMaps(
                layers: [
                  MapShapeLayer(
                    source: _shapeSource,
                    color: const Color(0xFFD9EAE1),
                    strokeColor: AdminMetricsColors.white,
                    strokeWidth: 1,
                    // لیبل ثابت روی همهٔ استان‌ها هنگام اسکرول خیلی سنگین است
                    showDataLabels: false,
                    shapeTooltipBuilder: _buildTooltip,
                    selectionSettings: const MapSelectionSettings(
                      color: Color(0xFF0E8F5C),
                      strokeColor: Colors.white,
                      strokeWidth: 1.4,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildTooltip(BuildContext context, int index) {
    final stat = _stats[index];

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AdminMetricsColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AdminMetricsColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF14213D).withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 3),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AdminMetricsColors.green,
                ),
              ),
              const SizedBox(width: 6),
              Text(stat.faName, style: AdminMetricsTextStyles.bodyStrong(12.5)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'مراکز فعال: ${stat.activeCentersFa}',
            style: AdminMetricsTextStyles.body(11.5),
          ),
          const SizedBox(height: 2),
          Text(
            'کاربران: ${stat.usersFa}',
            style: AdminMetricsTextStyles.body(11.5),
          ),
          const SizedBox(height: 2),
          Text(
            'معرفیها: ${stat.referralsFa}',
            style: AdminMetricsTextStyles.body(11.5),
          ),
          const SizedBox(height: 2),
          Text(
            'نرخ موفقیت: ${stat.successRate}',
            style: AdminMetricsTextStyles.body(11.5),
          ),
        ],
      ),
    );
  }
}

/// آمار یک استان برای نمایش روی نقشه
class _ProvinceStat {
  const _ProvinceStat(
    this.abbr,
    this.faName,
    this.centers,
    this.users,
    this.referrals,
    this.successRate, [
    this.mapLabel,
  ]);

  final String abbr;
  final String faName;
  final int centers;
  final String users;
  final int referrals;
  final String successRate;
  final String? mapLabel;

  String get labelForMap => mapLabel ?? faName;

  String get activeCentersFa => AdminMetricsTextStyles.fa(centers);
  String get usersFa => users;
  String get referralsFa => AdminMetricsTextStyles.fa(referrals);
}
