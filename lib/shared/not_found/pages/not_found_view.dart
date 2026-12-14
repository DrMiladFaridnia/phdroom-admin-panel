// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

// 🌎 Project imports:
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/mobile_states/hatef_empty_art.dart';
import 'package:smart_admin_app/shared/_host/widgets/smart_image.dart';

/// صفحهٔ ۴۰۴ — چیدمان شبیه دیجی‌کالا: عنوان → اکشن → تصویر شفاف.
class NotFoundView extends StatelessWidget {
  const NotFoundView({super.key});

  void _goHome(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.isAuthenticated && auth.userType != 'customer') {
      context.go('/dashboard');
      return;
    }
    if (auth.userType == 'customer') {
      // مسیر مشتری در اپ ادمین ثبت نشده — به ورود برگرد.
      context.go('/authentication/signin');
      return;
    }
    context.go('/authentication/signin');
  }

  void _goBack(BuildContext context) {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
      return;
    }
    _goHome(context);
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    // نشست ادمین فعال: ۴۰۴ را نشان نده — مستقیم داشبورد.
    if (auth.isAuthenticated && auth.userType != 'customer') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/dashboard');
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final p = context.palette;

    return Scaffold(
      backgroundColor: p.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'صفحه‌ای که دنبال آن بودید پیدا نشد!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTypeScale.family,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: p.onSurface,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => _goBack(context),
                    style: TextButton.styleFrom(
                      foregroundColor: p.primary500,
                    ),
                    child: const Text(
                      'بازگشت',
                      style: TextStyle(
                        fontFamily: AppTypeScale.family,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  SmartImage.asset(
                    HatefEmptyArt.asset(HatefEmptyKind.notFound),
                    width: 280,
                    height: 280,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.travel_explore_rounded,
                      size: 88,
                      color: p.primary500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// دسترسی نیست — نشست پاک نمی‌شود؛ فقط همین صفحه نشان داده می‌شود.
class AccessDeniedView extends StatelessWidget {
  const AccessDeniedView({super.key});

  void _goHome(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.isAuthenticated && auth.userType != 'customer') {
      context.go('/dashboard');
      return;
    }
    context.go('/authentication/signin');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline_rounded, size: 72, color: p.primary500),
                  const SizedBox(height: 16),
                  Text(
                    'دسترسی ندارید',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTypeScale.family,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: p.onSurface,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'این بخش برای کارکنان است. حساب شما همچنان وارد است.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTypeScale.family,
                      fontSize: 14,
                      color: p.onSurfaceVariant,
                      height: 1.7,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () async {
                      final auth =
                          Provider.of<AuthProvider>(context, listen: false);
                      if (auth.userType == 'customer') {
                        await auth.logout(wipeBiometric: false);
                        if (context.mounted) {
                          context.go('/authentication/signin');
                        }
                        return;
                      }
                      _goHome(context);
                    },
                    style: TextButton.styleFrom(foregroundColor: p.primary500),
                    child: const Text(
                      'بازگشت',
                      style: TextStyle(
                        fontFamily: AppTypeScale.family,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
