// lib/app/widgets/matchmaking/common/options_data.dart
//
// لیبل‌های فارسی برای مقادیر snake_case بکند — برای ساخت Step ها

import 'package:smart_admin_app/shared/matchmaking/widgets/options_chips.dart';

class OptionsData {
  // ---------- بخش ۱: مشخصات فردی ----------
  static const gender = [
    OptionItem(value: 'male', label: 'مرد'),
    OptionItem(value: 'female', label: 'زن'),
  ];

  static const maritalStatus = [
    OptionItem(value: 'neverMarried', label: 'مجرد (هرگز ازدواج نکرده‌ام)'),
    OptionItem(value: 'engagedBefore', label: 'مجرد (سابقه نامزدی داشته‌ام)'),
    OptionItem(value: 'marriedBefore', label: 'مجرد (سابقه عقد داشته‌ام)'),
    OptionItem(value: 'divorcedNoChild', label: 'مطلقه (بدون فرزند)'),
    OptionItem(
      value: 'divorcedWithChildCustody',
      label: 'مطلقه (با فرزند - حضانت با من)',
    ),
    OptionItem(
      value: 'divorcedWithChildOther',
      label: 'مطلقه (با فرزند - حضانت با همسر سابق)',
    ),
    OptionItem(value: 'widowedNoChild', label: 'همسر فوت شده (بدون فرزند)'),
    OptionItem(value: 'widowedWithChild', label: 'همسر فوت شده (با فرزند)'),
  ];

  static const childrenCount = [
    OptionItem(value: 'none', label: 'بدون فرزند'),
    OptionItem(value: 'one', label: '۱ فرزند'),
    OptionItem(value: 'two', label: '۲ فرزند'),
    OptionItem(value: 'three', label: '۳ فرزند'),
    OptionItem(value: 'fourOrMore', label: '۴ فرزند یا بیشتر'),
  ];

  static const militaryStatus = [
    OptionItem(value: 'finished', label: 'پایان خدمت'),
    OptionItem(value: 'permanentExemption', label: 'معافیت دائم'),
    OptionItem(value: 'educationalExemption', label: 'معافیت تحصیلی'),
    OptionItem(value: 'serving', label: 'مشمول'),
  ];

