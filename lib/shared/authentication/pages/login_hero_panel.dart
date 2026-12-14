// lib/app/pages/authentication/widgets/login_hero_panel.dart
//
// پنل معرفی کنار کارت ورود — متن‌ها مطابق فرآیند کسب‌وکار سامانهٔ
// همسان‌گزینی (docs/matchmaking-business-process.md) نوشته شده‌اند و
// همهٔ رنگ‌ها از تم رنگی سامانه (context getters) می‌آیند.
//
// استایل ۴ باکس قابلیت عیناً از الگوی reference گرفته شده: کاشی آیکون با
// پس‌زمینهٔ رنگی ملایم (tint)، آیکون و متن زیرعنوان به رنگ accent و
// فاصله‌های ۲۴px؛ فقط رنگ‌ها به‌جای مقادیر ثابت از تم سامانه می‌آیند.

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/authentication/pages/login_style.dart';

class LoginHeroPanel extends StatelessWidget {
  const LoginHeroPanel({
    super.key,
    this.showFeatures = true,
    this.showTitle = true,
  });

  /// در موبایل فقط نشان (badge) از پنل لازم است؛
  /// ۴ باکس به‌صورت گرید ۲×۲ زیر کارت فرم نمایش داده می‌شود.
  final bool showFeatures;

  /// تایتل «همسان‌گزینی هوشمندتر…» — در موبایل خاموش است.
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _ProBadge(),
        if (showTitle) ...[
          const SizedBox(height: 26),
          const _HeroTitle(),
        ],
        if (showFeatures) ...[
          const SizedBox(height: 32),
          // ۴ باکس بزرگ و کنار هم، زیر متن و در راستای پایین کارت فرم
          // (Row با Expanded خودش کل عرض پنل را پر می‌کند)
          const LoginFeatureStrip(),
        ],
      ],
    );
  }
}

class _ProBadge extends StatelessWidget {
  const _ProBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('heroBadge'),
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(LoginSizes.boxRadius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.favorite_rounded, color: context.primary, size: 18),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'همسرگزینی آگاهانه، با همراهی مشاور و هوش مصنوعی',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroTitle extends StatelessWidget {
  const _HeroTitle();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: LoginSizes.heroTextMaxWidth),
      child: Column(
        children: [
          Text(
            'همسان‌گزینی،',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              height: 1.35,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text.rich(
            TextSpan(
              text: 'هوشمندتر ',
              style: TextStyle(
                color: context.primary,
                fontSize: 32,
                height: 1.35,
                fontWeight: FontWeight.w900,
              ),
              children: const [
                TextSpan(
                  text: 'از همیشه',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          Text(
            'از آزمون شخصیت و تحلیل هوشمند پرونده تا مشاوره و پیگیری\nدر یک سامانهٔ یکپارچه و امن',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              fontSize: 15,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 🧲 چهار باکس قابلیت — استایل مطابق reference (کاشی رنگی + زیرعنوان accent)
// ============================================================

class _FeatureSpec {
  const _FeatureSpec({
    required this.title,
    required this.caption,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String caption;
  final IconData icon;
  final Color accent;

  /// پس‌زمینهٔ ملایم کاشی آیکون — هم‌خانوادهٔ tint در reference ولی از تم.
  Color get tint => accent.withValues(alpha: 0.15);
}

class LoginFeatureStrip extends StatelessWidget {
  const LoginFeatureStrip({super.key, this.asGrid = false});

  /// true در موبایل: ۴ باکس به‌صورت گرید ۲×۲ (دو بالا، دو پایین)
  final bool asGrid;

  @override
  Widget build(BuildContext context) {
    final items = [
      _FeatureSpec(
        title: 'پروفایل هویتی',
        caption: 'کامل و مستند',
        icon: Icons.badge_outlined,
        accent: context.primary,
      ),
      _FeatureSpec(
        title: 'آزمون شخصیت',
        caption: 'علمی و معتبر',
        icon: Icons.psychology_outlined,
        accent: context.info,
      ),
      _FeatureSpec(
        title: 'تحلیل هوشمند',
        caption: 'پیشنهاد دقیق',
        icon: Icons.auto_awesome_rounded,
        accent: context.warning,
      ),
      _FeatureSpec(
        title: 'مشاوره و پیگیری',
        caption: 'تا تشکیل پروندهٔ زوج',
        icon: Icons.support_agent_rounded,
        accent: context.success,
      ),
    ];

    // حالت موبایل: گرید ۲×۲ — دو کارت بالا، دو کارت پایین
    if (asGrid) {
      return Column(
        key: const Key('featureRow'),
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < 2; r++) ...[
            if (r > 0) const SizedBox(height: 12),
            Row(
              // (بدون stretch — قد کارت‌ها ثابت است و stretch داخل
              // SingleChildScrollView قد بی‌نهایت تحمیل می‌کند)
              children: [
                for (var c = 0; c < 2; c++) ...[
                  if (c > 0) const SizedBox(width: 12),
                  // Expanded تا نصف عرضِ واقعِ بلوک (نه عرض صفحه) را
                  // بگیرد و در تابلت زیر سقف ۵۳۹ سرریز نشود
                  Expanded(
                    child: _FeatureCard(
                      spec: items[r * 2 + c],
                      key: ValueKey(items[r * 2 + c].title),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      );
    }

    // ۴ کارت همیشه کنار هم (یک ردیف) — نه ۲×۲
    return Row(
      key: const Key('featureRow'),
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 24),
          Expanded(
            child: _FeatureCard(spec: items[i], key: ValueKey(items[i].title)),
          ),
        ],
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({super.key, required this.spec});

  final _FeatureSpec spec;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: LoginSizes.heroCardHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
      decoration: BoxDecoration(
        color: context.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: context.cardShadowColor,
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: LoginSizes.heroIconTile,
            height: LoginSizes.heroIconTile,
            decoration: BoxDecoration(
              color: spec.tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(spec.icon, color: spec.accent, size: 26),
          ),
          const SizedBox(height: 10),
          Text(
            spec.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.onSurface,
              fontSize: 16,
              height: 1.25,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            spec.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: spec.accent,
              fontSize: 13,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
