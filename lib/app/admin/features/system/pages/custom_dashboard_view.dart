// lib/app/pages/system/custom_dashboard_view.dart

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';

import 'package:smart_admin_app/shared/_host/app/core/static/static.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/widgets.dart';
import 'package:smart_admin_app/app/admin/features/system/pages/components/components.dart';

// ============================================================
// 📌 Custom Dashboard View
// ============================================================
class CustomDashboardView extends StatelessWidget {
  const CustomDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mqSize = MediaQuery.sizeOf(context);
    final padding = responsiveValue<double>(context, xs: 16, lg: 24);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ==========================================================
        // 📌 ردیف اول: ۶ کارت خبری
        // ==========================================================
        _buildNewsAdminCards(theme, mqSize, padding),
        const SizedBox(height: 16),

        // ==========================================================
        // 📌 ردیف دوم: ۴ کارت آمار (دو تا دو تا) + نمودار
        // ==========================================================
        _buildMoreOverviewAndChart(theme, mqSize, padding),
        const SizedBox(height: 16),

        // ==========================================================
        // 📌 ردیف سوم: اسلاید کاربران
        // ==========================================================
        _buildUserSlider(theme, padding),
        const SizedBox(height: 16),

        // ==========================================================
        // 📌 ردیف چهارم: نمودار دایره‌ای + نمودار چندخطی
        // ==========================================================
        _buildPieAndMultipleChart(theme, mqSize, padding),
        const SizedBox(height: 16),

