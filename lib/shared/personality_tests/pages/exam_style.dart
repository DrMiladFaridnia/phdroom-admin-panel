// lib/app/pages/customer/exam_style.dart
//
// پالت رنگی و اندازه‌های صفحه «آزمون‌های من» — Counseling Dashboard Design

import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';

import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam.dart';

/// پالت رنگی صفحهٔ «آزمون‌های من»؛ همه مقدارها از طرح نمونه‌برداری شده‌اند.
abstract final class ExamColors {
  static const Color pageBackground = Color(0xFFF1F9FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE3EAF0);

  static const Color ink = Color(0xFF0E1634);
  static const Color inkSoft = Color(0xFF5A6784);
  static const Color inkFaint = Color(0xFF8A94AC);

  /// سبز اصلی دکمه‌ها و وضعیت‌ها.
  static const Color green = Color(0xFF019662);
  static const Color greenDeep = Color(0xFF00824F);
  static const Color greenSoft = Color(0xFFE8F8F3);
  static const Color stripBackground = Color(0xFFE9F8F4);

  /// بنفش پیشرفت آزمون کتل.
  static const Color purple = Color(0xFF9E6DEC);
  static const Color purpleInk = Color(0xFF661FCA);
  static const Color purpleSoft = Color(0xFFF5EFFE);
  static const Color bannerLeft = Color(0xFFF4F3FE);
  static const Color bannerRight = Color(0xFFEDE6FD);

  static const Color blue = Color(0xFF1D40C8);
  static const Color blueSoft = Color(0xFFE4F1FE);
  static const Color graySoft = Color(0xFFECF1F4);

  static const Color progressTrack = Color(0xFFE3EBEC);

  /// نشان «آزمون نیمه‌تمام دارید» روی بنر: بنفش کم‌رنگ با جوهر بنفش پررنگ.
  static const Color bannerBadgeBackground = Color(0xFFE4D6FA);
  static const Color bannerBadgeInk = Color(0xFF5E17C5);

  /// پس‌زمینهٔ تصویر کارت هر آزمون.
  static const LinearGradient cattellArt = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEFE7FD), Color(0xFFC9B6F5)],
  );
  static const LinearGradient neoArt = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF3F6E9), Color(0xFFBFDCC6)],
  );
  static const LinearGradient mbtiArt = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFF3E6), Color(0xFFF3CBA8)],
  );
  static const LinearGradient shakleArt = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE7F7FB), Color(0xFFA6DBEC)],
  );
  static const LinearGradient blueArt = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE4F1FE), Color(0xFFA8C8E8)],
  );
}

/// پس‌زمینهٔ کارت بر اساس نوع آزمون — هر دو صفحه (کاتالوگ و «آزمون‌های من»)
/// از همین نقشه می‌خوانند تا رنگ یک آزمون دو جا فرق نکند.
LinearGradient examGradientForType(String examType) {
  switch (examType.toUpperCase()) {
    case 'NEO':
      return ExamColors.neoArt;
    case 'CATTELL':
      return ExamColors.cattellArt;
    case 'PMC':
      return ExamColors.mbtiArt;
    case 'EPI':
      return ExamColors.shakleArt;
    default:
      return ExamColors.blueArt;
  }
}

/// اندازه‌های صفحهٔ «آزمون‌های من» (بوم ۱۴۱۲، پیکسل‌به‌پیکسل).
abstract final class ExamSizes {
  static const double contentMaxWidth = 1100;
  static const double pagePadding = 24;

  static const double pageTitleSize = 32.0;
  static const double pageSubtitleSize = 16.0;
  static const double titleIconSize = 24.0;
  static const double viewAllHeight = 36.0;

  static const double bannerHeight = 158;
  static const double bannerRadius = 16.0;
  static const double bannerArtWidth = 276;
  static const double bannerBadgeHeight = 28.0;
  static const double bannerTitleSize = 20.0;
  static const double bannerBodySize = 16.0;
  static const double bannerButtonWidth = 206;
  static const double bannerButtonHeight = 40.0;

