// lib/app/pages/shell_route_wrapper/components/topbar/center_selection_guard.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_selection_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/_dynamic_theme_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/auth_provider.dart'; // ✅ اضافه شد
import 'package:smart_admin_app/shared/routing/route_helpers.dart';

// ✅ ایمپورت مدل SelectionOption
import 'package:smart_admin_app/shared/_host/app/models/selection_option.dart';

// ✅ ایمپورت دیالوگ
import 'package:smart_admin_app/app/admin/features/shell_route_wrapper/pages/topbar/_topbar.dart';

/// ویجت نگهبان برای نمایش اجباری دیالوگ انتخاب مرکز
class CenterSelectionGuard extends StatefulWidget {
  final Widget child;

  const CenterSelectionGuard({super.key, required this.child});

  @override
  State<CenterSelectionGuard> createState() => _CenterSelectionGuardState();
}

class _CenterSelectionGuardState extends State<CenterSelectionGuard> {
  bool _dialogShown = false;
  bool _isChecking = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _isInitialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowDialog();
    });
  }

  @override
  void didUpdateWidget(CenterSelectionGuard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isInitialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // ✅ اگر کاربر لاگ‌اوت کرده، دیالوگ را نشان نده
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        if (!authProvider.isAuthenticated) {
          _dialogShown = false;
          _isChecking = false;
          return;
        }
        _checkAndShowDialog();
      });
    }
  }

  void _checkAndShowDialog() {
    if (_isChecking || !_isInitialized) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final authProvider = Provider.of<AuthProvider>(
        context,
        listen: false,
      );
      // ✅ متقاضی نیازی به دیالوگ انتخاب مرکز ادمین ندارد
      if ((authProvider.userType == 'customer')) return;

      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );

      final bool needsSelection =
          centerProvider.centerId == -1 && centerProvider.regionId == -1;

      if (needsSelection && !_dialogShown) {
        _showForceDialog();
      } else if (!needsSelection) {
        _dialogShown = false;
      }
    });
  }

  void _showForceDialog() {
    if (_dialogShown || !mounted) return;
    _dialogShown = true;
    _isChecking = true;

    final selectionProvider = Provider.of<CenterSelectionProvider>(
      context,
      listen: false,
    );
    final centerProvider = Provider.of<CenterProvider>(context, listen: false);

    if (selectionProvider.options.isEmpty) {
      selectionProvider
          .loadOptions(
            currentCenterId: centerProvider.centerId,
            currentRegionId: centerProvider.regionId,
          )
          .then((_) {
            if (mounted) {
              _isChecking = false;
              _showDialog();
            }
          })
          .catchError((_) {
            if (mounted) {
              _isChecking = false;
              _showDialog();
            }
          });
    } else {
      _isChecking = false;
      _showDialog();
    }
  }

  void _showDialog() {
    if (!mounted) return;

    final selectionProvider = Provider.of<CenterSelectionProvider>(
      context,
      listen: false,
    );

    // 🪟 همان دیالوگِ دکمهٔ هدر، روی Shell مشترک دیالوگ‌ها (KitModal).
    // mandatory: انصراف ندارد و باید یک گزینه انتخاب و اعمال شود.
    showCenterSelectionDialog(
      context,
      options: selectionProvider.options,
      current: selectionProvider.selectedOption,
      mandatory: true,
      onSelected: (option) => _handleSelection(context, option),
    ).then((_) {
      _dialogShown = false;
      _isChecking = false;
    });
  }

  Future<void> _handleSelection(
    BuildContext context,
    SelectionOption option,
  ) async {
    // رنگ تم قبل از اولین await خوانده می‌شود (context بعد از await امن نیست).
    final primaryFallback = context.primary;
    try {
      final selectionProvider = Provider.of<CenterSelectionProvider>(
        context,
        listen: false,
      );
      final centerProvider = Provider.of<CenterProvider>(
        context,
        listen: false,
      );
      final themeProvider = Provider.of<DynamicThemeProvider>(
        context,
        listen: false,
      );
      final sidebarProvider = Provider.of<SidebarMenuProvider>(
        context,
        listen: false,
      );

      // 📌 همان نگاشتِ دکمهٔ هدر (global / region / center)
      final (finalCenterId, finalRegionId) = centerRegionIdsFor(option);

      final result = await selectionProvider.selectOption(
        option: option,
        nextUrl: '/dashboard',
        centerId: finalCenterId,
        regionId: finalRegionId,
      );

      if (result['success']) {
        final token = result['token'];

        centerProvider.setCenter(
          centerId: finalCenterId,
          regionId: finalRegionId,
          token: token,
        );

        applyOptionTheme(themeProvider, primaryFallback, option);

        await sidebarProvider.loadMenus(
          centerId: finalCenterId,
          regionId: finalRegionId,
        );

        if (mounted) {
          _dialogShown = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              context.go(adminSafeRedirect(result['redirect_url']));
            }
          });
        }
      } else {
        if (mounted) {
          _dialogShown = false;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['error'] ?? 'خطا در تغییر مرکز'),
              backgroundColor: Theme.of(context).colorScheme.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
          _checkAndShowDialog();
        }
      }
    } catch (e) {
      if (mounted) {
        _dialogShown = false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا: ${e.toString()}'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        _checkAndShowDialog();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
