// lib/app/widgets/topbar/_topbar.dart

// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;
import 'package:go_router/go_router.dart';
import 'package:dropdown_button2/dropdown_button2.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/static/static.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/app/widgets/sidebar_menu/sidebar_omnibar.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/app/core/helpers/field_styles/acnoo_dropdown_style.dart';
import 'package:smart_admin_app/app/core/helpers/responsive/responsive_value_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/customer_back_history.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/admin_footer_nav/admin_footer_nav.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/hatef_header_back_button/hatef_header_back_button.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/date_helper.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/media_url.dart';
import 'package:smart_admin_app/app/core/utils/notification_navigation.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/system_core_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/matchmaking/pages/pair_analysis_args.dart';
import 'package:smart_admin_app/shared/routing/route_helpers.dart';

// 🧩 کیت مشترک دیالوگ‌های پنل — دیالوگ «تنظیم مرکز» روی همین Shell
// ساخته می‌شود (همان استایل ایجاد/اطلاعات تخفیف).
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

// ✅ ایمپورت مدل SelectionOption
import 'package:smart_admin_app/shared/_host/app/models/selection_option.dart';

import 'dart:async';

import 'package:smart_admin_app/app/admin/features/shell_route_wrapper/pages/topbar/page_identity_header.dart';

// ============================================================
// ✅ Part files - ترتیب مهم است
// ============================================================
part '_notification_icon_button.dart';
part '_user_profile_avatar.dart';
part '_center_selection_button.dart';

// ============================================================
// TopBarWidget
// ============================================================
class TopBarWidget extends StatelessWidget implements PreferredSizeWidget {
  const TopBarWidget({super.key, this.onMenuTap});

  /// دسکتاپ: باز/بسته کردن سایدبار. موبایل: فلش بازگشت دست نخورده می‌مانَد.
  final VoidCallback? onMenuTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final authProvider = Provider.of<AuthProvider>(context);
    final now = DateTime.now();
    final dateLabel = DateHelper.toPersianDateFull(now);
    final timeLabel = DateHelper.toPersianTime(now);

    // جستجو و تغییر مرکز از سایدبار به هدر آمده‌اند (کنار تاریخ، سمت چپ).
    // دسکتاپ: آیکن منو برای جمع/باز سایدبار؛ موبایل: فقط فلش بازگشت.
    GoRouter? router;
    try {
      router = GoRouter.of(context);
    } on Object {
      router = null;
    }

    AppBar buildBar() {
      // مشتری: فلش روی صفحات داخلی (جزئیات و …)؛ خانه/تب ریشه نه.
      // ادمین موبایل: بدون فلش فقط روی ۳ ریشهٔ فوتر؛ بقیه همیشه بازگشت.
      final String? loc = customerCurrentLocation(context);
      final bool hideBack = (authProvider.userType == 'customer')
          ? !shouldShowCustomerHeaderBack(context, location: loc)
          : adminFooterShowsOnPath(loc ?? '');
      final bool compactDesktop = AdminDesktopLayout.isCompactOf(context);
      final Widget? chromeLeading = hideBack
          ? null
          : HatefHeaderBackButton(
              onPressed: () => customerHeaderBack(context),
              tooltip: 'بازگشت',
            );

      final Widget? desktopMenu = onMenuTap == null
          ? null
          : IconButton(
              onPressed: onMenuTap,
              tooltip: 'منو',
              icon: Icon(
                Icons.menu_rounded,
                size: compactDesktop ? 20 : 22,
              ),
            );

      final Widget? leading = rf.ResponsiveValue<Widget?>(
        context,
        conditionalValues: [
          rf.Condition.largerThan(
            name: BreakpointName.MD.name,
            value: desktopMenu,
          ),
        ],
        defaultValue: chromeLeading,
      ).value;

      final double? toolbarH = compactDesktop
          ? AdminDesktopLayout.compactTopBarHeight
          : rf.ResponsiveValue<double?>(
              context,
              conditionalValues: [
                rf.Condition.largerThan(
                  name: BreakpointName.SM.name,
                  value: 68,
                ),
              ],
            ).value;

      return AppBar(
        leading: leading,
        automaticallyImplyLeading: false,
        leadingWidth: leading == null ? 0 : null,
        title: const PageIdentityHeader(),
        centerTitle: false,
        titleSpacing: 0,
        toolbarHeight: toolbarH,
        backgroundColor: Colors.white,
        foregroundColor: cs.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(
          bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.45)),
        ),
        actions: [
          // compact: فقط ساعت کوتاه؛ تاریخ کامل روی مانیتور راحت.
          if (MediaQuery.sizeOf(context).width >= 720)
            Padding(
              padding: EdgeInsetsDirectional.only(end: compactDesktop ? 4 : 8),
              child: _HeaderMetaChip(
                icon: Icons.calendar_today_rounded,
                label: compactDesktop ? timeLabel : dateLabel,
                trailing: compactDesktop ? null : timeLabel,
              ),
            ),
          if (!(authProvider.userType == 'customer')) ...[
            // موبایل: همبرگر در actions — leading مالِ فلش بازگشت است و ژست
            // لبهٔ Drawer خاموش شده تا بک کار کند؛ بدون این دکمه منو قفل می‌شد.
            // فقط وقتی leading همان فلش است (نه همبرگر دسکتاپ).
            if (onMenuTap != null &&
                chromeLeading != null &&
                identical(leading, chromeLeading))
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: IconButton(
                  tooltip: 'منو',
                  onPressed: onMenuTap,
                  style: IconButton.styleFrom(
                    backgroundColor: cs.primary.withValues(alpha: 0.07),
                    foregroundColor: cs.primary,
                  ),
                  icon: const Icon(Icons.menu_rounded),
                ),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: _HeaderQuickSearchButton(
                onPressed: () => openHeaderOmnibar(context),
              ),
            ),
            // فقط وقتی واقعاً بیش از یک دامنه دارد دیده می‌شود.
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 4),
              child: CenterSelectionButton(iconOnly: true),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: IconButton(
                tooltip: 'پشتیبانی',
                onPressed: () => context.go('/support/admin'),
                style: IconButton.styleFrom(
                  backgroundColor: cs.primary.withValues(alpha: 0.07),
                  foregroundColor: cs.primary,
                ),
                icon: const Icon(Icons.support_agent_rounded),
              ),
            ),
          ] else
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 4),
              child: CartBadgeButton(),
            ),
          // اعلان سیستم فقط برای کارمند — توکن مشتری به /system/notifications
          // می‌خورد و ۴۰۱ می‌دهد (لود خراب + Broken pipe).
          if (!(authProvider.userType == 'customer'))
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 12),
              child: NotificationIconButton(),
            ),
        ],
      );
    }

    if (router == null) return buildBar();
    return ListenableBuilder(
      listenable: router.routerDelegate,
      builder: (context, _) => buildBar(),
    );
  }

  @override
  Size get preferredSize => const Size(double.infinity, 64);
}