  static const double filterHeight = 40.0;
  static const double filterRadius = 8.0;
  static const double filterGap = 8.0;
  static const double filterLabelSize = 14.0;
  static const double searchWidth = 280.0;
  static const double sortWidth = 140.0;

  static const double cardRadius = 16.0;
  static const double cardPadding = 16.0;
  static const double artHeight = 133;
  static const double artRadius = 12.0;
  static const double artBadgeHeight = 28.0;
  static const double artBadgeTop = 8.0;
  static const double artBadgeInset = 10.0;
  static const double badgeIconSize = 14.0;
  static const double badgeTextSize = 12.0;

  /// نشانِ روی تصویر کمی پهن‌تر از نشانِ داخل برشِ طرح (۱۱۰ تا ۱۱۷) است تا
  /// همیشه روی آن را بپوشاند و دو نشان کنار هم دیده نشود.
  static const double artBadgeMinWidth = 124;
  static const double cardTitleSize = 16.0;
  static const double cardBodySize = 14.0;
  static const double chipHeight = 24.0;
  static const double chipTextSize = 12.0;
  static const double progressHeight = 6.0;
  static const double buttonHeight = 36.0;
  static const double buttonRadius = 8.0;

  static const double gridGap = 16.0;
  static const double sectionGap = 16.0;

  static const double stripHeight = 48.0;
  static const double stripRadius = 8.0;
  static const double stripTextSize = 14.0;

  /// در اپ نصب‌شده همیشه یک کارت در ردیف (خواست کاربر)؛ در وب دو ستون
  /// برای دسکتاپ و یک ستون برای گوشی.
  static int columns(BuildContext context) =>
      appChromeModeOf(context) || ResponsiveBreakpoints.of(context).isPhone ? 1 : 2;

  /// کمترین عرضِ هر کارت آزمون در ردیفِ کاتالوگ؛ زیر این عدد دو دکمهٔ
  /// کنار هم و متن عنوان له می‌شوند، پس به‌جای له شدن ستون کم می‌گردد.
  static const double storeCardMinWidth = 260.0;

  /// ستون‌های کاتالوگ خرید («لیست آزمون‌ها») — خواست کاربر: چهار آزمون در
  /// هر ردیف روی میز و یکی در حالت موبایل. عرضِ واقعیِ داخلِ پنل ملاک
  /// است، نه عرضِ پنجره (سایدبار شل و پدینگ پنل از آن کم می‌شود)؛ هر جا
  /// چهار کارت ۲۶۰پیکسلی جا نشد، سقف روی سه/دو/یکی می‌نشیند.
  static int storeColumns(double contentWidth) {
    final fit = ((contentWidth + gridGap) / (storeCardMinWidth + gridGap))
        .floor();
    return fit.clamp(1, 4);
  }

  /// حاشیهٔ بیرونی صفحه در وب — همان عددِ صفحهٔ اخبار و دوره‌ها (۱۶)،
  /// تا بک‌گراند تم‌دار از لبهٔ محتوا شروع شود.
  static const double webPageMargin = 16;
  static const double webCardRadius = 20.0;
  static const double webCardPadding = 20.0;
}

/// رنگ و آیکون هر وضعیت، همان‌طور که در طرح آمده است.
extension ExamStatusVisual on ExamStatus {
  Color get ink => switch (this) {
    ExamStatus.ready => ExamColors.blue,
    ExamStatus.inProgress => ExamColors.purpleInk,
    ExamStatus.completed => ExamColors.green,
  };

  Color get soft => switch (this) {
    ExamStatus.ready => ExamColors.blueSoft,
    ExamStatus.inProgress => ExamColors.purpleSoft,
    ExamStatus.completed => ExamColors.greenSoft,
  };

  IconData get icon => switch (this) {
    ExamStatus.ready => Icons.play_circle_outline,
    ExamStatus.inProgress => Icons.schedule,
    ExamStatus.completed => Icons.check_circle,
  };
}
