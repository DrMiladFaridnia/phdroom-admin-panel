// انواع دورهٔ ثابت — هم‌راستا با course/static_types.py بک‌اند
// تعریف از کد؛ بدون CRUD ادمین.

import 'package:flutter/material.dart';

class StaticCourseType {
  final String code;
  final String title;
  final String shortDesc;
  final String details;
  final List<String> useCases;
  final IconData icon;
  final bool needsLink;
  final bool needsAddress;
  final bool needsCapacity;
  final bool scheduled;

  const StaticCourseType({
    required this.code,
    required this.title,
    required this.shortDesc,
    required this.details,
    required this.useCases,
    required this.icon,
    required this.needsLink,
    required this.needsAddress,
    required this.needsCapacity,
    required this.scheduled,
  });
}

const List<StaticCourseType> kStaticCourseTypes = [
  StaticCourseType(
    code: 'webinar',
    title: 'وبینار',
    shortDesc: 'کلاس زندهٔ آنلاین در زمان مشخص با لینک ورود.',
    details:
        'لینک وبینار را وارد کنید؛ مخاطب در ساعت تعیین‌شده وارد جلسه می‌شود.',
    useCases: ['کلاس زنده', 'پرسش و پاسخ گروهی', 'بوت‌کمپ آنلاین'],
    icon: Icons.live_tv_rounded,
    needsLink: true,
    needsAddress: false,
    needsCapacity: false,
    scheduled: true,
  ),
  StaticCourseType(
    code: 'online',
    title: 'آفلاین',
    shortDesc: 'دورهٔ خودخوان با سرفصل، ویدیو و آزمون — بدون نیاز به لینک جلسه.',
    details:
        'محتوا را در سرفصل (ویدیو، فایل، آزمون) بارگذاری کنید؛ مخاطب در هر زمان دوره را می‌بیند.',
    useCases: ['آموزش مهارتی', 'مرور پیش‌نیاز', 'بازآموزی'],
    icon: Icons.play_circle_outline_rounded,
    needsLink: false,
    needsAddress: false,
    needsCapacity: false,
    scheduled: false,
  ),
  StaticCourseType(
    code: 'offline',
    title: 'حضوری',
    shortDesc: 'آموزش حضوری در مکان مشخص با ظرفیت محدود.',
    details:
        'آدرس محل برگزاری و ظرفیت را مشخص کنید تا شرکت‌کنندگان جزئیات جلسه را ببینند.',
    useCases: ['کلاس حضوری', 'دوره سازمانی', 'جلسه حضوری'],
    icon: Icons.place_outlined,
    needsLink: false,
    needsAddress: true,
    needsCapacity: true,
    scheduled: true,
  ),
  StaticCourseType(
    code: 'workshop',
    title: 'کارگاه',
    shortDesc: 'کارگاه کوتاه‌مدت و تمرین‌محور در مکان مشخص.',
    details: 'آدرس و ظرفیت کارگاه را وارد کنید؛ تمرکز روی تمرین عملی است.',
    useCases: ['کارگاه هنری', 'تمرین فنی', 'شبیه‌سازی محیط کار'],
    icon: Icons.build_circle_outlined,
    needsLink: false,
    needsAddress: true,
    needsCapacity: true,
    scheduled: true,
  ),
  StaticCourseType(
    code: 'hybrid_webinar',
    title: 'ترکیبی وبینار و حضوری',
    shortDesc: 'ترکیب جلسهٔ زندهٔ وبینار و حضور فیزیکی.',
    details: 'هم لینک وبینار و هم آدرس محل حضور را وارد کنید.',
    useCases: ['رویداد ترکیبی', 'همایش دوگانه', 'دوره گواهینامه‌دار'],
    icon: Icons.blur_circular_rounded,
    needsLink: true,
    needsAddress: true,
    needsCapacity: true,
    scheduled: true,
  ),
  StaticCourseType(
    code: 'hybrid_offline',
    title: 'ترکیبی آفلاین و حضوری',
    shortDesc: 'ترکیب محتوای خودخوان (سرفصل/ویدیو) و جلسات حضوری.',
    details:
        'بخش آفلاین را در سرفصل بارگذاری کنید و آدرس جلسات حضوری را وارد کنید؛ لینک جلسه لازم نیست.',
    useCases: ['دوره پروژه‌محور', 'پیش‌نیاز آفلاین + کارگاه', 'آموزش حرفه‌ای'],
    icon: Icons.merge_type_rounded,
    needsLink: false,
    needsAddress: true,
    needsCapacity: true,
    scheduled: true,
  ),
];

StaticCourseType? staticCourseTypeByCode(String? code) {
  final key = (code ?? '').trim().toLowerCase();
  if (key.isEmpty) return null;
  // نوع قدیمی hybrid
  if (key == 'hybrid') {
    return kStaticCourseTypes.firstWhere((t) => t.code == 'hybrid_webinar');
  }
  for (final t in kStaticCourseTypes) {
    if (t.code == key) return t;
  }
  return null;
}

String staticCourseTypeLabel(String? code, {String? fallback}) {
  final t = staticCourseTypeByCode(code);
  if (t != null) return t.title;
  return fallback ?? code ?? '—';
}

bool typeNeedsLink(String? code) =>
    staticCourseTypeByCode(code)?.needsLink ?? false;

bool typeNeedsAddress(String? code) =>
    staticCourseTypeByCode(code)?.needsAddress ?? false;

bool typeNeedsCapacity(String? code) =>
    staticCourseTypeByCode(code)?.needsCapacity ?? false;

bool typeIsScheduled(String? code) =>
    staticCourseTypeByCode(code)?.scheduled ?? false;