/// Opens the global clinic/command search dialog (also bound to Ctrl+K).
Future<void> openHeaderOmnibar(BuildContext context) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) {
      final width = MediaQuery.sizeOf(ctx).width;
      final height = MediaQuery.sizeOf(ctx).height;
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: width < 560 ? width - 32 : 520,
            // ارتفاع ثابت تا لیست نتایج فضای کافی داشته باشد
            maxHeight: height < 700 ? height * 0.78 : 620,
            minHeight: 360,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.manage_search_rounded,
                      color: Theme.of(ctx).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'جستجوی سریع',
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Ctrl+K',
                        style: Theme.of(ctx).textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'بستن',
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: SidebarOmnibar(
                    onMenuFilter: (_) {},
                    autofocus: true,
                    inlineResults: true,
                    onNavigate: () {
                      if (Navigator.of(ctx).canPop()) {
                        Navigator.of(ctx).pop();
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _HeaderQuickSearchButton extends StatelessWidget {
  const _HeaderQuickSearchButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    if (!wide) {
      return IconButton(
        tooltip: 'جستجو (Ctrl+K)',
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: cs.primary.withValues(alpha: 0.07),
          foregroundColor: cs.primary,
        ),
        icon: const Icon(Icons.search_rounded),
      );
    }
    return Tooltip(
      message: 'جستجوی سریع · Ctrl+K',
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 40,
          constraints: const BoxConstraints(minWidth: 200, maxWidth: 280),
          padding: const EdgeInsetsDirectional.only(start: 12, end: 10),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 18, color: cs.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'جستجوی مراجع، پرونده، نوبت…',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  '⌘K',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderMetaChip extends StatelessWidget {
  const _HeaderMetaChip({
    required this.icon,
    required this.label,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final compact = AdminDesktopLayout.isCompactOf(context);
    return Container(
      height: compact ? 34 : 40,
      padding: EdgeInsetsDirectional.only(
        start: compact ? 8 : 10,
        end: compact ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(compact ? 10 : 12),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 13 : 15, color: cs.primary),
          SizedBox(width: compact ? 6 : 8),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: compact ? 120 : 220),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: compact ? 12 : null,
                color: cs.onSurface,
              ),
            ),
          ),
          if (trailing != null && trailing!.isNotEmpty) ...[
            SizedBox(width: compact ? 6 : 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                trailing!,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: cs.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// 🛒 CartBadgeButton — شمارنده سبد از CartProvider (#94/#95)
// ============================================================
class CartBadgeButton extends StatelessWidget {
  const CartBadgeButton({super.key});

  @override
  Widget build(BuildContext context) {
    final count = Provider.of<CartProvider>(context).itemCount;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 4),
      child: IconButton(
        tooltip: 'سبد خرید',
        onPressed: () => context.go('/customer-dashboard/cart'),
        icon: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.shopping_cart_outlined),
            if (count > 0)
              Positioned(
                top: -4,
                right: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  constraints: const BoxConstraints(minWidth: 18),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
