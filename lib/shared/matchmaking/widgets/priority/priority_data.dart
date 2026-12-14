// lib/app/widgets/matchmaking/priority/priority_data.dart
//
// تعریف گروه‌های اولویت (V4) منطبق با HTML و جدول Priority بکند

import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/matchmaking/models/priority_model.dart';

class PriorityData {
  /// دسته‌بندی گروه‌های اولویت بر اساس بخش‌های فایل priorities_v4.html
  /// استپ اول: مشخصات پایه، تحصیلات، شغل/درآمد
  static List<PriorityGroup> get sectionOneGroups {
    const fields = {
      'age_diff', 'spouse_history', 'spouse_location',
      'education_min', 'education_hawza_accept',
      'spouse_employment', 'job_not_acceptable', 'job_location_acceptable',
      'job_shift_acceptable', 'job_hours_acceptable',
      'job_gender_acceptable', 'income', 'housing_owner', 'car_owner',
    };
    return allGroups.where((g) => fields.contains(g.field)).toList();
  }

  /// استپ دوم: ظاهر، دینداری، سلامت، خانواده
  static List<PriorityGroup> get sectionTwoGroups {
    final first = sectionOneGroups.map((g) => g.field).toSet();
    return allGroups.where((g) => !first.contains(g.field)).toList();
  }

