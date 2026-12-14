// lib/app/widgets/commerce_admin/admin_dialog_shell.dart
// Helper مشترک بازکردن دیالوگ‌های ادمین روی Shell واحد پروژه (KitModal).
// هیچ دیالوگ ادمینی هدر/فوتر/دکمهٔ اختصاصی خارج از این کیت نمی‌سازد (Â§7).
// دیالوگ‌های موبایل (Bottom Sheet) قانون جداگانهٔ mobile_dialog_kit را دارند.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/customer/widgets/mobile_dialogs/mobile_dialog_kit.dart';

/// بازکردن یک دیالوگ ادمین روی Shell واحد پروژه:
/// • دسکتاپ (≥1100px): KitModal روی Overlay
/// • موبایل: Bottom Sheet از کیت موبایل (MDialogs)
/// body/footer را خودش می‌سازد؛ `close(value)` = pop با نتیجه (true = موفق).
/// [onClose] اختیاری است: اگر فرمی «تغییرات ذخیره‌نشده» دارد، دکمهٔ بستن
/// (و هندل شیت موبایل) به‌جای pop مستقیم، همان را صدا می‌زند.
///
/// ابعاد دسکتاپ به `min(requested, viewport×0.92/0.88)` clamp می‌شوند تا
/// روی لپ‌تاپ کوچک بریده نشوند. دکمه‌ها فقط در [actions] — نه داخل body.
Future<T?> showAdminDialog<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  IconData? icon,
  required Widget body,
  List<Widget> actions = const [],
  double width = 760,
  double height = 620,
  VoidCallback? onClose,
  bool expandSheet = false,
}) {
  if (!DialogKit.isDesktopShell(context)) {
    return showMobileDialog<T>(
      context,
      _AdminMobileSheet(
        title: title,
        subtitle: subtitle,
        icon: icon,
        body: body,
        actions: actions,
        onClose: onClose,
        // روی موبایل همیشه یک اسکرول واحد (هدر غیرثابت).
        expand: true,
      ),
    );
  }
  final view = MediaQuery.sizeOf(context);
  final clampedWidth = math.min(width, view.width * 0.92);
  final clampedHeight = math.min(height, view.height * 0.88);
  return DialogKit.show<T>(
    context,
    (ctx) => KitModal(
      title: title,
      subtitle: subtitle,
      headerLeading: icon == null ? null : KitLeadingIcon(icon: icon),
      width: clampedWidth,
      height: clampedHeight,
      onClose: onClose ?? () => Navigator.of(ctx).pop(),
      body: body,
      footer: actions.isEmpty
          ? const SizedBox.shrink()
          : Row(mainAxisAlignment: MainAxisAlignment.end, children: actions),
    ),
  );
}

/// دکمهٔ اصلیِ Platform-Aware: روی دسکتاپ KitPrimaryButton و روی
/// موبایل MDialogPrimaryButton (فول‌عرض) — وضعیت loading را از طریق
/// [busy] روی هر دو پلتفرم حفظ می‌کند. جایگزینِ ValueListenableBuilder
/// + KitPrimaryButton خام در `actions` دیالوگ‌های فرم.
class AdminPrimaryButton extends StatelessWidget {
  const AdminPrimaryButton({
    super.key,
    required this.busy,
    required this.label,
    this.onPressed,
    this.icon,
    this.enabled = true,
    this.trailingIcon = false,
  });

  final ValueNotifier<bool> busy;
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool enabled;
  final bool trailingIcon;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: busy,
      builder: (ctx, isBusy, _) {
        final effectiveOnPressed = (isBusy || !enabled) ? null : onPressed;
        if (!DialogKit.isDesktopShell(ctx)) {
          return SizedBox(
            width: double.infinity,
            child: MDialogPrimaryButton(
              label: label,
              icon: icon,
              onPressed: effectiveOnPressed,
            ),
          );
        }
        return KitPrimaryButton(
          label: label,
          icon: icon,
          loading: isBusy,
          trailingIcon: trailingIcon,
          onPressed: effectiveOnPressed,
        );
      },
    );
  }
}

