// lib/app/pages/dashboard/pages/_admin_metrics_dashboard/mobile/_recent_introductions.dart

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/mobile/_mobile_cards.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

/// سرتیتر بخش «آخرین معرفی‌ها» با لینک مشاهده همه
class MobileIntroSectionHeader extends StatelessWidget {
  const MobileIntroSectionHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: MobileAdvisorTextStyles.sectionTitle(context),
          ),
        ),
        const _SeeAll(),
      ],
    );
  }
}

class _SeeAll extends StatelessWidget {
  const _SeeAll();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          IconsaxPlusLinear.arrow_left,
          size: 16,
          color: MobileAdvisorColors.blue(context),
        ),
        const SizedBox(width: 6),
        Text('مشاهده همه', style: MobileAdvisorTextStyles.link(context)),
      ],
    );
  }
}

/// لیست افقی کارت‌های معرفی‌های اخیر
class MobileRecentIntroductions extends StatelessWidget {
  const MobileRecentIntroductions({super.key});

  @override
  Widget build(BuildContext context) {
    final items = _items(context);
    return SizedBox(
      height: MobileAdvisorSpacing.introCardSize.toDouble() + 8,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (context, index) => const SizedBox(width: 14),
        itemBuilder: (context, index) => _IntroCard(item: items[index]),
      ),
    );
  }
}

class _IntroItem {
  const _IntroItem({
    required this.name,
    required this.by,
    required this.per,
    required this.status,
    required this.statusColor,
    required this.perColor,
    required this.date,
  });

  final String name;
  final String by;
  final String per;
  final String status;
  final Color statusColor;
  final Color perColor;
  final String date;
}

List<_IntroItem> _items(BuildContext context) => [
  _IntroItem(
    name: 'امیر محمدی و نرگس احمدی',
    by: 'سارا محمدی',
    per: '۸۹٪',
    status: 'جلسه برگزار شده',
    statusColor: MobileAdvisorColors.green(context),
    perColor: MobileAdvisorColors.green(context),
    date: '۲۷ اردیبهشت ۱۴۰۴',
  ),
  _IntroItem(
    name: 'علی احمدی و مریم کاظمی',
    by: 'نگار رضایی',
    per: '۷۶٪',
    status: 'در انتظار جلسه',
    statusColor: MobileAdvisorColors.orange(context),
    perColor: MobileAdvisorColors.orange(context),
    date: '۲۶ اردیبهشت ۱۴۰۴',
  ),
  _IntroItem(
    name: 'حسین کریمی و نازنین قربانی',
    by: 'محمد احمدی',
    per: '۶۲٪',
    status: 'در حال بررسی',
    statusColor: MobileAdvisorColors.textSecondary(context),
    perColor: MobileAdvisorColors.blue(context),
    date: '۲۵ اردیبهشت ۱۴۰۴',
  ),
  _IntroItem(
    name: 'مهدی موسوی و فاطمه کریمی',
    by: 'علی رضایی',
    per: '۸۴٪',
    status: 'جلسه برگزار شده',
    statusColor: MobileAdvisorColors.green(context),
    perColor: MobileAdvisorColors.green(context),
    date: '۲۴ اردیبهشت ۱۴۰۴',
  ),
];

class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.item});

  final _IntroItem item;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: MobileAdvisorSpacing.introCardSize.toDouble(),
      height: MobileAdvisorSpacing.introCardSize.toDouble(),
      child: MobileAdvisorCard(
        radius: 18,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // آواتارهای روی‌هم + Badge درصد
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _StackedAvatars(),
                const Spacer(),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: MobileAdvisorColors.soft(context, item.perColor),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    item.per,
                    style: TextStyle(
                      fontFamily: MobileAdvisorTextStyles.fontFamily,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: item.perColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // نام افراد (وسط)
            Text(
              item.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: MobileAdvisorTextStyles.bodyStrong(context, 14.5),
            ),
            const SizedBox(height: 6),
            // معرفی توسط (وسط)
            Text(
              'معرفی توسط: ${item.by}',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MobileAdvisorTextStyles.body(context, 12),
            ),
            const Spacer(),
            // وضعیت (وسط)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: MobileAdvisorColors.soft(context, item.statusColor),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                item.status,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: MobileAdvisorTextStyles.fontFamily,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: item.statusColor,
                ),
              ),
            ),
            const SizedBox(height: 8),
            // تاریخ (وسط)
            Text(
              item.date,
              textAlign: TextAlign.center,
              style: MobileAdvisorTextStyles.body(context, 11.5),
            ),
          ],
        ),
      ),
    );
  }
}

/// دو تصویر پروفایل دایره‌ای (مرد + زن) روی هم — همپوشانی کمتر / فاصله بیشتر
class _StackedAvatars extends StatelessWidget {
  const _StackedAvatars();

  static const double _size = 46;
  static const double _overlap = 24;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _size + _overlap,
      height: _size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: 0,
            top: 0,
            child: _Avatar(
              path: 'assets/images/gender_image/girls.png',
              fallback: Icon(
                Icons.person,
                size: 20,
                color: MobileAdvisorColors.purple(context),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: _Avatar(
              path: 'assets/images/gender_image/boys.png',
              fallback: Icon(
                Icons.person,
                size: 20,
                color: MobileAdvisorColors.blue(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.path, required this.fallback});

  final String path;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _StackedAvatars._size,
      height: _StackedAvatars._size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: context.cardBackground, width: 2),
        boxShadow: [
          BoxShadow(
            color: context.cardShadowColor,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: SmartImage.asset(
          path,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: MobileAdvisorColors.soft(
              context,
              MobileAdvisorColors.blue(context),
              alpha: 0.12,
            ),
            child: fallback,
          ),
        ),
      ),
    );
  }
}