        // ==========================================================
        // 📌 ردیف پنجم: رهگیری تحویل + نمودار منطقه‌ای
        // ==========================================================
        _buildDeliveryAndAreaChart(context, theme, mqSize, padding),
      ],
    );
  }

  // ============================================================
  // 📌 ردیف اول: ۶ کارت خبری
  // ============================================================
  Widget _buildNewsAdminCards(ThemeData theme, Size mqSize, double padding) {
    final _overviewData = [
      (
        "۹۵۰",
        "خوانندگان خبر",
        const Color(0xff1D4ED8),
        "assets/images/widget_images/dashboard_overview_icon/news_admin_icons/news_readers.svg",
      ),
      (
        "۹+",
        "دسته‌بندی",
        const Color(0xff7E00EC),
        "assets/images/widget_images/dashboard_overview_icon/news_admin_icons/category.svg",
      ),
      (
        "۴۰+",
        "زبان",
        const Color(0xffFF5857),
        "assets/images/widget_images/dashboard_overview_icon/news_admin_icons/language.svg",
      ),
      (
        "۸+",
        "بخش ویژه",
        const Color(0xff067CFF),
        "assets/images/widget_images/dashboard_overview_icon/news_admin_icons/featured_section.svg",
      ),
      (
        "۴",
        "فضای تبلیغاتی",
        const Color(0xff07B495),
        "assets/images/widget_images/dashboard_overview_icon/news_admin_icons/ad_spaces.svg",
      ),
      (
        "۹۵۰",
        "اخبار فوری",
        const Color(0xff1D4ED8),
        "assets/images/widget_images/dashboard_overview_icon/news_admin_icons/breaking_news.svg",
      ),
    ];

    return ResponsiveGridRow(
      children: List.generate(_overviewData.length, (index) {
        final _data = _overviewData[index];

        return ResponsiveGridCol(
          lg: mqSize.width < 1400 ? 4 : 2,
          md: mqSize.width < 768 ? 6 : 4,
          xs: mqSize.width < 420 ? 12 : 6,
          child: Container(
            margin: EdgeInsetsDirectional.all(padding / 2),
            constraints: const BoxConstraints.tightFor(height: 200),
            child: BorderOverviewCard(
              iconPath: _data.$4,
              title: Text(
                _data.$1,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                _data.$2,
                style: theme.textTheme.bodyMedium?.copyWith(),
              ),
              iconBackgroundColor: _data.$3,
              border: Border(top: BorderSide(color: _data.$3, width: 6)),
              cardType: BorderOverviewCardType.vertical,
            ),
          ),
        );
      }),
    );
  }

  // ============================================================
  // 📌 ردیف دوم: ۴ کارت آمار (دو تا دو تا) + نمودار
  // ============================================================
  Widget _buildMoreOverviewAndChart(
    ThemeData theme,
    Size mqSize,
    double padding,
  ) {
    final _moreOverviewData = [
      (
        300,
        "اخبار منتشر شده",
        const Color(0xff03BB9A),
        "assets/images/widget_images/dashboard_overview_icon/news_admin_icons/published_news.svg",
      ),
      (
        30,
        "اخبار پیش‌نویس",
        const Color(0xff8004ED),
        "assets/images/widget_images/dashboard_overview_icon/news_admin_icons/draft_news.svg",
      ),
      (
        15,
        "اخبار فوری",
        const Color(0xffFF5A58),
        "assets/images/widget_images/dashboard_overview_icon/news_admin_icons/breaking_news1.svg",
      ),
      (
        40,
        "مجموع وبلاگ‌ها",
        const Color(0xffFF8C08),
        "assets/images/widget_images/dashboard_overview_icon/news_admin_icons/total_blogs.svg",
      ),
    ];

    return ResponsiveGridRow(
      children: [
        // ۴ کارت آمار (دو تا دو تا)
        ResponsiveGridCol(
          lg: mqSize.width < 1400 ? 4 : 3,
          md: mqSize.width < 992 ? 12 : 4,
          child: ResponsiveGridRow(
            children: List.generate(_moreOverviewData.length, (index) {
              final _data = _moreOverviewData[index];
              return ResponsiveGridCol(
                lg: 12,
                md: mqSize.width < 992 ? 6 : 12,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    top: mqSize.width < 992
                        ? (padding / 2.5)
                        : (index == 0 ? padding / 2.5 : 0),
                    bottom: 12,
                    start: mqSize.width < 992 ? 6 : padding / 2.5,
                    end: mqSize.width < 992 ? 6 : padding / 2.5,
                  ),
                  child: BorderOverviewCard(
                    iconPath: _data.$4,
                    title: Text(
                      _data.$1.toString(),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      _data.$2,
                      style: theme.textTheme.bodyMedium?.copyWith(),
                    ),
                    iconBackgroundColor: _data.$3,
                    border: Border(left: BorderSide(color: _data.$3, width: 6)),
                    cardType: BorderOverviewCardType.horizontal,
                  ),
                ),
              );
            }),
          ),
        ),
        // نمودار
        ResponsiveGridCol(
          lg: mqSize.width < 1400 ? 8 : 9,
          md: mqSize.width < 992 ? 12 : 8,
          child: ConstrainedBox(
            constraints: const BoxConstraints.tightFor(height: 410),
            child: ShadowContainer(
              margin: EdgeInsetsDirectional.all(padding / 2.5),
              headerText: 'آمار تحویل',
              trailing: const FilterDropdownButton(),
              child: const DeliveryCategoryChart(),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 📌 ردیف سوم: اسلاید کاربران
  // ============================================================
  Widget _buildUserSlider(ThemeData theme, double padding) {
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

    return ShadowContainer(
      margin: EdgeInsets.all(padding / 2.5),
      headerText: 'کاربران',
      trailing: TextButton(
        onPressed: () {},
        child: Text(
          'مشاهده همه',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
      child: SizedBox(
        height: 350,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: padding / 2),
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

  // ============================================================
  // 📌 ردیف چهارم: نمودار دایره‌ای + نمودار چندخطی
  // ============================================================
  Widget _buildPieAndMultipleChart(
    ThemeData theme,
    Size mqSize,
    double padding,
  ) {
    return ResponsiveGridRow(
      children: [
        ResponsiveGridCol(
          lg: 6,
          md: 12,
          child: ConstrainedBox(
            constraints: const BoxConstraints.tightFor(height: 430),
            child: ShadowContainer(
              margin: EdgeInsets.all(padding / 2.5),
              headerText: 'دسته‌بندی اخبار',
              child: Align(
                alignment: AlignmentDirectional.center,
                child: _buildPieChart(),
              ),
            ),
          ),
        ),
        ResponsiveGridCol(
          lg: 6,
          md: 12,
          child: ConstrainedBox(
            constraints: const BoxConstraints.tightFor(height: 430),
            child: ShadowContainer(
              margin: EdgeInsets.all(padding / 2.5),
              headerText: 'نمودار چندخطی',
              child: const MultipleLineChart(),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 📌 ردیف پنجم: رهگیری تحویل + نمودار منطقه‌ای
  // ============================================================
  Widget _buildDeliveryAndAreaChart(
    BuildContext context,
    ThemeData theme,
    Size mqSize,
    double padding,
  ) {
    // داده‌های Delivery Tracking
    final List<
      ({
        String senderName,
        String senderAddress,
        String receiverName,
        String receiverAdress,
      })
    >
    _deliverTrackingItem = [
      (
        senderName: 'رالف ادواردز',
        senderAddress: '4140 Parker Rd. Allentown, New Mexico 31134',
        receiverName: 'گای هاوکینز',
        receiverAdress: '4517 Washington Ave. Manchester, Kentucky 39495',
      ),
      (
        senderName: 'آلبرت فلورس',
        senderAddress: '3891 Ranchview Dr. Richardson, California 62639',
        receiverName: 'فلوید مایلز',
        receiverAdress: '4140 Parker Rd. Allentown, New Mexico 31134',
      ),
      (
        senderName: 'بسی کوپر',
        senderAddress: '4140 Parker Rd. Allentown, New Mexico 31134',
        receiverName: 'ترزا وب',
        receiverAdress: '10, kazi nazrul islam avenue, (2nd floor) kawran',
      ),
      (
        senderName: 'بسی کوپر',
        senderAddress: '4140 Parker Rd. Allentown, New Mexico 31134',
        receiverName: 'ترزا وب',
        receiverAdress: '10, kazi nazrul islam avenue, (2nd floor) kawran',
      ),
    ];

    final lang = Localizations.localeOf(context).languageCode == 'fa'
        ? {
            'pending': 'در انتظار',
            'preparing': 'در حال آماده‌سازی',
            'shipping': 'در حال ارسال',
            'cancelled': 'لغو شده',
          }
        : {
            'pending': 'Pending',
            'preparing': 'Preparing',
            'shipping': 'Shipping',
            'cancelled': 'Cancelled',
          };

    return ResponsiveGridRow(
      children: [
        // Delivery Tracking
        ResponsiveGridCol(
          lg: 6,
          md: 12,
          child: ConstrainedBox(
            constraints: BoxConstraints.tightFor(
              height: mqSize.width < 1240
                  ? 428
                  : mqSize.width < 1900
                  ? 614
                  : 500,
            ),
            child: ShadowContainer(
              margin: EdgeInsetsDirectional.all(padding / 2.5),
              contentPadding: EdgeInsets.symmetric(horizontal: padding),
              headerText: 'رهگیری تحویل',
              trailing: Text.rich(
                TextSpan(
                  text: 'مشاهده همه',
                  mouseCursor: SystemMouseCursors.click,
                ),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onTertiary,
                ),
              ),
              child: DefaultTabController(
                length: 4,
                initialIndex: 0,
                child: Column(
                  children: [
                    TabBar(
                      indicatorColor: theme.colorScheme.primary,
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: theme.colorScheme.outline,
                      unselectedLabelColor: theme.colorScheme.onTertiary,
                      tabs: [
                        Tab(text: lang['pending']!),
                        Tab(text: lang['preparing']!),
                        Tab(text: lang['shipping']!),
                        Tab(text: lang['cancelled']!),
                      ],
                    ),
                    Flexible(
                      child: TabBarView(
                        children: List.generate(4, (index) {
                          return ListView.separated(
                            itemCount: _deliverTrackingItem.length,
                            itemBuilder: (context, index) {
                              final _item = _deliverTrackingItem[index];
                              return DeliveryTracking(
                                senderName: _item.senderName,
                                senderAddress: _item.senderAddress,
                                receiverName: _item.receiverName,
                                receiverAddress: _item.receiverAdress,
                              );
                            },
                            separatorBuilder: (c, i) =>
                                const DottedLineBorder(),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // AreaChart
        ResponsiveGridCol(
          lg: 6,
          md: 12,
          child: ConstrainedBox(
            constraints: const BoxConstraints.tightFor(height: 430),
            child: ShadowContainer(
              margin: EdgeInsets.all(padding / 2.5),
              headerText: 'نمودار موسسه‌ای',
              child: const AreaChart(),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 📌 نمودار دایره‌ای
  // ============================================================
  Widget _buildPieChart() {
    final data = [
      const CustomPiChartData(
        color: Color(0xffF0483F),
        label: 'اقتصاد',
        value: 10,
      ),
      const CustomPiChartData(
        color: Color(0xff00BF71),
        label: 'سیاست',
        value: 10,
      ),
      const CustomPiChartData(
        color: Color(0xff0F77EB),
        label: 'سلامت',
        value: 10,
      ),
      const CustomPiChartData(
        color: Color(0xff498DFF),
        label: 'ورزش',
        value: 10,
      ),
      const CustomPiChartData(
        color: Color(0xff6B6CFF),
        label: 'سفر',
        value: 10,
      ),
      const CustomPiChartData(
        color: Color(0xff6BB8FF),
        label: 'خانواده',
        value: 10,
      ),
      const CustomPiChartData(
        color: Color(0xff8424FF),
        label: 'علم',
        value: 10,
      ),
      const CustomPiChartData(
        color: Color(0xffFF7744),
        label: 'فناوری',
        value: 10,
      ),
      const CustomPiChartData(
        color: Color(0xffFFC700),
        label: 'مذهب',
        value: 10,
      ),
    ];

    return CustomPiChart(chartData: data);
  }
}

// ============================================================
// 📌 ویجت خط چین
// ============================================================
class DottedLineBorder extends StatelessWidget {
  const DottedLineBorder({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final numberOfDots = (screenWidth / 4).floor();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 4.0,
        children: List.generate(numberOfDots, (index) {
          return Container(
            height: 1,
            width: 4,
            color: theme.colorScheme.outline,
          );
        }),
      ),
    );
  }
}
