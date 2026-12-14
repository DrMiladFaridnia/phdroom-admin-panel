import 'package:flutter/scheduler.dart';

/// `ChangeNotifier.notifyListeners` نباید از داخل `build`/`didChangeDependencies`
/// /`redirect` صدا زده شود؛ `markNeedsBuild` در آن لحظه مجاز نیست.
///
/// در حالت debug آن assert پرت می‌کند و صدازننده‌ای که پیش از `await` این کار را
/// کرده (مثل `PermissionCacheProvider._startLoad`) وضعیت `isLoading = true` را
/// برای همیشه قفل می‌کند — چون هیچ rebuild دیگری رخ نمی‌دهد، صفحه در اسپینر
/// می‌ماند و درخواست لیست/جزئیات هرگز ارسال نمی‌شود.
///
/// فقط در فاز `idle` (و post-frame) همان لحظه اطلاع بده؛ در بقیهٔ فازهای فریم
/// (build/layout/paint/microtask وسط فریم) به انتهای فریم موکول کن.
void notifySafely(void Function() notifyNow) {
  final binding = SchedulerBinding.instance;
  final phase = binding.schedulerPhase;
  if (phase == SchedulerPhase.idle ||
      phase == SchedulerPhase.postFrameCallbacks) {
    notifyNow();
    return;
  }
  binding.addPostFrameCallback((_) => notifyNow());
}
