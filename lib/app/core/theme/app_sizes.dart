import 'package:flutter/material.dart';

class Spacing {
  const Spacing(this.mobile, this.desktop);
  final double mobile;
  final double desktop;
}

abstract final class AppSizes {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  static const double radiusSm = 10;
  static const double radiusMd = 16;
  static const double radiusLg = 20;
  static const double radiusPill = 999;

  static const double radiusCard = radiusLg;
  static const double radiusControl = 12;
  static const double radiusChip = 8;

  static const double touchTarget = 44;

  static const double buttonHeightSm = touchTarget;
  static const double buttonHeightMd = 48;
  static const double buttonHeightLg = 52;

  static const double pillHeight = 26;
  static const double pillHeightSm = 22;

  static const double progressHeight = 12;

  static const double buttonBorderWidth = 1.4;

  static const double fieldHeight = 52;
  static const double searchFieldHeight = 44;
  static const double fieldIconBox = 40;
  static const double fieldIconSize = 20;

  static const double searchFieldWidth = 290;
  static const double sortButtonWidth = 182;

  static const double titleIconSize = 26;
  static const double buttonIconSize = 20;

  static const double badgeIconSize = 16;

  static const EdgeInsets fieldPadding =
      EdgeInsets.symmetric(horizontal: lg, vertical: 14);
  static const EdgeInsets fieldPaddingCompact =
      EdgeInsets.symmetric(horizontal: md);

  static const Spacing pagePadding = Spacing(lg, xl);
  static const Spacing contentMaxWidth = Spacing(double.infinity, 1080);
}