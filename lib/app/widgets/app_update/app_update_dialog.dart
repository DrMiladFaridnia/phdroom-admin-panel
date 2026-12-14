// lib/app/widgets/app_update/app_update_dialog.dart

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/law/hatef_app_law.dart';
import 'package:smart_admin_app/app/services/app_update/app_update_models.dart';
import 'package:smart_admin_app/app/services/app_update/app_update_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';

Future<void> showAppUpdateDialog(
  BuildContext context, {
  required AppUpdateDecision decision,
  bool fromProfile = false,
}) async {
  final info = decision.info;
  if (info == null || !decision.available) return;
  final forced = decision.forced || decision.effectiveMode == AppUpdateMode.force;
  await showDialog<void>(
    context: context,
    barrierDismissible: !forced,
    builder: (ctx) => PopScope(
      canPop: !forced,
      child: _AppUpdateDialogBody(
        decision: decision,
        info: info,
        forced: forced,
        fromProfile: fromProfile,
      ),
    ),
  );
}

class _AppUpdateDialogBody extends StatefulWidget {
  const _AppUpdateDialogBody({
    required this.decision,
    required this.info,
    required this.forced,
    required this.fromProfile,
  });

  final AppUpdateDecision decision;
  final AppUpdateInfo info;
  final bool forced;
  final bool fromProfile;

  @override
  State<_AppUpdateDialogBody> createState() => _AppUpdateDialogBodyState();
}

class _AppUpdateDialogBodyState extends State<_AppUpdateDialogBody> {
  final _svc = AppUpdateService.instance;

  @override
  void initState() {
    super.initState();
    _svc.addListener(_onTick);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _svc.markPrompted();
      if (widget.decision.effectiveMode == AppUpdateMode.auto &&
          !_svc.downloading) {
        await _start();
      }
    });
  }

  @override
  void dispose() {
    _svc.removeListener(_onTick);
    super.dispose();
  }

  void _onTick() {
    if (mounted) setState(() {});
  }

  Future<void> _start() async {
    final ok = await _svc.applyUpdate(widget.info);
    if (!mounted) return;
    if (ok) {
      if (!widget.forced) Navigator.of(context).pop();
      if (isNativeApp) {
        ToastService().showInfoGlobal(
          'فایل آماده است — نصب را در پنجرهٔ سیستم تأیید کنید',
        );
      }
    } else {
      ToastService().showErrorGlobal(_svc.error ?? 'آپدیت انجام نشد');
    }
  }

  Future<void> _later() async {
    await _svc.markSkipped(widget.info);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final progress = _svc.progress;
    final downloading = _svc.downloading;
    final title = info.message.isNotEmpty
        ? info.message
        : (widget.forced ? 'به‌روزرسانی لازم است' : 'نسخهٔ جدید آماده است');

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HatefLaw.radiusMd),
      ),
      title: Text(
        title,
        style: HatefTy.titleMedium(context).copyWith(fontWeight: FontWeight.w800),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'نسخهٔ فعلی: ${widget.decision.currentName} (${widget.decision.currentCode})\n'
            'نسخهٔ جدید: ${info.versionName.isEmpty ? info.buildId : info.versionName}'
            '${info.versionCode > 0 ? ' (${info.versionCode})' : ''}',
            style: HatefTy.bodySmall(context),
          ),
          if (info.changelog.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final line in info.changelog.take(5))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('• ', style: HatefTy.bodySmall(context)),
                    Expanded(
                      child: Text(line, style: HatefTy.bodySmall(context)),
                    ),
                  ],
                ),
              ),
          ],
          if (downloading && progress != null) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: progress.fraction > 0 ? progress.fraction : null,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 8),
            Text(
              '${progress.receivedLabel} از ${progress.totalLabel}'
              '${progress.fraction > 0 ? ' — ${(progress.fraction * 100).round()}٪' : ''}',
              style: HatefTy.bodySmall(context).copyWith(
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (!widget.forced && !downloading)
          TextButton(
            onPressed: _later,
            child: Text(
              widget.fromProfile ? 'بستن' : 'بعداً',
              style: HatefTy.labelLarge(context),
            ),
          ),
        FilledButton(
          onPressed: downloading ? null : _start,
          child: Text(
            downloading
                ? 'در حال دانلود…'
                : (kIsWebLabel ? 'نوسازی صفحه' : 'دانلود و نصب'),
            style: HatefTy.labelLarge(context).copyWith(
              color: context.onPrimary,
            ),
          ),
        ),
      ],
    );
  }

  bool get kIsWebLabel =>
      widget.info.platform == 'web';
}

/// پس از بالا آمدن اپ یک‌بار نسخه را چک می‌کند.
class AppUpdateBootstrap extends StatefulWidget {
  const AppUpdateBootstrap({super.key, required this.child});

  final Widget child;

  @override
  State<AppUpdateBootstrap> createState() => _AppUpdateBootstrapState();
}

class _AppUpdateBootstrapState extends State<AppUpdateBootstrap> {
  bool _ran = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    if (_ran || !mounted) return;
    _ran = true;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    final svc = AppUpdateService.instance;
    final decision = await svc.check();
    if (!mounted) return;
    if (!await svc.shouldPrompt(decision)) return;
    final nav = Navigator.maybeOf(context, rootNavigator: true);
    if (nav == null || !mounted) return;
    await showAppUpdateDialog(context, decision: decision);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