  static const persianMonths = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
  ];

  // ---------- بخش ۲: تحصیلات ----------
  static const educationLevel = [
    OptionItem(value: 'underDiploma', label: 'زیر دیپلم'),
    OptionItem(value: 'diploma', label: 'دیپلم'),
    OptionItem(value: 'associate', label: 'فوق دیپلم'),
    OptionItem(value: 'bachelor', label: 'کارشناسی'),
    OptionItem(value: 'master', label: 'کارشناسی ارشد'),
    OptionItem(value: 'professionalDoctorate', label: 'دکتری حرفه‌ای (پزشکی)'),
    OptionItem(value: 'phd', label: 'دکتری تخصصی (PhD)'),
    OptionItem(value: 'specialty', label: 'تخصص پزشکی'),
    OptionItem(value: 'subspecialty', label: 'فوق تخصص پزشکی'),
    OptionItem(value: 'hawza', label: 'تحصیلات حوزوی'),
  ];

  static const educationStatus = [
    OptionItem(value: 'graduated', label: 'فارغ‌التحصیل'),
    OptionItem(value: 'student', label: 'دانشجو'),
  ];

  static const educationGroup = [
    OptionItem(value: 'basicSciences', label: 'علوم پایه'),
    OptionItem(value: 'engineering', label: 'فنی و مهندسی'),
    OptionItem(value: 'medical', label: 'علوم پزشکی'),
    OptionItem(value: 'agriculture', label: 'کشاورزی و منابع طبیعی'),
    OptionItem(value: 'humanities', label: 'علوم انسانی'),
    OptionItem(value: 'arts', label: 'هنر'),
    OptionItem(value: 'hawza', label: 'حوزوی'),
  ];

  static const universityType = [
    OptionItem(value: 'governmental', label: 'دانشگاه دولتی'),
    OptionItem(value: 'azad', label: 'دانشگاه آزاد'),
    OptionItem(value: 'nonGovernmental', label: 'دانشگاه غیرانتفاعی'),
    OptionItem(value: 'payamNoor', label: 'دانشگاه پیام نور'),
    OptionItem(value: 'appliedScience', label: 'دانشگاه علمی کاربردی'),
    OptionItem(value: 'international', label: 'دانشگاه بین‌الملل'),
    OptionItem(value: 'abroad', label: 'دانشگاه خارج از کشور'),
    OptionItem(value: 'hawza', label: 'حوزه علمیه'),
  ];

  static const furtherStudy = [
    OptionItem(value: 'currently', label: 'دارم'),
    OptionItem(value: 'no', label: 'ندارم'),
    OptionItem(value: 'maybe', label: 'شاید در آینده'),
  ];

  // ---------- بخش ۳: وضعیت شغلی و مالی ----------
  static const employmentStatus = [
    OptionItem(value: 'fullTime', label: 'شاغل تمام‌وقت'),
    OptionItem(value: 'partTime', label: 'شاغل پاره‌وقت'),
    OptionItem(value: 'unemployed', label: 'فاقد شغل'),
    OptionItem(value: 'unemployedSeeking', label: 'در جستجوی کار'),
    OptionItem(value: 'retired', label: 'بازنشسته'),
    OptionItem(value: 'homemaker', label: 'خانه‌دار'),
  ];

  /// وضعیت اشتغال بر اساس جنسیت — خانه‌دار فقط برای خانم‌ها
  static List<OptionItem> employmentStatusFor(String? gender) {
    if (gender == 'female') return employmentStatus;
    return employmentStatus
        .where((o) => o.value != 'homemaker')
        .toList(growable: false);
  }

  /// آیا وضعیت اشتغال بدون عنوان/دسته شغل است؟
  static bool isJoblessStatus(String? status) =>
      status == 'unemployed' ||
      status == 'unemployedSeeking' ||
      status == 'retired' ||
      status == 'homemaker';

  static const jobCategory = [
    OptionItem(value: 'medical', label: 'پزشکی (پزشک، دندانپزشک، داروساز)'),
    OptionItem(
      value: 'paramedical',
      label: 'پیراپزشکی (پرستار، ماما، اتاق عمل، هوشبری و...)',
    ),
    OptionItem(value: 'teacher', label: 'معلم'),
    OptionItem(value: 'psychologyCounseling', label: 'روانشناس و مشاور'),
    OptionItem(value: 'engineering', label: 'مهندسی'),
    OptionItem(
      value: 'it',
      label: 'فناوری اطلاعات (برنامه‌نویسی، شبکه، امنیت، هوش مصنوعی و...)',
    ),
    OptionItem(value: 'finance', label: 'مالی و حسابداری'),
    OptionItem(value: 'legal', label: 'حقوق (وکیل، قاضی، سردفتر)'),
    OptionItem(value: 'military', label: 'نظامی و انتظامی'),
    OptionItem(value: 'hawzaCleric', label: 'حوزوی (ملبس)'),
    OptionItem(value: 'hawzaNonCleric', label: 'حوزوی (غیرملبس)'),
    OptionItem(value: 'seller', label: 'فروشنده (فروشنده در فروشگاه، بازاریاب)'),
    OptionItem(value: 'technician', label: 'تکنسین و تعمیرکار'),
    OptionItem(value: 'industrial', label: 'تولید و صنعت (کارخانه، خط تولید)'),
    OptionItem(value: 'agriculture', label: 'کشاورزی و دامداری'),
    OptionItem(value: 'driver', label: 'راننده'),
    OptionItem(value: 'security', label: 'حراست و نگهبانی'),
    OptionItem(value: 'beauty', label: 'آرایشگری و خدمات زیبایی'),
    OptionItem(value: 'artist', label: 'هنر'),
    OptionItem(value: 'blogger', label: 'تولید کننده محتوا'),
    OptionItem(value: 'athlete', label: 'ورزش و مربیگری'),
    OptionItem(value: 'hospitality', label: 'رستوران، هتل، کافی‌شاپ و پذیرایی'),
    OptionItem(value: 'aviation', label: 'هوانوردی (خلبان، مهماندار، کادر پرواز)'),
    OptionItem(value: 'laborer', label: 'کارگر (کارخانه، خدمات، ساختمان و...)'),
    OptionItem(value: 'universityProfessor', label: 'استاد دانشگاه'),
    OptionItem(value: 'facultyMember', label: 'هیئت علمی'),
    OptionItem(value: 'culturalWork', label: 'کار فرهنگی'),
    OptionItem(value: 'other', label: 'سایر'),
  ];

  static const employmentSector = [
    OptionItem(value: 'governmental', label: 'دولتی'),
    OptionItem(value: 'private', label: 'خصوصی'),
    OptionItem(value: 'selfEmployed', label: 'خوداشتغال'),
  ];

  static const employmentType = [
    OptionItem(value: 'official', label: 'رسمی'),
    OptionItem(value: 'contractual', label: 'قراردادی'),
    OptionItem(value: 'temporary', label: 'پیمانی'),
    OptionItem(value: 'hourly', label: 'ساعتی'),
    OptionItem(value: 'projectBased', label: 'پروژه‌ای'),
  ];

  static const workLocation = [
    OptionItem(value: 'same_city', label: 'شهر محل سکونت'),
    OptionItem(value: 'same_province', label: 'استان محل سکونت'),
    OptionItem(value: 'outside_province', label: 'خارج از استان'),
  ];

  static const workShift = [
    OptionItem(value: 'fixed', label: 'ثابت'),
    OptionItem(value: 'shiftWithoutNight', label: 'شیفتی (بدون شیفت شب)'),
    OptionItem(value: 'shiftWithNight', label: 'شیفتی (شامل شیفت شب)'),
    OptionItem(
      value: 'rotational',
      label: 'اقماری (مثلاً ۱۵ روز کار، ۱۵ روز استراحت)',
    ),
    OptionItem(value: 'flexible', label: 'ساعات شناور'),
  ];

  static const workHours = [
    OptionItem(value: 'under4', label: 'کمتر از ۴ ساعت'),
    OptionItem(value: '_4_6', label: '۴ تا ۶ ساعت'),
    OptionItem(value: '_6_8', label: '۶ تا ۸ ساعت'),
    OptionItem(value: '_8_10', label: '۸ تا ۱۰ ساعت'),
    OptionItem(value: 'over10', label: 'بیش از ۱۰ ساعت'),
  ];

  static const workplaceGender = [
    OptionItem(value: 'sameGender', label: 'اغلب هم‌جنس هستند'),
    OptionItem(value: 'mixed', label: 'ترکیبی از هر دو جنس'),
    OptionItem(value: 'oppositeGender', label: 'اغلب جنس مخالف هستند'),
  ];

  static const incomeRange = [
    OptionItem(value: 'noIncome', label: 'بدون درآمد شخصی'),
    OptionItem(value: 'under20', label: 'کمتر از ۲۰ میلیون تومان'),
    OptionItem(value: '_20_30', label: '۲۰ تا ۳۰ میلیون تومان'),
    OptionItem(value: '_30_40', label: '۳۰ تا ۴۰ میلیون تومان'),
    OptionItem(value: '_40_50', label: '۴۰ تا ۵۰ میلیون تومان'),
    OptionItem(value: '_50_80', label: '۵۰ تا ۸۰ میلیون تومان'),
    OptionItem(value: 'over80', label: 'بیش از ۸۰ میلیون تومان'),
  ];

  static const carOwnership = [
    OptionItem(value: 'no', label: 'ندارم'),
    OptionItem(value: 'yes', label: 'دارم'),
  ];

  static const houseOwnership = [
    OptionItem(value: 'no', label: 'ندارم'),
    OptionItem(value: 'yes', label: 'دارم'),
    OptionItem(value: 'installment', label: 'پیش خرید کرده‌ام'),
    OptionItem(value: 'ableToBuy', label: 'توانایی خرید دارم'),
    OptionItem(value: 'ableToRent', label: 'توانایی رهن و اجاره دارم'),
  ];

  // ---------- بخش ۴: ویژگی‌های ظاهری ----------
  static const skinTone = [
    OptionItem(value: 'fair', label: 'سفید'),
    OptionItem(value: 'mediumBrown', label: 'گندمی'),
    OptionItem(value: 'tan', label: 'سبزه'),
  ];

  static const hairColor = [
    OptionItem(value: 'black', label: 'مشکی'),
    OptionItem(value: 'darkBrown', label: 'قهوه‌ای تیره'),
    OptionItem(value: 'light_brown', label: 'قهوه‌ای روشن'),
    OptionItem(value: 'blond', label: 'بلوند'),
    OptionItem(value: 'white', label: 'سفید'),
  ];

  static const eyeColor = [
    OptionItem(value: 'black', label: 'مشکی'),
    OptionItem(value: 'darkBrown', label: 'قهوه‌ای'),
    OptionItem(value: 'honey', label: 'عسلی'),
    OptionItem(value: 'green', label: 'سبز'),
    OptionItem(value: 'blue', label: 'آبی'),
    OptionItem(value: 'gray', label: 'خاکستری'),
  ];

  static const beautyProcedure = [
    OptionItem(value: 'notDone', label: 'انجام نداده‌ام'),
    OptionItem(value: 'done', label: 'انجام داده‌ام'),
  ];

  // ---------- بخش ۵: باورها و سبک دینداری ----------
  static const religion = [
    OptionItem(value: 'shia', label: 'اسلام (شیعه)'),
    OptionItem(value: 'sunni', label: 'اسلام (سنی)'),
    OptionItem(value: 'christian', label: 'مسیحیت'),
    OptionItem(value: 'jewish', label: 'یهودیت'),
    OptionItem(value: 'zoroastrian', label: 'زرتشتی'),
    OptionItem(value: 'noReligion', label: 'بی‌دین / بدون اعتقاد'),
    OptionItem(value: 'otherReligion', label: 'سایر ادیان'),
  ];

  static const religiosityLevel = [
    OptionItem(value: 'veryReligious', label: 'بسیار مذهبی'),
    OptionItem(value: 'religious', label: 'مذهبی'),
    OptionItem(value: 'somewhatReligious', label: 'تا حدی مذهبی'),
    OptionItem(value: 'nonReligious', label: 'بی‌اعتقاد'),
    OptionItem(value: 'antiReligious', label: 'مخالف دین'),
  ];

  static const prayerStatus = [
    OptionItem(value: 'alwaysOnTime', label: 'همیشه می‌خوانم و اول وقت برایم اهمیت دارد'),
    OptionItem(value: 'always', label: 'همیشه می‌خوانم اما نه لزوماً اول وقت'),
    OptionItem(value: 'sometimes', label: 'گاهی می‌خوانم'),
    OptionItem(value: 'never', label: 'هرگز نمی‌خوانم'),
  ];

  static const fastingStatus = [
    OptionItem(value: 'allRamadan', label: 'همه روزهای ماه رمضان روزه می‌گیرم'),
    OptionItem(value: 'sometimes', label: 'گاهی روزه می‌گیرم'),
    OptionItem(value: 'never', label: 'هیچوقت روزه نمی‌گیرم'),
  ];

  static const khomsPractice = [
    OptionItem(value: 'yes', label: 'خمس و زکات می‌دهم'),
    OptionItem(value: 'no', label: 'خمس و زکات نمی‌دهم'),
  ];

  static const religiousEvents = [
    OptionItem(value: 'always', label: 'همیشه شرکت می‌کنم'),
    OptionItem(value: 'sometimes', label: 'گاهی شرکت می‌کنم'),
    OptionItem(value: 'never', label: 'هیچوقت شرکت نمی‌کنم'),
  ];

  static const hijabStyle = [
    OptionItem(value: 'alwaysChador', label: 'همیشه چادر'),
    OptionItem(value: 'sometimesChador', label: 'گاهی چادر و گاهی مانتوی پوشیده'),
    OptionItem(value: 'fullManteau', label: 'مانتوی پوشیده (پوشش کامل مو و بدن)'),
    OptionItem(value: 'openManteau', label: 'مانتو و شال باز'),
    OptionItem(value: 'freeStyle', label: 'پوشش آزاد بدون حجاب سر'),
  ];

  static const menDress = [
    OptionItem(value: 'formal', label: 'رسمی (کت و شلوار)'),
    OptionItem(value: 'semiFormal', label: 'نیمه رسمی (پیراهن و شلوار)'),
    OptionItem(value: 'casual', label: 'اسپورت'),
    OptionItem(value: 'traditional', label: 'سنتی (لباس محلی)'),
  ];

  static const makeup = [
    OptionItem(value: 'never', label: 'هرگز آرایش نمی‌کنم'),
    OptionItem(value: 'occasionally', label: 'گاهی اوقات آرایش ملایم می‌کنم'),
    OptionItem(value: 'always', label: 'همیشه آرایش کامل دارم'),
  ];

  static const sexRelationships = [
    OptionItem(value: 'official', label: 'رسمی و با ادبیات خشک'),
    OptionItem(value: 'normal', label: 'معمولی'),
    OptionItem(value: 'open', label: 'باز و راحت'),
  ];

  static const musicAttitude = [
    OptionItem(value: 'anyMusic', label: 'هر نوع موسیقی گوش می‌دهم'),
    OptionItem(value: 'halalOnly', label: 'فقط موسیقی مجاز گوش می‌دهم'),
    OptionItem(value: 'never', label: 'اصلاً موسیقی گوش نمی‌دهم'),
  ];

  static const velayatFaqih = [
    OptionItem(value: 'agree', label: 'موافق ولایت فقیه'),
    OptionItem(value: 'disagree', label: 'مخالف ولایت فقیه'),
  ];

  static const politicalOrientation = [
    OptionItem(value: 'principlist', label: 'اصولگرا'),
    OptionItem(value: 'reformist', label: 'اصلاح‌طلب'),
    OptionItem(value: 'revolutionary', label: 'انقلابی'),
    OptionItem(value: 'subversive', label: 'مخالف نظام'),
    OptionItem(value: 'none', label: 'اهل سیاست نیستم'),
    OptionItem(value: 'other', label: 'سایر'),
  ];

  static const politicalEvents = [
    OptionItem(value: 'always', label: 'همیشه شرکت می‌کنم'),
    OptionItem(value: 'sometimes', label: 'گاهی شرکت می‌کنم'),
    OptionItem(value: 'never', label: 'هرگز شرکت نمی‌کنم'),
  ];

  // ---------- بخش ۶: سلامت جسمی و روحی ----------
  static const healthStatus = [
    OptionItem(value: 'healthy', label: 'کاملاً سالم'),
    OptionItem(value: 'specificDisease', label: 'بیماری خاص (سرطان، ام‌اس و...)'),
    OptionItem(value: 'thalassemia', label: 'تالاسمی'),
    OptionItem(value: 'disability', label: 'نقص عضو و معلولیت'),
  ];

  static const thalassemiaType = [
    OptionItem(value: 'minor', label: 'مینور'),
    OptionItem(value: 'major', label: 'ماژور'),
  ];

  static const fertilityStatus = [
    OptionItem(value: 'healthy', label: 'بدون مشکل (سالم)'),
    OptionItem(value: 'needsTreatment', label: 'نیاز به درمان'),
    OptionItem(value: 'diagnosedInfertility', label: 'ناباروری تشخیص داده شده'),
  ];

  static const majorSurgery = [
    OptionItem(value: 'no', label: 'نداشته‌ام'),
    OptionItem(value: 'yes', label: 'داشته‌ام'),
  ];

  static const substanceUse = [
    OptionItem(value: 'none', label: 'هیچکدام'),
    OptionItem(value: 'cigarette', label: 'سیگار'),
    OptionItem(value: 'hookah', label: 'قلیان'),
    OptionItem(value: 'vape', label: 'ویپ / سیگار الکترونیکی'),
    OptionItem(value: 'alcohol', label: 'الکل'),
    OptionItem(value: 'drugs', label: 'مواد مخدر و روان گردان'),
    OptionItem(value: 'recovered', label: 'ترک کرده'),
  ];

  static const sportActivity = [
    OptionItem(value: 'never', label: 'هرگز ورزش نمی‌کنم'),
    OptionItem(value: 'sometimes', label: 'گاهی'),
    OptionItem(value: 'regular', label: 'منظم'),
    OptionItem(value: 'professional', label: 'حرفه‌ای'),
  ];

  static const socialMediaUsage = [
    OptionItem(value: 'low', label: 'استفاده کم (کمتر از ۱ ساعت در روز)'),
    OptionItem(value: 'moderate', label: 'استفاده متوسط (۱ تا ۳ ساعت در روز)'),
    OptionItem(value: 'high', label: 'استفاده زیاد (بیش از ۳ ساعت در روز)'),
    OptionItem(value: 'blogger', label: 'تولید کننده محتوا هستم (بلاگر)'),
  ];

  static const socialMediaPlatforms = [
    OptionItem(value: 'instagram', label: 'اینستاگرام'),
    OptionItem(value: 'telegram', label: 'تلگرام'),
    OptionItem(value: 'whatsapp', label: 'واتس‌اپ'),
    OptionItem(value: 'ita', label: 'ایتا / سروش / بله / روبیکا'),
    OptionItem(value: 'twitter', label: 'توییتر / X'),
    OptionItem(value: 'linkedin', label: 'لینکدین'),
    OptionItem(value: 'other', label: 'سایر'),
  ];

  static const travelFrequency = [
    OptionItem(value: 'never', label: 'هیچوقت سفر نمی‌روم'),
    OptionItem(value: 'onceOrTwiceYear', label: '۱-۲ بار در سال'),
    OptionItem(value: 'threeOrFourYear', label: '۳-۴ بار در سال'),
    OptionItem(value: 'monthly', label: 'ماهانه'),
    OptionItem(value: 'weekly', label: 'هر هفته'),
  ];

  // ---------- بخش ۷: اطلاعات خانوادگی ----------
  static const ethnicity = [
    OptionItem(value: 'fars', label: 'فارس'),
    OptionItem(value: 'turk', label: 'ترک'),
    OptionItem(value: 'kurd', label: 'کرد'),
    OptionItem(value: 'lor', label: 'لر'),
    OptionItem(value: 'baloch', label: 'بلوچ'),
    OptionItem(value: 'arab', label: 'عرب'),
    OptionItem(value: 'turkmen', label: 'ترکمن'),
    OptionItem(value: 'gilakMazani', label: 'گیلک / مازندرانی'),
    OptionItem(value: 'other', label: 'سایر'),
  ];

  static const parentEducation = [
    OptionItem(value: 'illiterate', label: 'بی‌سواد'),
    OptionItem(value: 'underDiploma', label: 'زیر دیپلم'),
    OptionItem(value: 'diploma', label: 'دیپلم'),
    OptionItem(value: 'associate', label: 'فوق دیپلم'),
    OptionItem(value: 'bachelor', label: 'کارشناسی'),
    OptionItem(value: 'master', label: 'کارشناسی ارشد'),
    OptionItem(value: 'phd', label: 'دکتری'),
    OptionItem(value: 'hawza', label: 'حوزوی'),
  ];

  static const parentStatus = [
    OptionItem(value: 'bothAlive', label: 'هر دو در قید حیات هستند'),
    OptionItem(value: 'fatherDeceased', label: 'پدر فوت شده است'),
    OptionItem(value: 'motherDeceased', label: 'مادر فوت شده است'),
    OptionItem(value: 'bothDeceased', label: 'هر دو فوت شده‌اند'),
  ];

  static const birthOrder = [
    OptionItem(value: 'first', label: 'فرزند اول'),
    OptionItem(value: 'middle', label: 'فرزند وسط'),
    OptionItem(value: 'last', label: 'فرزند آخر'),
    OptionItem(value: 'onlyChild', label: 'تک فرزند'),
  ];

  static const familyWealth = [
    OptionItem(value: 'poor', label: 'ضعیف'),
    OptionItem(value: 'average', label: 'متوسط'),
    OptionItem(value: 'good', label: 'خوب'),
    OptionItem(value: 'excellent', label: 'عالی'),
  ];

  static const religiousFamily = [
    OptionItem(value: 'veryReligious', label: 'بسیار مذهبی'),
    OptionItem(value: 'religious', label: 'مذهبی'),
    OptionItem(value: 'somewhatReligious', label: 'تا حدی مذهبی'),
    OptionItem(value: 'nonReligious', label: 'بی‌اعتقاد'),
    OptionItem(value: 'antiReligious', label: 'مخالف دین'),
  ];

  static const divorceInFamily = [
    OptionItem(value: 'none', label: 'هیچکدام'),
    OptionItem(value: 'parents', label: 'والدین'),
    OptionItem(value: 'siblings', label: 'خواهر/برادر'),
  ];

  static const familySubstanceUse = [
    OptionItem(value: 'none', label: 'هیچکدام'),
    OptionItem(value: 'cigarette', label: 'سیگار'),
    OptionItem(value: 'hookah', label: 'قلیان'),
    OptionItem(value: 'vape', label: 'ویپ / سیگار الکترونیکی'),
    OptionItem(value: 'alcohol', label: 'الکل'),
    OptionItem(value: 'drugs', label: 'مواد مخدر و روان گردان'),
    OptionItem(value: 'recovered', label: 'ترک کرده'),
  ];

  // ---------- بخش ۸: نگرش به زندگی مشترک ----------
  static const genderRoles = [
    OptionItem(value: 'traditional', label: 'سنتی (مرد شاغل، زن خانه‌دار)'),
    OptionItem(
      value: 'semiModern',
      label: 'نیمه‌مدرن (هر دو شاغل، تأمین هزینه‌های زندگی با مرد)',
    ),
    OptionItem(
      value: 'modern',
      label: 'مدرن (هر دو در تأمین هزینه‌های زندگی بصورت مساوی مشارکت می‌کنند)',
    ),
  ];

  static const houseworkDivision = [
    OptionItem(value: 'allWoman', label: 'همه بر عهده زن'),
    OptionItem(value: 'mostlyWoman', label: 'عمدتاً زن (مرد کمک می‌کند)'),
    OptionItem(value: 'equalSplit', label: 'تقسیم مساوی'),
    OptionItem(value: 'mostlyMan', label: 'عمدتاً مرد'),
  ];

  static const decisionMaking = [
    OptionItem(value: 'manAlone', label: 'مرد به تنهایی تصمیم می‌گیرد'),
    OptionItem(value: 'manConsultsWoman', label: 'مرد با مشورت زن تصمیم می‌گیرد'),
    OptionItem(value: 'bothTogether', label: 'هر دو با هم تصمیم می‌گیرند'),
    OptionItem(value: 'womanAlone', label: 'زن به تنهایی تصمیم می‌گیرد'),
  ];

  static const inlawRelation = [
    OptionItem(value: 'minimalContact', label: 'حداقل ارتباط'),
    OptionItem(
      value: 'respectfulWithBoundaries',
      label: 'رابطه محترمانه با حفظ حریم',
    ),
    OptionItem(value: 'closeAndIntimate', label: 'رابطه صمیمی و نزدیک'),
  ];

  static const residencePreference = [
    OptionItem(value: 'independent', label: 'مستقل (اجاره/خرید)'),
    OptionItem(value: 'withMyFamily', label: 'زندگی با خانواده خودم'),
  ];

  static const livingWithInlaws = [
    OptionItem(value: 'no', label: 'خیر'),
    OptionItem(value: 'yes', label: 'در صورت ضرورت بله'),
  ];

  static const idealChildren = [
    OptionItem(value: 'noChildren', label: 'تمایلی به داشتن فرزند ندارم'),
    OptionItem(value: 'one', label: '۱ فرزند'),
    OptionItem(value: 'two', label: '۲ فرزند'),
    OptionItem(value: 'three', label: '۳ فرزند'),
    OptionItem(value: 'fourOrMore', label: '۴ فرزند یا بیشتر'),
  ];

  // ---------- بخش ۹: سرگرمی‌ها و علایق ----------
  static const hobbies = [
    OptionItem(value: 'reading', label: 'کتابخوانی'),
    OptionItem(value: 'cinema', label: 'سینما و سریال'),
    OptionItem(value: 'documentaries', label: 'تماشای مستند'),
    OptionItem(value: 'music', label: 'موسیقی'),
    OptionItem(value: 'playing_instrument', label: 'نواختن سازهای موسیقی'),
    OptionItem(value: 'sports', label: 'ورزش و فعالیت بدنی'),
    OptionItem(value: 'watching_sports', label: 'تماشای مسابقات ورزشی'),
    OptionItem(value: 'nature', label: 'طبیعت‌گردی و کوهنوردی'),
    OptionItem(value: 'travel', label: 'سفر و جهانگردی'),
    OptionItem(value: 'cooking', label: 'آشپزی'),
    OptionItem(value: 'handicrafts', label: 'صنایع دستی و هنرهای تجسمی'),
    OptionItem(value: 'photography', label: 'عکاسی'),
    OptionItem(value: 'gaming', label: 'بازی‌های رایانه‌ای و کنسولی'),
    OptionItem(value: 'board_games', label: 'بازی‌های فکری و رومیزی'),
    OptionItem(value: 'pets', label: 'حیوانات خانگی'),
    OptionItem(value: 'plants', label: 'پرورش گیاهان'),
    OptionItem(value: 'charity', label: 'کارهای خیریه و داوطلبانه'),
    OptionItem(value: 'religious_ceremonies', label: 'شرکت در مراسمات مذهبی'),
    OptionItem(value: 'cultural_social', label: 'فعالیت فرهنگی و اجتماعی'),
    OptionItem(value: 'social_media', label: 'فعالیت در فضای مجازی'),
    OptionItem(value: 'learning', label: 'یادگیری مهارت‌های جدید'),
    OptionItem(value: 'entrepreneurship', label: 'فعالیت‌های کارآفرینانه'),
    OptionItem(value: 'other', label: 'سایر'),
  ];

  // ---------- بخش ۱۰: سایر ----------
  static const peopleSay = [
    OptionItem(value: 'religious', label: 'مسایل دینی'),
    OptionItem(value: 'party', label: 'سبک برگزاری مراسم و مهمانی‌ها'),
    OptionItem(value: 'wife', label: 'همسرداری، تربیت فرزند و خانواده'),
    OptionItem(value: 'relationship', label: 'شیوه ارتباط گرفتن با دیگران'),
    OptionItem(value: 'gift', label: 'در هدیه دادن‌ها'),
    OptionItem(value: 'job', label: 'شغل'),
    OptionItem(value: 'appearance', label: 'پوشش و مسایل ظاهری'),
    OptionItem(value: 'car', label: 'ماشین'),
    OptionItem(value: 'home', label: 'مسکن و وسایل منزل'),
    OptionItem(value: 'none', label: 'هیچکدام'),
  ];

  static const migrationPlan = [
    OptionItem(value: 'no', label: 'ندارم'),
    OptionItem(value: 'insideCountry', label: 'داخل کشور (به شهر دیگر)'),
    OptionItem(value: 'outsideCountry', label: 'خارج کشور'),
    OptionItem(value: 'depends', label: 'بستگی به شرایط دارد'),
  ];

  static const emergencyRelocation = [
    OptionItem(value: 'no', label: 'خیر'),
    OptionItem(value: 'yesInside', label: 'بله، داخل کشور'),
    OptionItem(value: 'yesOutside', label: 'بله، خارج کشور'),
    OptionItem(value: 'yesBoth', label: 'بله، هردو'),
  ];

  static const weddingDowry = [
    OptionItem(value: 'sharedCosts', label: 'هزینه‌ها به صورت مشترک'),
    OptionItem(value: 'groomResponsibility', label: 'بر عهده داماد'),
    OptionItem(value: 'brideResponsibility', label: 'بر عهده عروس'),
  ];
}