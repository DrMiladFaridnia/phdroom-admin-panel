// lib/app/pages/system/components/general_usages_income.dart

import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;
import 'package:responsive_grid/responsive_grid.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/shadow_container/_shadow_container.dart';
import 'package:smart_admin_app/shared/_host/generated/l10n.dart' as l;
import 'package:smart_admin_app/shared/_host/app/core/static/static.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';

class GeneralUsagesIncome extends StatefulWidget {
  const GeneralUsagesIncome({super.key});

  @override
  State<GeneralUsagesIncome> createState() => _GeneralUsagesIncomeState();
}

class _GeneralUsagesIncomeState extends State<GeneralUsagesIncome> {
  // داده‌های کاربران
  final List<(String, String, String)> _userInfo = [
    (
      "آرلین مک‌کوی",
      "برنامه‌ریز رویداد",
      "assets/images/static_images/avatars/person_images/person_image_11.jpeg",
    ),
    (
      "رالف ادواردز",
      "مدرس زبان",
      "assets/images/static_images/avatars/person_images/person_image_12.jpeg",
    ),
    (
      "دون لین",
      "مربی بدنسازی",
      "assets/images/static_images/avatars/person_images/person_image_13.jpeg",
    ),
    (
      "جنی ویلسون",
      "طراح UI/UX",
      "assets/images/static_images/avatars/person_images/person_image_09.jpeg",
    ),
    (
      "ماروین مک‌کینی",
      "تولیدکننده محتوا",
      "assets/images/static_images/avatars/person_images/person_image_10.jpeg",
    ),
    (
      "رابرت فاکس",
      "مهندس نرم‌افزار",
      "assets/images/static_images/avatars/person_images/person_image_11.jpeg",
    ),
    (
      "کودی فیشر",
      "مدیر محصول",
      "assets/images/static_images/avatars/person_images/person_image_12.jpeg",
    ),
    (
      "جین کوپر",
      "تحلیلگر داده",
      "assets/images/static_images/avatars/person_images/person_image_13.jpeg",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final lang = l.S.of(context);
    final titleSize = responsiveValue<double>(context, xs: 18, md: 20, lg: 20);
    final _padding = responsiveValue<double>(
      context,
      xs: 16,
      sm: 16,
      md: 16,
      lg: 24,
    );
    final theme = Theme.of(context);

    return ShadowContainer(
      contentPadding: EdgeInsets.all(_padding),
      customHeader: Padding(
        padding: EdgeInsets.fromLTRB(_padding, _padding, _padding, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'کاربران',
              style: theme.textTheme.titleLarge?.copyWith(fontSize: titleSize),
            ),
            TextButton(
              onPressed: () {},
              child: Text(
                'مشاهده همه',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
      child: SizedBox(
        height: 400,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: _padding / 2),
          itemCount: _userInfo.length,
          itemBuilder: (context, index) {
            final _user = _userInfo[index];
            return Container(
              width: 200,
              margin: EdgeInsets.only(right: 12),
              child: UserProfileCardWidget(
                imagePath: _user.$3,
                name: _user.$1,
                subtitle: _user.$2,
                onpressed: () {},
              ),
            );
          },
        ),
      ),
    );
  }
}