  /// گروه‌های اولویت بر اساس بخش‌های فایل priorities_v4.html
  static List<PriorityGroup> get allGroups => const [
    // ==================== 1. مشخصات فردی همسر ====================
    PriorityGroup(
      field: 'age_diff',
      title: 'بازه اختلاف سنی (مرد چند سال بزرگ‌تر باشد)',
      icon: Icons.event_note,
      type: 'range',
      min: 0,
      max: 30,
      options: [],
    ),
    PriorityGroup(
      field: 'spouse_history',
      title: 'سابقه ازدواج همسر',
      icon: Icons.history,
      type: 'multi',
      options: [
        PriorityOption(id: 'spouse_history_never_married', title: 'مجرد (هرگز ازدواج نکرده باشد)'),
        PriorityOption(id: 'spouse_history_engaged', title: 'مجرد (سابقه نامزدی داشته باشد)'),
        PriorityOption(id: 'spouse_history_married', title: 'مجرد (سابقه عقد داشته باشد)'),
        PriorityOption(id: 'spouse_history_divorced_no_child', title: 'مطلقه (بدون فرزند)'),
        PriorityOption(id: 'spouse_history_divorced_with_child_custody', title: 'مطلقه (با فرزند - حضانت با خودش)'),
        PriorityOption(id: 'spouse_history_divorced_with_child_other', title: 'مطلقه (با فرزند - حضانت با همسر سابق)'),
        PriorityOption(id: 'spouse_history_widowed_no_child', title: 'همسر فوت شده (بدون فرزند)'),
        PriorityOption(id: 'spouse_history_widowed_with_child', title: 'همسر فوت شده (با فرزند)'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'spouse_location',
      title: 'محل سکونت همسر',
      icon: Icons.location_city,
      type: 'multi',
      options: [
        PriorityOption(id: 'spouse_location_same_city', title: 'همشهری'),
        PriorityOption(id: 'spouse_location_same_province', title: 'هم استانی'),
        PriorityOption(id: 'spouse_location_other_province', title: 'سایر استان‌ها'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),

    // ==================== 2. تحصیلات همسر ====================
    PriorityGroup(
      field: 'education_min',
      title: 'حداقل مدرک تحصیلی',
      icon: Icons.school,
      type: 'single',
      options: [
        PriorityOption(id: 'education_min_associate', title: 'حداقل کاردانی'),
        PriorityOption(id: 'education_min_diploma', title: 'حداقل دیپلم'),
        PriorityOption(id: 'education_min_bachelor', title: 'حداقل لیسانس'),
        PriorityOption(id: 'education_min_master', title: 'حداقل فوق لیسانس'),
        PriorityOption(id: 'education_phd', title: 'دکتری تخصصی'),
        PriorityOption(id: 'education_no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'education_hawza_accept',
      title: 'آیا تحصیلات حوزوی می‌پذیرید؟',
      icon: Icons.mosque,
      type: 'single',
      options: [
        PriorityOption(id: 'education_hawza_yes', title: 'بله'),
        // ملبس = لباس روحانیت آقایان → فقط برای کاربر زن (همسرِ مرد)
        PriorityOption(
          id: 'education_hawza_yes_non_cleric',
          title: 'بله، در صورت ملبس نبودن',
          gender: 'female',
        ),
        PriorityOption(id: 'education_hawza_no', title: 'خیر'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),

    // ==================== 3. وضعیت شغلی و مالی همسر ====================
    PriorityGroup(
      field: 'spouse_employment',
      title: 'وضعیت اشتغال همسر',
      icon: Icons.work,
      type: 'single',
      gender: 'male',
      options: [
        PriorityOption(id: 'spouse_employed', title: 'همسرم حتما شاغل باشد'),
        PriorityOption(id: 'spouse_not_employed', title: 'همسرم شاغل نباشد'),
        PriorityOption(id: 'spouse_homemaker', title: 'خانه‌دار باشد', gender: 'male'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'job_not_acceptable',
      title: 'دسته‌بندی شغلی غیرقابل قبول',
      icon: Icons.work_off,
      type: 'multi',
      options: [
        PriorityOption(id: 'job_category_medical_not_acceptable', title: 'پزشکی (پزشک، دندانپزشک، داروساز)'),
        PriorityOption(id: 'job_category_paramedical_not_acceptable', title: 'پیراپزشکی (پرستار، ماما، اتاق عمل، هوشبری و...)'),
        PriorityOption(id: 'job_category_teacher_not_acceptable', title: 'معلم'),
        PriorityOption(id: 'job_category_psychology_counseling_not_acceptable', title: 'روانشناس و مشاور'),
        PriorityOption(id: 'job_category_engineering_not_acceptable', title: 'مهندسی'),
        PriorityOption(id: 'job_category_it_not_acceptable', title: 'فناوری اطلاعات (برنامه‌نویسی، شبکه، امنیت، هوش مصنوعی و...)'),
        PriorityOption(id: 'job_category_finance_not_acceptable', title: 'مالی و حسابداری'),
        PriorityOption(id: 'job_category_legal_not_acceptable', title: 'حقوق (وکیل، قاضی، سردفتر)'),
        PriorityOption(id: 'job_category_military_not_acceptable', title: 'نظامی و انتظامی'),
        // ملبس = لباس روحانیت آقایان → فقط برای کاربر زن
        PriorityOption(
          id: 'job_category_hawza_cleric_not_acceptable',
          title: 'حوزوی (ملبس)',
          gender: 'female',
        ),
        PriorityOption(
          id: 'job_category_hawza_non_cleric_not_acceptable',
          title: 'حوزوی (غیرملبس)',
        ),
        PriorityOption(id: 'job_category_seller_not_acceptable', title: 'فروشنده (فروشنده در فروشگاه، بازاریاب)'),
        PriorityOption(id: 'job_category_technician_not_acceptable', title: 'تکنسین و تعمیرکار'),
        PriorityOption(id: 'job_category_industrial_not_acceptable', title: 'تولید و صنعت (کارخانه، خط تولید)'),
        PriorityOption(id: 'job_category_agriculture_not_acceptable', title: 'کشاورزی و دامداری'),
        PriorityOption(id: 'job_category_driver_not_acceptable', title: 'راننده'),
        PriorityOption(id: 'job_category_security_not_acceptable', title: 'حراست و نگهبانی'),
        PriorityOption(id: 'job_category_beauty_not_acceptable', title: 'آرایشگری و خدمات زیبایی'),
        PriorityOption(id: 'job_category_artist_not_acceptable', title: 'هنر'),
        PriorityOption(id: 'job_category_blogger_not_acceptable', title: 'تولید کننده محتوا'),
        PriorityOption(id: 'job_category_athlete_not_acceptable', title: 'ورزش و مربیگری'),
        PriorityOption(id: 'job_category_hospitality_not_acceptable', title: 'رستوران، هتل، کافی‌شاپ و پذیرایی'),
        PriorityOption(id: 'job_category_aviation_not_acceptable', title: 'هوانوردی (خلبان، مهماندار، کادر پرواز)'),
        PriorityOption(id: 'job_category_laborer_not_acceptable', title: 'کارگر (کارخانه، خدمات، ساختمان و...)'),
        PriorityOption(id: 'job_category_university_professor_not_acceptable', title: 'استاد دانشگاه'),
        PriorityOption(id: 'job_category_faculty_member_not_acceptable', title: 'هیئت علمی'),
        PriorityOption(id: 'job_category_cultural_work_not_acceptable', title: 'کار فرهنگی'),
        PriorityOption(id: 'job_category_other_not_acceptable', title: 'سایر مشاغل'),
        PriorityOption(id: 'no_matter', title: 'همه مشاغل برایم قابل قبول است'),
      ],
    ),
    PriorityGroup(
      field: 'job_location_acceptable',
      title: 'محل کار',
      icon: Icons.place,
      type: 'multi',
      options: [
        PriorityOption(id: 'job_location_same_city', title: 'شهر محل سکونت'),
        PriorityOption(id: 'job_location_same_province', title: 'استان محل سکونت'),
        PriorityOption(id: 'job_location_outside_province', title: 'خارج از استان'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'job_shift_acceptable',
      title: 'شیفت کاری',
      icon: Icons.schedule,
      type: 'multi',
      options: [
        PriorityOption(id: 'job_shift_fixed', title: 'ثابت'),
        PriorityOption(id: 'job_shift_without_night', title: 'شیفتی (بدون شیفت شب)'),
        PriorityOption(id: 'job_shift_with_night', title: 'شیفتی (شامل شیفت شب)'),
        PriorityOption(id: 'job_shift_rotational', title: 'اقماری (مثلاً ۱۵ روز کار، ۱۵ روز استراحت)'),
        PriorityOption(id: 'job_shift_flexible', title: 'ساعات شناور'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'job_hours_acceptable',
      title: 'ساعت کاری روزانه',
      icon: Icons.access_time,
      type: 'multi',
      options: [
        PriorityOption(id: 'job_hours_under4', title: 'کمتر از ۴ ساعت'),
        PriorityOption(id: 'job_hours_4_6', title: '۴ تا ۶ ساعت'),
        PriorityOption(id: 'job_hours_6_8', title: '۶ تا ۸ ساعت'),
        PriorityOption(id: 'job_hours_8_10', title: '۸ تا ۱۰ ساعت'),
        PriorityOption(id: 'job_hours_over10', title: 'بیش از ۱۰ ساعت'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'job_gender_acceptable',
      title: 'جنسیت همکاران و مراجعان',
      icon: Icons.people,
      type: 'multi',
      options: [
        PriorityOption(id: 'job_gender_same', title: 'اغلب هم‌جنس هستند'),
        PriorityOption(id: 'job_gender_mixed', title: 'ترکیبی از هر دو جنس'),
        PriorityOption(id: 'job_gender_opposite', title: 'اغلب جنس مخالف هستند'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'income',
      title: 'حداقل درآمد ماهانه',
      icon: Icons.payments,
      type: 'number',
      gender: 'female',
      min: 0,
      max: 800,
    ),
    PriorityGroup(
      field: 'housing_owner',
      title: 'وضعیت مسکن',
      icon: Icons.home,
      type: 'single',
      gender: 'female',
      options: [
        PriorityOption(id: 'job_housing_owner', title: 'مالک منزل شخصی باشد'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'car_owner',
      title: 'داشتن خودرو',
      icon: Icons.directions_car,
      type: 'single',
      gender: 'female',
      options: [
        PriorityOption(id: 'job_car_yes', title: 'خودرو داشته باشد'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),

    // ==================== 4. ویژگی‌های ظاهری همسر ====================
    PriorityGroup(
      field: 'height',
      title: 'بازه قد دلخواه (سانتی‌متر)',
      icon: Icons.height,
      type: 'range',
      min: 140,
      max: 220,
    ),
    PriorityGroup(
      field: 'weight',
      title: 'بازه وزن دلخواه (کیلوگرم)',
      icon: Icons.monitor_weight,
      type: 'range',
      min: 30,
      max: 250,
    ),
    PriorityGroup(
      field: 'skin_acceptable',
      title: 'رنگ پوست',
      icon: Icons.palette,
      type: 'multi',
      options: [
        PriorityOption(id: 'appearance_skin_fair', title: 'سفید'),
        PriorityOption(id: 'appearance_skin_medium', title: 'گندمی'),
        PriorityOption(id: 'appearance_skin_tan', title: 'سبزه'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'hair_acceptable',
      title: 'رنگ مو',
      icon: Icons.face,
      type: 'multi',
      options: [
        PriorityOption(id: 'appearance_hair_black', title: 'مشکی'),
        PriorityOption(id: 'appearance_hair_dark_brown', title: 'قهوه‌ای تیره'),
        PriorityOption(id: 'appearance_hair_light_brown', title: 'قهوه‌ای روشن'),
        PriorityOption(id: 'appearance_hair_blond', title: 'بلوند'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'eye_acceptable',
      title: 'رنگ چشم',
      icon: Icons.remove_red_eye,
      type: 'multi',
      options: [
        PriorityOption(id: 'appearance_eye_black', title: 'مشکی'),
        PriorityOption(id: 'appearance_eye_brown', title: 'قهوه‌ای'),
        PriorityOption(id: 'appearance_eye_honey', title: 'عسلی'),
        PriorityOption(id: 'appearance_eye_green', title: 'سبز'),
        PriorityOption(id: 'appearance_eye_blue', title: 'آبی'),
        PriorityOption(id: 'appearance_eye_gray', title: 'خاکستری'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'beauty_not_done',
      title: 'عمل‌های زیبایی',
      icon: Icons.medical_services,
      type: 'single',
      options: [
        PriorityOption(id: 'appearance_beauty_not_done', title: 'عمل زیبایی انجام نداده باشد'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),

    // ==================== 5. باورها و سبک دینداری همسر ====================
    PriorityGroup(
      field: 'religion_acceptable',
      title: 'دین و مذهب',
      icon: Icons.mosque,
      type: 'multi',
      options: [
        PriorityOption(id: 'faith_religion_shia', title: 'اسلام (شیعه)'),
        PriorityOption(id: 'faith_religion_sunni', title: 'اسلام (سنی)'),
        PriorityOption(id: 'faith_religion_christian', title: 'مسیحیت'),
        PriorityOption(id: 'faith_religion_jewish', title: 'یهودیت'),
        PriorityOption(id: 'faith_religion_zoroastrian', title: 'زرتشتی'),
        PriorityOption(id: 'faith_religion_none', title: 'بی‌دین / بدون اعتقاد'),
        PriorityOption(id: 'faith_religion_other', title: 'سایر ادیان'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'religiosity_preferred',
      title: 'میزان پایبندی مذهبی',
      icon: Icons.star,
      type: 'single',
      options: [
        PriorityOption(id: 'faith_religiosity_very', title: 'بسیار مذهبی'),
        PriorityOption(id: 'faith_religiosity_religious', title: 'مذهبی'),
        PriorityOption(id: 'faith_religiosity_somewhat', title: 'تا حدی مذهبی'),
        PriorityOption(id: 'faith_religiosity_non', title: 'بی‌اعتقاد'),
        PriorityOption(id: 'faith_religiosity_anti', title: 'مخالف دین'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'prayer_preferred',
      title: 'وضعیت نماز',
      icon: Icons.accessibility_new,
      type: 'single',
      options: [
        PriorityOption(id: 'faith_prayer_always_on_time', title: 'همیشه می‌خواند و اول وقت برایش اهمیت دارد'),
        PriorityOption(id: 'faith_prayer_always', title: 'همیشه می‌خواند اما نه لزوماً اول وقت'),
        PriorityOption(id: 'faith_prayer_sometimes', title: 'گاهی می‌خواند'),
        PriorityOption(id: 'faith_prayer_never', title: 'هرگز نمی‌خواند'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'fasting_preferred',
      title: 'وضعیت روزه',
      icon: Icons.restaurant,
      type: 'single',
      options: [
        PriorityOption(id: 'faith_fasting_all_ramadan', title: 'همه روزهای ماه رمضان روزه می‌گیرد'),
        PriorityOption(id: 'faith_fasting_sometimes', title: 'گاهی روزه می‌گیرد'),
        PriorityOption(id: 'faith_fasting_never', title: 'هیچوقت روزه نمی‌گیرد'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'khoms_preferred',
      title: 'خمس و زکات',
      icon: Icons.paid,
      type: 'single',
      options: [
        PriorityOption(id: 'faith_khoms_yes', title: 'خمس و زکات می‌دهد'),
        PriorityOption(id: 'faith_khoms_no', title: 'خمس و زکات نمی‌دهد'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'ceremonies_preferred',
      title: 'شرکت در مراسمات مذهبی',
      icon: Icons.event,
      type: 'single',
      options: [
        PriorityOption(id: 'faith_ceremonies_always', title: 'همیشه شرکت می‌کند'),
        PriorityOption(id: 'faith_ceremonies_sometimes', title: 'گاهی شرکت می‌کند'),
        PriorityOption(id: 'faith_ceremonies_never', title: 'هرگز شرکت نمی‌کند'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'hijab_acceptable',
      title: 'نوع پوشش - خانم‌ها',
      icon: Icons.checkroom,
      type: 'multi',
      gender: 'male',
      options: [
        PriorityOption(id: 'faith_hijab_always_chador', title: 'همیشه چادر'),
        PriorityOption(id: 'faith_hijab_sometimes_chador', title: 'گاهی چادر و گاهی مانتوی پوشیده'),
        PriorityOption(id: 'faith_hijab_full_manteau', title: 'مانتوی پوشیده (پوشش کامل مو و بدن)'),
        PriorityOption(id: 'faith_hijab_open_manteau', title: 'مانتو و شال باز'),
        PriorityOption(id: 'faith_hijab_free', title: 'پوشش آزاد بدون حجاب سر'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'makeup_acceptable',
      title: 'آرایش - خانم‌ها',
      icon: Icons.brush,
      type: 'multi',
      gender: 'male',
      options: [
        PriorityOption(id: 'faith_makeup_never', title: 'هرگز آرایش نمی‌کند'),
        PriorityOption(id: 'faith_makeup_occasionally', title: 'گاهی اوقات آرایش ملایم می‌کند'),
        PriorityOption(id: 'faith_makeup_always', title: 'همیشه آرایش کامل دارد'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'sex_attitude_preferred',
      title: 'ارتباط با جنس مخالف',
      icon: Icons.wc,
      type: 'single',
      options: [
        PriorityOption(id: 'faith_sex_official', title: 'رسمی و با ادبیات خشک'),
        PriorityOption(id: 'faith_sex_normal', title: 'معمولی'),
        PriorityOption(id: 'faith_sex_open', title: 'باز و راحت'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'sex_family_preferred',
      title: 'ارتباط با جنس مخالف در فامیل',
      icon: Icons.group,
      type: 'single',
      options: [
        PriorityOption(id: 'faith_sex_family_official', title: 'رسمی و با ادبیات خشک'),
        PriorityOption(id: 'faith_sex_family_normal', title: 'معمولی'),
        PriorityOption(id: 'faith_sex_family_open', title: 'باز و راحت'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'music_acceptable',
      title: 'نگرش به موسیقی',
      icon: Icons.music_note,
      type: 'multi',
      options: [
        PriorityOption(id: 'faith_music_any', title: 'هر نوع موسیقی گوش می‌دهد'),
        PriorityOption(id: 'faith_music_halal', title: 'فقط موسیقی مجاز گوش می‌دهد'),
        PriorityOption(id: 'faith_music_never', title: 'اصلاً موسیقی گوش نمی‌دهد'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'velayat_preferred',
      title: 'نگرش به ولایت فقیه',
      icon: Icons.account_balance,
      type: 'single',
      options: [
        PriorityOption(id: 'faith_velayat_agree', title: 'موافق ولایت فقیه'),
        PriorityOption(id: 'faith_velayat_disagree', title: 'مخالف ولایت فقیه'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'political_acceptable',
      title: 'جهت‌گیری سیاسی',
      icon: Icons.flag,
      type: 'multi',
      options: [
        PriorityOption(id: 'faith_political_principlist', title: 'اصولگرا'),
        PriorityOption(id: 'faith_political_reformist', title: 'اصلاح‌طلب'),
        PriorityOption(id: 'faith_political_revolutionary', title: 'انقلابی'),
        PriorityOption(id: 'faith_political_subversive', title: 'مخالف نظام'),
        PriorityOption(id: 'faith_political_none', title: 'اهل سیاست نیست'),
        PriorityOption(id: 'faith_political_other', title: 'سایر گرایش‌های سیاسی'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'political_events_acceptable',
      title: 'شرکت در مناسبت‌های سیاسی (راهپیمایی، انتخابات و...)',
      icon: Icons.how_to_vote,
      type: 'multi',
      options: [
        PriorityOption(id: 'faith_political_events_always', title: 'همیشه شرکت می‌کند'),
        PriorityOption(id: 'faith_political_events_sometimes', title: 'گاهی شرکت می‌کند'),
        PriorityOption(id: 'faith_political_events_never', title: 'هرگز شرکت نمی‌کند'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),

    // ==================== 6. سلامت جسمی و روحی همسر ====================
    PriorityGroup(
      field: 'disability_preferred',
      title: 'معلولیت',
      icon: Icons.accessibility,
      type: 'single',
      options: [
        PriorityOption(id: 'health_no_disability', title: 'معلولیت نداشته باشد'),
        PriorityOption(id: 'health_mild_disability', title: 'معلولیت خفیف قابل قبول است'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'fertility_preferred',
      title: 'باروری',
      icon: Icons.child_care,
      type: 'single',
      options: [
        PriorityOption(id: 'health_fertile', title: 'توانایی باروری داشته باشد'),
        PriorityOption(id: 'health_fertility_treatment', title: 'نیاز به درمان باروری قابل قبول است'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'substance_acceptable',
      title: 'مصرف دخانیات و مشروبات الکلی',
      icon: Icons.no_drinks,
      type: 'multi',
      options: [
        PriorityOption(id: 'health_substance_none', title: 'هیچکدام'),
        PriorityOption(id: 'health_substance_cigarette', title: 'سیگار'),
        PriorityOption(id: 'health_substance_hookah', title: 'قلیان'),
        PriorityOption(id: 'health_substance_vape', title: 'ویپ / سیگار الکترونیکی'),
        PriorityOption(id: 'health_substance_alcohol', title: 'الکل'),
        PriorityOption(id: 'health_substance_drugs', title: 'مواد مخدر و روان گردان'),
        PriorityOption(id: 'health_substance_recovered', title: 'ترک کرده'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'social_media_acceptable',
      title: 'مصرف فضای مجازی',
      icon: Icons.phone_android,
      type: 'multi',
      options: [
        PriorityOption(id: 'health_social_low', title: 'استفاده کم (کمتر از ۱ ساعت در روز)'),
        PriorityOption(id: 'health_social_moderate', title: 'استفاده متوسط (۱ تا ۳ ساعت در روز)'),
        PriorityOption(id: 'health_social_high', title: 'استفاده زیاد (بیش از ۳ ساعت در روز)'),
        PriorityOption(id: 'health_social_blogger', title: 'تولید کننده محتوا (بلاگر)'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'travel_preferred',
      title: 'میزان سفر در سال',
      icon: Icons.flight_takeoff,
      type: 'single',
      options: [
        PriorityOption(id: 'health_travel_1_2', title: 'سالانه ۱-۲ بار سفر کند'),
        PriorityOption(id: 'health_travel_3_4', title: 'سالانه ۳-۴ بار سفر کند'),
        PriorityOption(id: 'health_travel_monthly', title: 'ماهانه سفر کند'),
        PriorityOption(id: 'health_travel_weekly', title: 'هر هفته سفر کند'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),

    // ==================== 7. اطلاعات خانوادگی همسر ====================
    PriorityGroup(
      field: 'ethnicity_not_acceptable',
      title: 'قومیت‌های غیرقابل قبول',
      icon: Icons.flag_outlined,
      type: 'multi',
      options: [
        PriorityOption(id: 'ethnicity_fars_not_acceptable', title: 'فارس'),
        PriorityOption(id: 'ethnicity_turk_not_acceptable', title: 'ترک'),
        PriorityOption(id: 'ethnicity_kurd_not_acceptable', title: 'کرد'),
        PriorityOption(id: 'ethnicity_lor_not_acceptable', title: 'لر'),
        PriorityOption(id: 'ethnicity_baloch_not_acceptable', title: 'بلوچ'),
        PriorityOption(id: 'ethnicity_arab_not_acceptable', title: 'عرب'),
        PriorityOption(id: 'ethnicity_turkmen_not_acceptable', title: 'ترکمن'),
        PriorityOption(id: 'ethnicity_gilak_mazani_not_acceptable', title: 'گیلک / مازندرانی'),
      ],
    ),
    PriorityGroup(
      field: 'family_religious_preferred',
      title: 'اعتقادات خانواده همسر',
      icon: Icons.church,
      type: 'single',
      options: [
        PriorityOption(id: 'family_religious_very', title: 'بسیار مذهبی'),
        PriorityOption(id: 'family_religious_religious', title: 'مذهبی'),
        PriorityOption(id: 'family_religious_somewhat', title: 'تا حدی مذهبی'),
        PriorityOption(id: 'family_religious_non', title: 'بی‌اعتقاد'),
        PriorityOption(id: 'family_religious_anti', title: 'مخالف دین'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'family_divorce_acceptable',
      title: 'سابقه طلاق در خانواده همسر',
      icon: Icons.broken_image,
      type: 'multi',
      options: [
        PriorityOption(id: 'family_divorce_none', title: 'هیچکدام'),
        PriorityOption(id: 'family_divorce_parents', title: 'طلاق در والدین'),
        PriorityOption(id: 'family_divorce_siblings', title: 'طلاق در خواهر/برادر'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'family_substance_acceptable',
      title: 'مصرف دخانیات و مشروبات الکلی در خانواده همسر',
      icon: Icons.smoking_rooms,
      type: 'multi',
      options: [
        PriorityOption(id: 'family_substance_none', title: 'هیچکدام'),
        PriorityOption(id: 'family_substance_cigarette', title: 'سیگار'),
        PriorityOption(id: 'family_substance_hookah', title: 'قلیان'),
        PriorityOption(id: 'family_substance_vape', title: 'ویپ / سیگار الکترونیکی'),
        PriorityOption(id: 'family_substance_alcohol', title: 'الکل'),
        PriorityOption(id: 'family_substance_drugs', title: 'مواد مخدر و روان گردان'),
        PriorityOption(id: 'family_substance_recovered', title: 'ترک کرده'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'family_wealth_preferred',
      title: 'تمکن مالی خانواده همسر',
      icon: Icons.money,
      type: 'multi',
      options: [
        PriorityOption(id: 'family_wealth_poor', title: 'ضعیف'),
        PriorityOption(id: 'family_wealth_average', title: 'متوسط'),
        PriorityOption(id: 'family_wealth_good', title: 'خوب'),
        PriorityOption(id: 'family_wealth_excellent', title: 'عالی'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
    PriorityGroup(
      field: 'family_size_preferred',
      title: 'جمعیت خانواده همسر',
      icon: Icons.family_restroom,
      type: 'single',
      options: [
        PriorityOption(id: 'family_size_small', title: 'کم‌جمعیت (تا ۲ فرزند)'),
        PriorityOption(id: 'family_size_large', title: 'پرجمعیت (۳ فرزند و بیشتر)'),
        PriorityOption(id: 'no_matter', title: 'فرقی نمی‌کند'),
      ],
    ),
  ];
}
