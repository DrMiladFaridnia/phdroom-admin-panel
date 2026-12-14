// lib/app/widgets/app_update/app_update_profile_card.dart
//
// کارت «دانلود مستقیم آپدیت» در پروفایل — پیشرفت به مگابایت.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/law/hatef_app_law.dart';
import 'package:smart_admin_app/app/services/app_update/app_update_models.dart';
import 'package:smart_admin_app/app/services/app_update/app_update_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/app/widgets/app_update/app_update_dialog.dart';

class AppUpdateProfileCard extends StatefulWidget {
  const AppUpdateProfileCard({super.key});

  @override
  State<AppUpdateProfileCard> createState() => _AppUpdateProfileCardState();
}

class _AppUpdateProfileCardState extends State<AppUpdateProfileCard> {
  final _svc = AppUpdateService.instance;
  String _current = '';
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _svc.addListener(_tick);
    WidgetsBinding.instance.addPostFrameCallback((_) => _boot());
  }

  @override
  void dispose() {
    _svc.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  Future<void> _boot() async {
    final pkg = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() {
      _current = kIsWeb
          ? 'وب ${AppUpdateService.webBuildId}'
          : '${pkg.version} (${pkg.buildNumber})';
    });
    await _svc.check();
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _download() async {
    final decision = _svc.lastDecision;
    final info = decision?.info;
    if (decision == null || info == null || !info.hasDownload) {
      ToastService().showInfoGlobal('لینک دانلود در دسترس نیست');
      return;
    }
    if (info.mode == AppUpdateMode.link || kIsWeb) {
      await showAppUpdateDialog(
        context,
        decision: decision,
        fromProfile: true,
      );
      return;
    }
    final ok = await _svc.applyUpdate(info);
    if (!mounted) return;
    if (ok) {
      ToastService().showInfoGlobal(
        isNativeApp
            ? 'دانلود تمام شد — نصب را تأیید کنید'
            : 'در حال نوسازی…',
      );
    } else {
      ToastService().showErrorGlobal(_svc.error ?? 'دانلود ناموفق بود');
    }
  }

  @override
  Widget build(BuildContext context) {
    final decision = _svc.lastDecision;
    final info = decision?.info;
    final available = decision?.available == true && info != null;
    // فقط وقتی نسخهٔ سرور از نسخهٔ نصب‌شده جلوتر است دکمه فعال شود.
    final canDownload = available && info.hasDownload;
    final progress = _svc.progress;
    final downloading = _svc.downloading;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(HatefLaw.radiusMd),
        border: Border.all(color: context.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.system_update_alt_rounded, color: context.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'به‌روزرسانی اپلیکیشن',
                    style: HatefTy.titleSmall(context).copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (_svc.checking)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _loaded
                  ? 'نسخهٔ نصب‌شده: $_current'
                  : 'در حال خواندن نسخه…',
              style: HatefTy.bodySmall(context),
            ),
            const SizedBox(height: 4),
            Text(
              !available
                  ? 'نسخهٔ شما به‌روز است.'
                  : 'نسخهٔ جدید آماده است: '
                      '${info!.versionName.isNotEmpty ? info.versionName : info.buildId}'
                      '${info.versionCode > 0 ? ' (${info.versionCode})' : ''}'
                      '${info.sizeBytes > 0 ? ' — حدود ${AppUpdateProgress.mb(info.sizeBytes)}' : ''}',
              style: HatefTy.bodySmall(context).copyWith(
                color: available ? context.primary : context.onSurfaceVariant,
                fontWeight: available ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            if (downloading && progress != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress.fraction > 0 ? progress.fraction : null,
                  minHeight: 10,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${progress.receivedLabel} از ${progress.totalLabel}'
                '${progress.fraction > 0 ? '  •  ${(progress.fraction * 100).round()}٪' : ''}',
                style: HatefTy.bodySmall(context),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _svc.checking || downloading
                        ? null
                        : () => _svc.check(),
                    child: const Text('بررسی مجدد'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: (!canDownload || downloading) ? null : _download,
                    icon: Icon(
                      kIsWeb
                          ? Icons.refresh_rounded
                          : Icons.download_rounded,
                      size: 18,
                    ),
                    label: Text(
                      downloading
                          ? 'دانلود…'
                          : (kIsWeb ? 'نوسازی' : 'دانلود مستقیم'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