/// Sheet موبایلِ دیالوگ‌های ادمین — همان ساختار KitModal اما با
/// توکن‌های کیت موبایل: هندل، گوشه‌های گرد بالا، هدر با بج و Close،
/// بدنهً اسکرول شونده (Flexible) و دکمه‌های فول‌عرضِ CTA در انتها.
class _AdminMobileSheet extends StatelessWidget {
  const _AdminMobileSheet({
    required this.title,
    this.subtitle,
    this.icon,
    required this.body,
    required this.actions,
    this.onClose,
    this.expand = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget body;
  final List<Widget> actions;
  final VoidCallback? onClose;

  /// شیت تقریباً تمام‌صفحه — برای درخت/فرم‌هایی که با ارتفاع حداقلی جمع می‌شوند.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final keyboard = MDialogs.keyboardInset(context);
    final bottomInset = MDialogs.bottomSafeInset(context);
    final buttons = _mobileButtons();

    return Directionality(
      textDirection: TextDirection.rtl,
      // کیبوردِ موبایل خودِ BottomSheet را بالا نمی‌آورد؛ این پدینگ
      // جای viewInsets را می‌گیرد وگرنه فیلدِ در حال تایپ زیر کیبورد
      // می‌ماند و فرم «به هم ریخته» به‌نظر می‌رسد.
      // (اگر showMobileDialog قبلاً viewInsets را خنثی کرده باشد، keyboard=۰ است.)
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // ارتفاع را به فضای واقعیِ والد clamp می‌کنیم تا فوترِ دکمه‌ها
            // زیر لبهٔ صفحه/ناوبری بریده نشود و اسکرول از دست نرود.
            final sheetCap = MDialogs.sheetMaxHeight(context);
            final maxH = constraints.maxHeight.isFinite
                ? math.min(sheetCap, constraints.maxHeight)
                : sheetCap;
            return ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: expand ? maxH : 0,
                maxHeight: maxH,
              ),
              child: Material(
                // سفید — پس‌زمینهٔ خاکستری (F3F6FB) بدنه را «خالی/خاکستری» نشان می‌داد
                color: Colors.white,
                elevation: 16,
                shadowColor: const Color(0xFF06122E).withValues(alpha: 0.28),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(MDialogs.sheetRadius),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    // ریل + هندل ثابت (برای کشیدن شیت).
                    Container(
                      height: MDialogs.accentRail,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.centerStart,
                          end: AlignmentDirectional.centerEnd,
                          colors: [
                            palette.primary500,
                            Color.lerp(
                              palette.primary500,
                              const Color(0xFF38BDF8),
                              0.5,
                            )!,
                            palette.primary500.withValues(alpha: 0),
                          ],
                          stops: const [0.0, 0.35, 1.0],
                        ),
                      ),
                    ),
                    Container(
                      width: MDialogs.handleW,
                      height: MDialogs.handleH,
                      margin: const EdgeInsets.only(top: 10, bottom: 4),
                      decoration: BoxDecoration(
                        color: MDialogs.handle,
                        borderRadius:
                            BorderRadius.circular(MDialogs.pillRadius),
                      ),
                    ),
                    // هدر + بدنه داخل یک اسکرول واحد.
                    // SliverFillRemaining(hasScrollBody: true) بدنه‌های Column
                    // بدون اسکرولِ داخلی را سرریز می‌کرد و اسکرول را می‌کشت؛
                    // این‌جا همیشه یک SingleChildScrollView داریم تا هم فرم‌های
                    // Column و هم ListViewهای shrinkWrap‌شده پیمایش شوند.
                    // دکمه‌ها فوترِ چسبان می‌مانند تا همیشه در دید باشند.
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: MDialogs.pageGap,
                        ),
                        child: LayoutBuilder(
                          builder: (context, bodyConstraints) {
                            return SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: bodyConstraints.maxHeight,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const SizedBox(height: 4),
                                    _mobileTitleRow(palette),
                                    const SizedBox(height: 12),
                                    body,
                                    const SizedBox(height: 8),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    if (buttons.isNotEmpty)
                      Material(
                        color: Colors.white,
                        elevation: 6,
                        shadowColor:
                            const Color(0xFF06122E).withValues(alpha: 0.12),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            MDialogs.pageGap,
                            12,
                            MDialogs.pageGap,
                            12 + bottomInset,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < buttons.length; i++) ...[
                                if (i > 0) const SizedBox(height: 10),
                                buttons[i],
                              ],
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _mobileTitleRow(AppColorPalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(
                        palette.primary500,
                        const Color(0xFF38BDF8),
                        0.15,
                      )!,
                      Color.lerp(
                        palette.primary500,
                        const Color(0xFF0A2A6E),
                        0.28,
                      )!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: MDialogs.tintLift(palette.primary500),
                ),
                child: Icon(icon, size: 22, color: Colors.white),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: MDialogs.title.copyWith(
                      letterSpacing: -0.2,
                      height: 1.35,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: MDialogs.subtitle.copyWith(height: 1.4),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Container(
                    width: 32,
                    height: 3,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      gradient: LinearGradient(
                        colors: [
                          palette.primary500,
                          palette.primary500.withValues(alpha: 0.15),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Builder(
              builder: (context) => Material(
                color: const Color(0xFFF3F6FB),
                shape: CircleBorder(
                  side: BorderSide(
                    color: MDialogs.border.withValues(alpha: 0.9),
                  ),
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onClose ??
                      () => Navigator.of(
                            context,
                            rootNavigator: true,
                          ).maybePop(),
                  child: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: MDialogs.inkDeep,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          height: 1,
          color: MDialogs.border.withValues(alpha: 0.7),
        ),
      ],
    );
  }

  /// تبدیل دکمه‌های دسکتاپی به معادلِ فول‌عرضِ کیت موبایل.
  /// ترتیب موبایل: اول تایید/اعمال (بالا)، بعد انصراف/ثانویه (پایین).
  ///
  /// `Spacer` / `Expanded` فقط برای `Row` فوتر دسکتاپ است. اگر همان ویجت
  /// داخل `Column` شیت بماند، در بیلد خروجی (assert حذف شده) `applyParentData`
  /// می‌ترکد و به‌جای فرم یک جعبهٔ خاکستری `#C4C4C4` کل بدنه را می‌پوشاند.
  /// در دیباگ همان خطا خورده می‌شود و فرم دیده می‌شود — برای همین فقط
  /// «بعضی تراکنش‌ها» در نسخهٔ نصب‌شده خالی به‌نظر می‌رسیدند.
  List<Widget> _mobileButtons() {
    Widget mapAction(Widget a) {
      if (a is AdminPrimaryButton) return a;
      if (a is KitPrimaryButton) {
        return SizedBox(
          width: double.infinity,
          child: MDialogPrimaryButton(
            label: a.label,
            icon: a.icon,
            onPressed: a.onPressed,
          ),
        );
      }
      if (a is KitSecondaryButton) {
        return SizedBox(
          width: double.infinity,
          child: MDialogSecondaryButton(
            label: a.label,
            icon: a.icon,
            onPressed: a.onPressed,
          ),
        );
      }
      return SizedBox(width: double.infinity, child: a);
    }

    final primaries = <Widget>[];
    final secondaries = <Widget>[];
    for (final a in actions) {
      if (a is SizedBox || a is Spacer || a is Flexible) continue;
      final mapped = mapAction(a);
      if (a is KitSecondaryButton) {
        secondaries.add(mapped);
      } else {
        // AdminPrimaryButton / KitPrimaryButton / ListenableBuilder و …
        primaries.add(mapped);
      }
    }

    final out = <Widget>[];
    for (final w in [...primaries, ...secondaries]) {
      if (out.isNotEmpty) out.add(const SizedBox(height: 10));
      out.add(w);
    }
    return out;
  }
}

/// Confirm با عنوان/متن/دلیل اختیاری â€” برای suspend/resume/cancel/deactivate/resolve.
/// Â§61: اگر Backend دلیل می‌خواهد requireReason=true (متن در resultReason برمی‌گردد).
class AdminConfirmResult {
  final bool confirmed;
  final String reason;
  const AdminConfirmResult(this.confirmed, this.reason);
}

Future<AdminConfirmResult> showAdminConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'تأیید',
  bool danger = false,
  bool requireReason = false,
  String reasonLabel = 'دلیل',
  String? detail,
  IconData? icon,
}) async {
  // قانون: همهٔ دیالوگ‌ها باید هدر آیکون‌دار داشته باشند (KitLeadingIcon).
  // پیش‌فرض: هشدار برای اکشن‌های خطرناک، در غیر این صورت تأیید/سؤال.
  final effectiveIcon =
      icon ??
      (danger ? Icons.warning_amber_rounded : Icons.help_outline_rounded);
  final state = GlobalKey<_AdminConfirmBodyState>();
  // Capture reason before the dialog State is disposed on pop.
  var capturedReason = detail?.trim() ?? '';
  final result = await showAdminDialog<bool>(
    context,
    title: title,
    icon: effectiveIcon,
    width: 460,
    height: requireReason ? 380 : 280,
    body: _AdminConfirmBody(
      key: state,
      message: message,
      initialReason: detail ?? '',
      requireReason: requireReason,
      reasonLabel: reasonLabel,
    ),
    actions: [
      KitSecondaryButton(
        label: 'انصراف',
        width: 110,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      const SizedBox(width: 10),
      KitPrimaryButton(
        label: confirmLabel,
        width: 140,
        background: danger ? const Color(0xFFDC2626) : null,
        onPressed: () {
          final reason = state.currentState?.reason.trim() ?? '';
          if (requireReason && reason.isEmpty) {
            state.currentState?.showReasonError();
            return;
          }
          capturedReason = reason;
          Navigator.of(context, rootNavigator: true).pop(true);
        },
      ),
    ],
  );
  return AdminConfirmResult(result == true, capturedReason);
}

class _AdminConfirmBody extends StatefulWidget {
  const _AdminConfirmBody({
    super.key,
    required this.message,
    required this.initialReason,
    required this.requireReason,
    required this.reasonLabel,
  });

  final String message;
  final String initialReason;
  final bool requireReason;
  final String reasonLabel;

  @override
  State<_AdminConfirmBody> createState() => _AdminConfirmBodyState();
}

class _AdminConfirmBodyState extends State<_AdminConfirmBody> {
  late final TextEditingController _reasonCtrl;
  bool _reasonError = false;

  String get reason => _reasonCtrl.text;

  @override
  void initState() {
    super.initState();
    _reasonCtrl = TextEditingController(text: widget.initialReason);
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  void showReasonError() {
    setState(() => _reasonError = true);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // متنِ confirm از سرور یا نامِ رکورد می‌آید و بلند می‌شود؛ با فیلدِ دلیل
    // (۳ خط) روی گوشیِ کوتاه از شیت رد می‌شود، پس خودِ بدنه اسکرول می‌کند.
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          Text(
            widget.message,
            style: TextStyle(
              fontFamily: DialogKit.font,
              fontSize: 14,
              height: 1.9,
              color: palette.onSurfaceVariant,
            ),
          ),
          if (widget.requireReason) ...[
            const SizedBox(height: 16),
            KitFieldLabel(widget.reasonLabel, required: true),
            TextField(
              controller: _reasonCtrl,
              maxLines: 3,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: palette.onSurface,
              ),
              onChanged: (_) {
                if (_reasonError) setState(() => _reasonError = false);
              },
              decoration: kitInputDecoration(
                context,
                hintText: 'دلیل این اقدام را بنویسید…',
              ),
            ),
            if (_reasonError)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'ثبت دلیل الزامی است.',
                  style: TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 12,
                    color: DialogKit.required,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// بدنهٔ مشترک Loading/Empty/Error برای صفحه‌ها و دیالوگ‌ها (Â§47).
class CommerceFeedbackBody extends StatelessWidget {
  const CommerceFeedbackBody({
    super.key,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.child,
    this.isEmpty = false,
    this.emptyText = 'موردی یافت نشد',
  });

  final bool loading;
  final String error;
  final VoidCallback onRetry;
  final bool isEmpty;
  final String emptyText;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                color: palette.primary500,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'در حال دریافت اطلاعات…',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: palette.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }
    if (error.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 34,
              color: Color(0xFFDC2626),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 13,
                  color: palette.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 14),
            KitSecondaryButton(label: 'تلاش مجدد', onPressed: onRetry),
          ],
        ),
      );
    }
    if (isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inbox_rounded,
              size: 34,
              color: palette.onSurfaceVariant,
            ),
            const SizedBox(height: 10),
            Text(
              emptyText,
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 13,
                color: palette.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }
    return child;
  }
}
