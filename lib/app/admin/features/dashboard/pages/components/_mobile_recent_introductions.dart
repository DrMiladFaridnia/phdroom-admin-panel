// lib/app/pages/dashboard/pages/_mobile_consultant_dashboard/components/_mobile_recent_introductions.dart

import 'package:flutter/material.dart';

import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_mobile_constants.dart';
import 'package:smart_admin_app/app/admin/features/dashboard/pages/components/_mobile_widgets.dart';

class _IntroData {
  const _IntroData({
    required this.names,
    required this.percent,
    required this.date,
    required this.status,
    required this.kind,
  });

  final String names;
  final String percent;
  final String date;
  final String status;
  final String kind; // success | waiting | review
}

const List<_IntroData> _intros = [
  _IntroData(
    names: 'امیر حسینی و سارا احمدی',
    percent: '۸۹٪',
    date: '۱۹ اردیبهشت',
    status: 'جلسه برگزار شده',
    kind: 'success',
  ),
  _IntroData(
    names: 'مجتبی رضایی و نگار موسوی',
    percent: '۶۲٪',
    date: '۱۷ اردیبهشت',
    status: 'در انتظار جلسه',
    kind: 'waiting',
  ),
  _IntroData(
    names: 'حمید کریمی و مریم قاسمی',
    percent: '۷۶٪',
    date: '۱۶ اردیبهشت',
    status: 'در حال بررسی',
    kind: 'review',
  ),
];

class MobileRecentIntroductions extends StatelessWidget {
  const MobileRecentIntroductions({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MobileSectionHeader(
          title: 'معرفی‌های اخیر',
          linkLabel: 'مشاهده همه',
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 218,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _intros.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) => _IntroCard(data: _intros[index]),
          ),
        ),
      ],
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.data});

  final _IntroData data;

  (Color, Color, Color) get _palette {
    switch (data.kind) {
      case 'success':
        return (
          MobileConsultantColors.blue,
          MobileConsultantColors.lightBlue,
          MobileConsultantColors.green,
        );
      case 'waiting':
        return (
          MobileConsultantColors.purple,
          MobileConsultantColors.lightPurple,
          MobileConsultantColors.orange,
        );
      default:
        return (
          MobileConsultantColors.green,
          MobileConsultantColors.lightGreen,
          MobileConsultantColors.orange,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (percentColor, percentBg, statusColor) = _palette;
    final names = data.names.split(' و ');
    final primary = names.length > 1 ? names[1] : data.names;
    final secondary = names.isNotEmpty ? names[0] : data.names;

    return Container(
      width: 196,
      height: 218,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MobileConsultantColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MobileConsultantColors.border, width: 1),
        boxShadow: const [MobileConsultantColors.softShadow],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              MobilePairAvatars(
                primary: secondary,
                secondary: primary,
                size: 44,
                kind: data.kind,
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: percentBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  data.percent,
                  style: MobileConsultantText.tag().copyWith(
                    color: percentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            data.names,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: MobileConsultantText.fontFamily,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: MobileConsultantColors.navy,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.date,
            textAlign: TextAlign.center,
            style: MobileConsultantText.body(12),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: MobileConsultantColors.tint(statusColor),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              data.status,
              style: MobileConsultantText.tag(
                11.5,
              ).copyWith(color: statusColor),
            ),
          ),
        ],
      ),
    );
  }
}
