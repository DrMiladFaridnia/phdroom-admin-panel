// lib/app/pages/personality_tests/pmc_test_questions.dart

import 'package:persian_number_utility/persian_number_utility.dart';

enum PmcInputType {
  text,
  textarea,
  number,
  tel,
  date,
  time,
  radio,
  likert,
  ranking,
  matrix,
  dynamicTable,
  fillInBlank,
  group,
}

class PmcQuestion {
  final String id;
  final String text;
  final PmcInputType type;
  final List<String>? options;
  final List<PmcQuestion>? subQuestions; // For groups
  final Map<String, List<String>>? matrixConfig; // For Matrix: rows/cols
  final String? hint;
  final String? dependsOn;
  final dynamic showIfValue;
  final bool isRequired;

  PmcQuestion({
    required this.id,
    required this.text,
    required this.type,
    this.options,
    this.subQuestions,
    this.matrixConfig,
    this.hint,
    this.dependsOn,
    this.showIfValue,
    this.isRequired = true,
  });
}

class PmcState {
  final int index;
  final String title;
  final List<PmcQuestion> questions;

  PmcState({required this.index, required this.title, required this.questions});
}

final List<PmcState> pmcStates = [
  // ============================================================
  // STATE 1: اطلاعات اولیه + مشخصات فردی + نحوه آشنایی
  // ============================================================
  PmcState(
    index: 1,
    title: 'اطلاعات اولیه و مشخصات فردی',
    questions: [
      // Section 1: اطلاعات اولیه
      PmcQuestion(
        id: 'initial_prev_counseling',
        text: '۱. آیا پیش از این از مشاوره استفاده کرده‌اید؟',
        type: PmcInputType.radio,
        options: ['بله', 'خیر'],
      ),
      PmcQuestion(
        id: 'initial_prev_result',
        text: 'نتیجه؟',
        type: PmcInputType.textarea,
        dependsOn: 'initial_prev_counseling',
        showIfValue: 'بله',
      ),
      PmcQuestion(
        id: 'initial_how_met_center',
        text: '۲. چگونه با مرکز مشاوره پیش از ازدواج آشنا شده‌اید؟',
        type: PmcInputType.textarea,
      ),

      // Section 2: مشخصات فردی
      PmcQuestion(
        id: 'personal_gender',
        text: '۳. جنس',
        type: PmcInputType.radio,
        options: ['زن', 'مرد'],
      ),
      PmcQuestion(
        id: 'personal_birth_date',
        text: '۴. تاریخ تولد',
        type: PmcInputType.date,
      ),
      PmcQuestion(
        id: 'personal_marital_status',
        text: '۵. وضعیت تأهل فعلی',
        type: PmcInputType.radio,
        options: ['مجرد', 'مطلقه', 'ازدواج مجدد'],
      ),
      PmcQuestion(
        id: 'personal_education',
        text: '۶. سطح و رشته تحصیلی',
        type: PmcInputType.text,
      ),
      PmcQuestion(
        id: 'personal_birth_place',
        text: '۷. محل تولد',
        type: PmcInputType.text,
      ),
      PmcQuestion(
        id: 'personal_religion',
        text: '۸. دین',
        type: PmcInputType.text,
      ),
      PmcQuestion(
        id: 'personal_sect',
        text: '۹. مذهب',
        type: PmcInputType.text,
      ),
      PmcQuestion(
        id: 'personal_ethnicity',
        text: '۱۰. قومیت',
        type: PmcInputType.text,
      ),
      PmcQuestion(id: 'personal_job', text: '۱۱. شغل', type: PmcInputType.text),
      PmcQuestion(
        id: 'personal_income',
        text: '۱۲. میزان درآمد ماهیانه',
        type: PmcInputType.number,
      ),
      PmcQuestion(
        id: 'personal_birth_order',
        text: '۱۳. فرزند چندم خانواده هستید؟',
        type: PmcInputType.number,
      ),
      PmcQuestion(
        id: 'personal_sister_count',
        text: '۱۴. تعداد خواهر',
        type: PmcInputType.number,
      ),
      PmcQuestion(
        id: 'personal_brother_count',
        text: '۱۵. تعداد برادر',
        type: PmcInputType.number,
      ),
      PmcQuestion(
        id: 'personal_phone_mobile',
        text: '۱۶. تلفن همراه',
        type: PmcInputType.tel,
      ),
      PmcQuestion(
        id: 'personal_phone_social',
        text: '۱۷. تلفن شبکه مجازی',
        type: PmcInputType.tel,
      ),
      PmcQuestion(
        id: 'personal_phone_fixed',
        text: '۱۸. تلفن ثابت',
        type: PmcInputType.tel,
      ),
      PmcQuestion(
        id: 'personal_address',
        text: '۱۹. آدرس محل سکونت',
        type: PmcInputType.textarea,
      ),

      // Section 3: نحوه آشنایی
      PmcQuestion(
        id: 'meeting_method',
        text: '۲۰. نحوه آشنایی شما چگونه بوده است؟',
        type: PmcInputType.radio,
        options: ['سنتی', 'فامیلی', 'معرف', 'دوستی', 'مجازی'],
      ),
      PmcQuestion(
        id: 'meeting_desc',
        text: 'توضیح دهید',
        type: PmcInputType.textarea,
      ),
      PmcQuestion(
        id: 'meeting_duration',
        text: '۲۱. از زمان آشنایی شما چقدر می‌گذرد؟',
        type: PmcInputType.radio,
        options: [
          'کمتر از ۱۵ روز',
          'کمتر از یک ماه',
          'کمتر از ۳ ماه',
          'کمتر از ۶ ماه',
          'بیش از ۶ ماه',
        ],
      ),
      PmcQuestion(
        id: 'marriage_decision_duration',
        text: '۲۲. از زمانی که تصمیم به ازدواج گرفته‌اید چقدر می‌گذرد؟',
        type: PmcInputType.radio,
        options: [
          'کمتر از ۱۵ روز',
          'کمتر از یک ماه',
          'کمتر از ۳ ماه',
          'کمتر از ۶ ماه',
          'بیشتر از ۶ ماه',
        ],
      ),
      PmcQuestion(
        id: 'meeting_useful_talk_hours',
        text: '۲۳. در این مدت چند ساعت به‌طور مفید صحبت کرده‌اید؟',
        type: PmcInputType.radio,
        options: ['کمتر از ۵ ساعت', 'بین ۵ تا ۱۰ ساعت', 'بیشتر از ۱۰ ساعت'],
      ),
      PmcQuestion(
        id: 'counseling_goal',
        text: '۲۴. هدف شما از گرفتن مشاوره پیش از ازدواج چیست؟',
        type: PmcInputType.radio,
        options: [
          'کمک به شناخت یکدیگر',
          'کمک به فرایند تصمیم نهایی',
          'رفع ابهام‌هایی که دارم',
          'رفع مشکلاتی که پیش آمده',
          'یادگیری موضوعات جدید',
        ],
      ),
      PmcQuestion(
        id: 'relationship_status',
        text: '۲۵. وضعیت فعلی رابطه شما چگونه است؟',
        type: PmcInputType.radio,
        options: [
          'صرفاً مراسم خواستگاری',
          'خانواده مخالفند یا در جریان نیستند',
          'مراسم رسمی برگزار شده',
          'در فرایند تصمیم دچار تردید شده‌ایم',
          'با هم عقد کرده‌ایم',
        ],
      ),
      PmcQuestion(
        id: 'emotional_trend',
        text: '۲۶. در حال حاضر روند احساسی‌تان چگونه است؟',
        type: PmcInputType.radio,
        options: [
          'احساسم مثبت و رو به افزایش است',
          'احساسم اول منفی بود حالا رو به افزایش است',
          'احساسم مثبت اما تغییری نکرده',
          'نسبت به او احساسی ندارم',
          'احساس مبهمی دارم',
          'احساسم اول مثبت بود حالا در حال منفی شدن است',
        ],
      ),
      PmcQuestion(
        id: 'parent_sat_father',
        text: '۲۷. وضعیت رضایت والدین — پدرم',
        type: PmcInputType.likert,
        options: [
          'کاملاً راضی',
          'تقریباً راضی',
          'نظری ندارند',
          'تقریباً ناراضی',
          'کاملاً ناراضی',
        ],
      ),
      PmcQuestion(
        id: 'parent_sat_mother',
        text: '۲۸. وضعیت رضایت والدین — مادرم',
        type: PmcInputType.likert,
        options: [
          'کاملاً راضی',
          'تقریباً راضی',
          'نظری ندارند',
          'تقریباً ناراضی',
          'کاملاً ناراضی',
        ],
      ),
      PmcQuestion(
        id: 'spouse_parent_sat_father',
        text: '۲۹. وضعیت رضایت والدین — پدر همسر آینده‌ام',
        type: PmcInputType.likert,
        options: [
          'کاملاً راضی',
          'تقریباً راضی',
          'نظری ندارند',
          'تقریباً ناراضی',
          'کاملاً ناراضی',
        ],
      ),
      PmcQuestion(
        id: 'spouse_parent_sat_mother',
        text: '۳۰. وضعیت رضایت والدین — مادر همسر آینده‌ام',
        type: PmcInputType.likert,
        options: [
          'کاملاً راضی',
          'تقریباً راضی',
          'نظری ندارند',
          'تقریباً ناراضی',
          'کاملاً ناراضی',
        ],
      ),
    ],
  ),

  // ============================================================
  // STATE 2: ملاک‌های انتخاب همسر + نگرش‌ها و ارزش‌ها
  // ============================================================
  PmcState(
    index: 2,
    title: 'ملاک‌ها و نگرش‌های زندگی مشترک',
    questions: [
      PmcQuestion(
        id: 'criteria_top_3',
        text: '۳۷. حداقل سه مورد از ملاک‌های اصلی خود را بنویسید.',
        type: PmcInputType.group,
        subQuestions: [
          PmcQuestion(
            id: 'criteria_1',
            text: 'اولویت اول',
            type: PmcInputType.text,
          ),
          PmcQuestion(
            id: 'criteria_2',
            text: 'اولویت دوم',
            type: PmcInputType.text,
          ),
          PmcQuestion(
            id: 'criteria_3',
            text: 'اولویت سوم',
            type: PmcInputType.text,
          ),
        ],
      ),
      PmcQuestion(
        id: 'criteria_age',
        text: '۳۸. سن (تناسب سنی)',
        type: PmcInputType.likert,
        options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
      ),
      PmcQuestion(
        id: 'criteria_height',
        text: '۳۹. قد',
        type: PmcInputType.likert,
        options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
      ),
      PmcQuestion(
        id: 'criteria_edu',
        text: '۴۰. تحصیلات',
        type: PmcInputType.likert,
        options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
      ),
      PmcQuestion(
        id: 'criteria_body',
        text: '۴۱. اندام (تناسب اندام)',
        type: PmcInputType.likert,
        options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
      ),
      PmcQuestion(
        id: 'criteria_beauty',
        text: '۴۲. زیبایی',
        type: PmcInputType.likert,
        options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
      ),
      PmcQuestion(
        id: 'criteria_eco',
        text: '۴۳. اقتصاد (مسکن، درآمد)',
        type: PmcInputType.likert,
        options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
      ),
      PmcQuestion(
        id: 'criteria_attr',
        text: '۴۴. جذابیت',
        type: PmcInputType.likert,
        options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
      ),

      PmcQuestion(
        id: 'criteria_fam_eco',
        text: '۴۵. تناسب خانواده به لحاظ اقتصادی',
        type: PmcInputType.group,
        subQuestions: [
          PmcQuestion(
            id: 'criteria_fam_eco_imp',
            text: 'درجه اهمیت',
            type: PmcInputType.likert,
            options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
          ),
          PmcQuestion(
            id: 'criteria_fam_eco_type',
            text: 'نوع تناسب',
            type: PmcInputType.radio,
            options: ['همسطح', 'بالاتر', 'پایین‌تر'],
          ),
        ],
      ),
      PmcQuestion(
        id: 'criteria_fam_cul',
        text: '۴۶. تناسب خانواده به لحاظ فرهنگی',
        type: PmcInputType.group,
        subQuestions: [
          PmcQuestion(
            id: 'criteria_fam_cul_imp',
            text: 'درجه اهمیت',
            type: PmcInputType.likert,
            options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
          ),
          PmcQuestion(
            id: 'criteria_fam_cul_type',
            text: 'نوع تناسب',
            type: PmcInputType.radio,
            options: ['همسطح', 'بالاتر', 'پایین‌تر'],
          ),
        ],
      ),
      PmcQuestion(
        id: 'criteria_fam_rel',
        text: '۴۷. تناسب خانواده به لحاظ مذهبی',
        type: PmcInputType.group,
        subQuestions: [
          PmcQuestion(
            id: 'criteria_fam_rel_imp',
            text: 'درجه اهمیت',
            type: PmcInputType.likert,
            options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
          ),
          PmcQuestion(
            id: 'criteria_fam_rel_type',
            text: 'نوع تناسب',
            type: PmcInputType.radio,
            options: ['همسطح', 'بالاتر', 'پایین‌تر'],
          ),
        ],
      ),

      PmcQuestion(
        id: 'criteria_parent_accept',
        text: '۴۸. طرف مقابل برای خانواده‌ام قابل پذیرش باشد.',
        type: PmcInputType.likert,
        options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
      ),
      PmcQuestion(
        id: 'criteria_special',
        text: '۴۹. ملاک خاص شما',
        type: PmcInputType.textarea,
        hint: 'مانند تک‌فرزند بودن، نداشتن طلاق و...',
      ),
      PmcQuestion(
        id: 'criteria_other_1',
        text: '۵۰. موارد دیگر',
        type: PmcInputType.textarea,
      ),
      PmcQuestion(
        id: 'criteria_other_2',
        text: '۵۱. موارد دیگر',
        type: PmcInputType.textarea,
      ),

      // ملاک‌های شناختی
      PmcQuestion(
        id: 'criteria_faith',
        text: '۵۲. ایمان و تقید به واجبات/محرمات',
        type: PmcInputType.likert,
        options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
      ),
      PmcQuestion(
        id: 'criteria_faith_more',
        text: '۵۳. تقید مذهبی بیشتر (مستحبات/مکروهات)',
        type: PmcInputType.likert,
        options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
      ),
      PmcQuestion(
        id: 'criteria_pol_sync',
        text: '۵۴. هماهنگی نگرش‌های سیاسی',
        type: PmcInputType.likert,
        options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
      ),
      PmcQuestion(
        id: 'criteria_rational',
        text: '۵۵. عقلانیت',
        type: PmcInputType.likert,
        options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
      ),

      // ملاک‌های شخصیتی 58-74
      ...[
        'امانت‌داری',
        'دست و دلبازی',
        'وفاداری',
        'انصاف',
        'انعطاف‌پذیری',
        'خوشرویی',
        'شوخ‌طبعی',
        'شکرگذار و قدردان',
        'مشارکت‌جو',
        'نجابت',
        'تقوا',
        'پشتکار',
        'حمایتگر',
        'بلندهمتی',
        'با غیرت بودن',
        'باهوش بودن',
        'اعتدال',
      ].asMap().entries.map(
        (e) => PmcQuestion(
          id: 'criteria_personality_${e.key + 58}',
          text: '${(e.key + 56).toString().toPersianDigit()}. ${e.value}',
          type: PmcInputType.likert,
          options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
        ),
      ),

      // معیارهای سلبی 75-82
      ...[
        'ضعف اقتصادی شدید',
        'فقدان نظام ارزشی مشخص',
        'ناپایبندی به تکالیف دینی',
        'رفتارهای معارض با دین',
        'برقرار نشدن رابطه عاطفی',
        'ویژگی‌های معارض با جنسیت',
        'اخلاق و عادات منفی',
        'موضع‌گیری سیاسی مخالف',
      ].asMap().entries.map(
        (e) => PmcQuestion(
          id: 'criteria_negative_${e.key + 75}',
          text: '${(e.key + 73).toString().toPersianDigit()}. ${e.value}',
          type: PmcInputType.likert,
          options: ['مهم است', 'تاحدی مهم است', 'مهم نیست'],
        ),
      ),

      // Section 5: چرا می‌خواهید ازدواج کنید؟ 83-93
      ...[
        'رشد و کمال شخصی',
        'کامل کردن دین',
        'عمل به سنت پیامبر(ص)',
        'رسیدن به آرامش روانی',
        'ارضاء نیازهای جنسی',
        'رهایی از سختی‌های زندگی با خانواده',
        'حل مشکلات مجردی',
        'فرزندآوری',
        'فشارهای اجتماعی',
        'رسیدن به عشق',
        'نگرانی از مجرد ماندن',
      ].asMap().entries.map(
        (e) => PmcQuestion(
          id: 'marriage_why_${e.key + 83}',
          text: '${(e.key + 81).toString().toPersianDigit()}. ${e.value}',
          type: PmcInputType.likert,
          options: ['موافق', 'تاحدی', 'مخالف'],
        ),
      ),

      // Section 6: تعریف زندگی مشترک
      PmcQuestion(
        id: 'marriage_def',
        text: '۹۲. مهمترین تعریف شما از زندگی مشترک چیست؟',
        type: PmcInputType.textarea,
      ),
      PmcQuestion(
        id: 'marriage_def_source',
        text: '۹۳. چگونه به این تعریف رسیده‌اید؟',
        type: PmcInputType.textarea,
      ),

      // جای خالی 96-105
      PmcQuestion(
        id: 'blank_96',
        text:
            '۹۴. اگر در زندگی مشترک من ............... وجود داشته باشد من احساس آرامش می‌کنم.',
        type: PmcInputType.text,
      ),
      PmcQuestion(
        id: 'blank_97',
        text: '۹۵. اگر همسر من ............... باشد من احساس خوشبختی می‌کنم.',
        type: PmcInputType.text,
      ),
      PmcQuestion(
        id: 'blank_98',
        text:
            '۹۶. من می‌دانم که اگر ............... بشود همسرم را خوشبخت می‌کنم.',
        type: PmcInputType.text,
      ),
      PmcQuestion(
        id: 'blank_99',
        text: '۹۷. اگر همسر من ............... باشد زندگی را تحمل نمی‌کنم.',
        type: PmcInputType.text,
      ),
      PmcQuestion(
        id: 'blank_100',
        text: '۹۸. وقتی در زندگی ............... باشد شکست می‌خورد.',
        type: PmcInputType.text,
      ),
      PmcQuestion(
        id: 'blank_101',
        text: '۹۹. مهمترین مرجع زندگی زناشویی من ............... است.',
        type: PmcInputType.text,
      ),
      PmcQuestion(
        id: 'blank_102',
        text: '۱۰۰. آرزوی من در زندگی ............... است.',
        type: PmcInputType.text,
      ),
      PmcQuestion(
        id: 'blank_103',
        text: '۱۰۱. بزرگترین ترس من در زندگی ............... است.',
        type: PmcInputType.text,
      ),
      PmcQuestion(
        id: 'blank_104',
        text: '۱۰۲. برایم مهم بوده است که همسرم شبیه ............... باشد.',
        type: PmcInputType.text,
      ),
      PmcQuestion(
        id: 'blank_105',
        text: '۱۰۳. برایم مهم بوده است که همسرم شبیه ............... نباشد.',
        type: PmcInputType.text,
      ),

      PmcQuestion(
        id: 'resolve_conflict_ranking',
        text:
            '۱۰۴. سه شاخص مهم خود را برای حل اختلاف به ترتیب اولویت مشخص کنید.',
        type: PmcInputType.ranking,
        options: [
          'علم',
          'دین',
          'خانواده',
          'عرف',
          'روحانی محل',
          'فرد مهم از خانواده',
          'مشاوره تخصصی',
        ],
      ),
      PmcQuestion(
        id: 'life_axis_ranking',
        text: '۱۰۵. محور اساسی فعالیت‌های زندگی شما به کدام حوزه تعلق دارد؟',
        type: PmcInputType.ranking,
        options: [
          'هنر',
          'اقتصاد',
          'مذهب',
          'موقعیت اجتماعی',
          'علم و دانش',
          'سیاست',
        ],
      ),
      PmcQuestion(
        id: 'money_meaning',
        text: '۱۰۶. درآمد و پول برای شما چه معنایی دارد؟',
        type: PmcInputType.textarea,
      ),
    ],
  ),

  // ============================================================
  // STATE 3: جداول نگرش (پول و خانواده)
  // ============================================================
  PmcState(
    index: 3,
    title: 'نگرش‌های اقتصادی و انسجام خانواده',
    questions: [
      // Table 2: پول 131-150
      ...[
        'من دنبال افرادی می‌گردم که از لحاظ مالی بسیار موفق هستند',
        'موقع خریدهای اصلی، یکی از ملاحظات مهم این است که دیگران چه فکری راجع به انتخاب من می‌کنند؟',
        'داشتن چیزهایی که کیفیت بالایی دارند انعکاس از ویژگی‌های من است',
        'برایم مهم است که سبک زندگی مشابه یا بهتر از همسایگانم (همکارانم) داشته باشم',
        'داشتن مقداری پس‌انداز پولی برایم بسیار مهم است',
        'من ترجیح می‌دهم که پول‌های اضافی‌ام را در بانک نگهداری کنم تا اینکه چیزهای نو بخرم',
        'من ترجیح می‌دهم سرمایه‌گذاری ایمن با سود (عواید) متوسط داشته باشم تا اینکه یک سرمایه‌گذاری پرریسک با بازگشت (سود) بسیار بالا داشته باشم',
        'وقتی می‌دانم پول به اندازه کافی داریم، احساس رضایت می‌کنم',
        'واقعاً از خرید رفتن و خرید چیزهای نو لذت می‌برم',
        'مردانی که پول بیشتری دارند، گرمی بیشتری دارند',
        'واقعاً از خرج کردن پول برای خودم و دیگران لذت می‌برم',
        'با پول نمی‌توان خوشبختی (شادکامی) خرید اما مطمئناً برای شادکامی کمک‌کننده است',
        'کسی که درآمد مالی (پول) خانه با اوست، تصمیم‌گیرنده است',
        'برایم سخت است که همه پولم را در یک حساب مشترک بگذارم',
        'یکی از مهمترین مزایای پول برایم توانایی نفوذ داشتن روی دیگران است',
        'فکر می‌کنم هر یک از ما باید کنترل پولی که بدست می‌آوریم را داشته باشیم',
        'حتماً بخشی از پولم را برای نیازمندان صرف می‌کنم',
        'به حلال بودن پولی که در می‌آورم حساس هستم',
        'درآمد زن در زندگی مهم است',
        'پول قدرت می‌آورد',
      ].asMap().entries.map(
        (e) => PmcQuestion(
          id: 'money_t2_${e.key + 131}',
          text: '${(e.key + 107).toString().toPersianDigit()}. ${e.value}',
          type: PmcInputType.likert,
          options: [
            'کاملاً مخالفم',
            'مخالفم',
            'نمی‌دانم',
            'مخالفم',
            'کاملاً مخالفم',
          ],
        ),
      ),

      // Table 3: خانواده 151-202
      ...[
        'اعضای خانواده در زندگی یکدیگر دخالت دارند',
        'خانواده ما راه‌های جدیدی را برای کنار آمدن با مشکلات امتحان می‌کنند',
        'ما با افراد بیرون از خانه بهتر از اعضای خانواده کنار می‌آییم',
        'ما اوقات بسیار زیادی را با یکدیگر می‌گذرانیم',
        'شکستن قوانین خانواده، پیامدهای سفت و سختی را در پی دارد',
        'به نظر می‌رسد هرگز خانواده ما سازمان‌دهی ندارد',
        'اعضای خانواده ما احساس نزدیکی بسیار زیادی با یکدیگر می‌کنند',
        'مدیریت و رهبری والدین در خانواده ما مبتنی بر مساوات است',
        'به نظر می‌رسد اعضای خانواده وقتی در خانه حضور دارند از برقراری ارتباط با یکدیگر اجتناب می‌کنند',
        'اعضای خانواده ما برای سپری کردن وقت آزادشان با یکدیگر، تحت فشار هستند',
        'وقتی از یکی از اعضای خانواده اشتباهی سر می‌زند، پیامدهای کار او مشخص و واضح است',
        'سخت است که متوجه شویم چه کسی رهبر خانواده ماست',
        'اعضای خانواده در مواقع دشوار و سختی‌ها یکدیگر را حمایت می‌کنند',
        'در خانواده ما قوانین و اصول عادلانه‌ای حاکم است',
        'اعضای خانواده در مورد دوستان یکدیگر اطلاعات بسیار کمی دارند',
        'اعضای خانواده بسیار به یکدیگر وابسته‌اند',
        'خانواده ما تقریباً برای هر موقعیتی قانون دارد',
        'در خانواده ما هیچ چیز قابل حصول نیست (روال امور معلوم نیست)',
        'اعضای خانواده در مورد تصمیمات مهم با یکدیگر مشورت می‌کنند',
        'خانواده‌ام می‌تواند به هنگام لزوم خود را با تغییرات سازگار کند',
        'اعضای خانواده وقتی که مسئله‌ای برای حل شدن وجود دارد راه خودشان را می‌روند',
        'اعضای خانواده به دوستان بیرون از خانواده کمتر نیاز دارند',
        'اعضای خانواده‌ام بسیار سازمان‌یافته هستند (انسجام دارند)',
        'در خانواده‌ام اینکه چه کسی مسئولیت چه چیزی را بر عهده بگیرد (مانند کارها و فعالیت‌ها) مشخص است',
        'اعضای خانواده‌ام دوست دارند بخشی از اوقات فراغتشان را با یکدیگر سپری کنند',
        'انجام مسئولیت‌های خانه‌داری را به نوبت تغییر می‌دهیم',
        'خانواده‌ام به ندرت کارها را با هم انجام می‌دهند',
        'احساس می‌کنیم بسیار به یکدیگر همبسته‌ایم',
        'خانواده‌ام وقتی تغییری در برنامه‌ها یا امور روزمره‌مان ایجاد می‌شود، احساس ناکامی می‌کنند',
        'هیچ رهبری در خانواده ما وجود ندارد',
        'با وجود اینکه اعضای خانواده دارای علاقه‌های شخصی هستند، اما آنها همچنان در فعالیت‌های خانوادگی شرکت می‌کنند',
        'در خانواده‌مان قواعد و نقش‌های مشخصی داریم',
        'اعضای خانواده به ندرت به یکدیگر وابسته هستند',
        'در صورتی که اعضای خانواده کاری را بیرون از خانواده انجام دهند، رنجیده خاطر می‌شویم',
        'در خانواده ما پیروی از قواعد مهم است',
        'بعضی مواقع برای خانواده ما حفظ نظم اینکه چه کسی کارهای مختلف خانه‌داری را انجام دهد، سخت است',
        'خانواده ما بین نزدیکی و دوری‌گزینی با یکدیگر تعادل برقرار می‌کند',
        'وقتی مشکلی ایجاد می‌شود، ما به مصالحه و توافق می‌رسیم',
        'خانواده ما عمدتاً به طور مستقل عمل می‌کنند',
        'در صورتی که اعضای خانواده بخواهند اوقاتی را خارج از خانواده سپری کنند، دچار احساس گناه می‌شوند',
        'همین که تصمیمی در خانواده گرفته شود تغییر دادن آن تصمیم بسیار دشوار است',
        'خانواده ما به هم ریخته و ناآرام است',
        'اعضای خانواده در مورد اینکه چگونه با یکدیگر ارتباط برقرار می‌کنند، رضایت دارند',
        'اعضای خانواده بسیار در گوش دادن خوب عمل می‌کنند',
        'اعضای خانواده محبت‌شان را به یکدیگر ابراز می‌کنند',
        'اعضای خانواده می‌توانند از یکدیگر آنچه را که می‌خواهند تقاضا کنند',
        'اعضای خانواده می‌توانند در آرامش درباره مشکلات با یکدیگر بحث کنند',
        'اعضای خانواده در مورد عقاید و باورهایشان با یکدیگر بحث می‌کنند',
        'وقتی اعضای خانواده از یکدیگر سؤال می‌پرسند، پاسخ‌های صادقانه دریافت می‌کنند',
        'اعضای خانواده تلاش می‌کنند تا احساسات یکدیگر را درک کنند',
        'وقتی اعضای خانواده عصبانی هستند به ندرت درباره یکدیگر به بیان موارد منفی می‌پردازند',
        'اعضای خانواده احساسات واقعی خود را به یکدیگر ابراز می‌کنند',
      ].asMap().entries.map(
        (e) => PmcQuestion(
          id: 'fam_t3_${e.key + 151}',
          text: '${(e.key + 127).toString().toPersianDigit()}. ${e.value}',
          type: PmcInputType.likert,
          options: [
            'کاملاً موافق',
            'تقریباً موافق',
            'تاحدی موافق',
            'تقریباً مخالف',
            'کاملاً مخالف',
          ],
        ),
      ),

      // رضایت خانواده 203-212
      ...[
        'میزان قرابت و نزدیکی میان اعضای خانواده‌ام',
        'توانایی خانواده‌ام برای مقابله با استرس',
        'انعطاف‌پذیری خانواده‌ام در برابر مشکلات',
        'توانایی خانواده‌ام در سهیم شدن تجارب مثبت و منفی',
        'کیفیت ارتباط میان اعضای خانواده',
        'توانایی خانواده برای حل تعارضات',
        'میزان زمانی که به عنوان یک خانواده در کنار یکدیگر سپری می‌کنیم',
        'شیوه بحث درباره مشکلات',
        'اینکه خانواده‌ام، جانب عدالت را به هنگام انتقادگری رعایت می‌کنند',
        'نگرانی و دلسوزی اعضای خانواده برای یکدیگر',
      ].asMap().entries.map(
        (e) => PmcQuestion(
          id: 'fam_sat_${e.key + 203}',
          text: '${(e.key + 179).toString().toPersianDigit()}. ${e.value}',
          type: PmcInputType.likert,
          options: ['کاملاً راضی', 'بسیار راضی', 'راضی', 'تاحدی راضی'],
        ),
      ),
    ],
  ),

  // ============================================================
  // STATE 4: جدول شماره 4 + جدول شماره 6
  // ============================================================
  PmcState(
    index: 4,
    title: 'ارزیابی خانواده و ویژگی‌های فردی',
    questions: [
      // Table 4: ارزیابی خانواده 213-247
      ...[
        'خانواده من در تربیت سخت‌گیر بوده‌اند',
        'دردرسرهای خانواده من همواره بخاطر حرف دیگران (نفوذ دیگران) بوده است',
        'خانواده من در تربیت قواعد با ثباتی داشتند که برای فرزندان قابل درک بود',
        'مسؤولیت تربیت در خانواده من به عهده پدر بوده است',
        'وقتی کسی خط قرمز خانواده را زیرپا گذاشت، بخشش او در خانواده سخت است',
        'عضوی از خانواده من بودن برای هرکسی خوشایند است',
        'داشتن برنامه مشترک با خانواده بعد از ازدواج، توقع طبیعی خانواده من است',
        'هماهنگی بین انتظارات همسر و توقعات خانواده‌ام به من استرس خواهد داد',
        'والدینم در امور زندگی فرزندان بعد از ازدواج از روی خیرخواهی دخالت می‌کنند',
        'خانواده من حمایتگر هستند',
        'پدرم از ازدواج با مادرم راضی است',
        'مادرم از ازدواج با پدرم راضی است',
        'خانواده من سیاست خوبی برای حل بحران‌های خانوادگی دارند',
        'گرفتن توجه و حمایت در خانواده من بستگی به جنسیت فرزندان داشت',
        'اعضای خانواده در باره تصمیم‌های مهم با هم مشورت می‌کنند',
        'خانواده‌ام به هنگام لزوم با تغییرات سازگار می‌شود',
        'روابط والدینم اینگونه است که پدرم به مادر ابراز محبت می‌کند و مادرم به پدر قدرت می‌دهد',
        'در خانواده ما قواعد و نقش‌های اعضا کاملاً مشخص هستند',
        'اعضای خانواده محبتشان را به هم ابراز می‌کنند',
        'اعضای خانواده خواسته‌های یکدیگر را اجابت می‌کنند',
        'ابراز عقیده در خانواده ما باعث ایجاد تنش می‌شود',
        'خانواده من حتی بعد از ازدواج سعی می‌کند کنترل فرزندان خود را از دست ندهند',
        'خانواده من در حفظ روابط خود با فرزندان با خانواده طرف مقابل رقابت می‌کنند',
        'در خانواده ما اکثر اوقات همه سرشان به موبایل یا کار خودشان مشغول است',
        'در خانواده من هرکسی وظایف مشخصی دارد',
        'در خانواده من هرکسی ساز خودش را می‌زند',
        'دخالت پدر/مادر بزرگ‌ها، در خانواده ما همواره باعث دردسر بوده است',
        'رفت و آمد با فامیل پدری (عمو/عمه) همواره در خانواده ما دردسرزا بوده است',
        'رفت و آمد با فامیل مادری (خاله/دایی)، همواره در خانواده ما دردسرزا بوده است',
        'روابط در خانواده من به نحوی بوده است که اقتدار پدر را احساس نمی‌کردم',
        'روابط در خانواده من به نحوی بوده است که مهربانی مادر را احساس نمی‌کردم',
        'در خانواده من قدردانی نسبت به یکدیگر به سختی صورت می‌گیرد',
        'گفتن عیب اعضای خانواده جلو دیگران یا همدیگر، در خانواده من مرسوم است',
        'خانواده من نقاط قوت یکدیگر را جلو دیگران برجسته‌تر نشان می‌دهند',
        'تشکر کردن از یکدیگر در خانواده ما مرسوم نیست',
      ].asMap().entries.map(
        (e) => PmcQuestion(
          id: 'eval_t4_${e.key + 213}',
          text: '${(e.key + 189).toString().toPersianDigit()}. ${e.value}',
          type: PmcInputType.likert,
          options: ['کاملاً درست', 'درست', 'نامشخص', 'تقریباً درست', 'برعکس'],
        ),
      ),

      // Table 6: ویژگی فردی 248-291
      ...[
        'به راحتی می‌توانم روی دیگران و آینده حساب کنم',
        'وقتی تلاش می‌کنم امیدوارم نتیجه مطلوب برایم حاصل شود',
        'خیلی از کارهایم را می‌توانم بدون کمک دیگران انجام دهم',
        'وقتی تصمیم می‌گیرم می‌توانم آن را تا پایان به نتیجه برسانم',
        'احساس می‌کنم دیگران قصد دارند مانع رسیدن من به اهدافم شوند',
        'دست به هر کاری که می‌زنم با مشکلات متعددی مواجه می‌شوم و گاهی از پیش می‌دانم موفق نمی‌شوم',
        'برای اشتباهات انجام نداده نیز شرمنده می‌شوم',
        'گاهی خود را به انجام کارها یا تشریفاتی مجبور می‌بینم',
        'اراده قوی دارم',
        'در تصمیم‌گیری‌ها احساس قدرت و آزادی می‌کنم',
        'قدرت شروع هر کاری که در توانم باشد را دارم',
        'خیلی وقت‌ها نمی‌توانم از استعدادم استفاده کنم',
        'خیلی وقت‌ها حرف‌هایی که دیگران در جمع می‌زند در ذهن من هست اما جرأت گفتنش را ندارم',
        'خودم را به خاطر اشتباهاتم سرزنش می‌کنم',
        'به خاطر فکر کردن به اشتباه و گناهم خود را مقصر می‌دانم',
        'می‌توانم کارهایم را با نوآوری‌های مفید انجام دهم',
        'کارهایم را بدون طرح و نقشه خاصی انجام می‌دهم و گاهی هم مطلوب است',
        'مهارت‌هایی دارم که می‌توانم از عهده زندگیم برآیم',
        'شواهدی از تجربیاتم دارم که شایستگی مرا برای زندگی مشترک ثابت می‌کند',
        'اغلب، کارهایم را کمتر از آنچه واقعاً ارزش دارد می‌سنجم',
        'احساس حقارت می‌کنم',
        'هرچند خودم را بالاتر از دیگران می‌دانم اما از درون احساس بی‌ارزشی می‌کنم',
        'در انجام تکالیف خیلی احساس سستی و تنبلی دارم',
        'در دوره نوجوانی‌ام به راحتی می‌توانستم با همسایگانم دوستی با دوام داشته باشم',
        'نمی‌توانم به خاطر اشتباه دوست صمیمی‌ام او را ببخشم',
        'در تجربیاتم شواهدی دارم که حتی از اشتباه عمدی دوستانم می‌گذرم',
        'ملاک‌هایی را برای انتخاب‌های اساسی‌ام دارم که نظام ارزشی من را تشکیل می‌دهد',
        'تشخیص یک کار درست از درست‌تر و بد از بدتر برایم آسان است',
        'در زندگی اصولی دارم که حاضر نیستم تحت هیچ شرایطی تغییر کنند',
        'نسبت به تکالیف مذهبی پایبندم هرچند منطق برخی از آنها را درک نکنم',
        'چارچوب‌های اعتقادی و ارزشی‌ام ملاک تصمیم‌گیری من نیست',
        'به حقیقتی ثابت در دنیا اعتقاد ندارم',
        'هیچ چیزی برایم قابل اثبات نیست',
        'در زندگی‌ام اهداف پایداری دارم',
        'می‌فهمم زندگی منشأ و غایت و هدفی دارد',
        'لذت‌بخش‌ترین کار برایم انجام کاری است که دوست دارم و آن را درست انجام می‌دهم',
        'احساس می‌کنم تنها می‌مانم',
        'برایم قابل درک و پذیرش است که کسانی که آنها را خیلی دوست دارم بدون من علایق خود را دنبال کنند',
        'فکر می‌کنم می‌توانم کسی را بی‌قید و شرط دوست داشته باشم',
        'برایم قابل درک است که کسانی را که دوست دارم محدود نکنم',
        'برای زندگی زناشویی و تربیت فرزندانم الگوی مشخصی دارم',
        'به طور خودکار عیب عزیزانم را می‌پوشانم',
        'نقاط قوت عزیزانم را اغراق می‌کنم و به دیگران می‌گویم',
        'از مذهبم می‌توانم برنامه زندگی بگیرم',
      ].asMap().entries.map(
        (e) => PmcQuestion(
          id: 'axis6_${e.key + 248}',
          text: '${(e.key + 224).toString().toPersianDigit()}. ${e.value}',
          type: PmcInputType.likert,
          options: ['۰ (کاملاً غلط)', '۱', '۲', '۳', '۴', '۵ (کاملاً درست)'],
        ),
      ),
    ],
  ),

  // ============================================================
  // STATE 5: سلامت + رضایت + محور پنجم خانواده + پایان + ازدواج مجدد
  // ============================================================
  PmcState(
    index: 5,
    title: 'سلامت، خانواده و اطلاعات پایانی',
    questions: [
      // Table 7: سلامت 292-311
      ...[
        'از نظر جسمی مشکلی دارم یا مبتلا به بیماری‌هایی هستم',
        'سابقه بیماری‌های جسمی که نیاز به بستری شدن داشته باشند را دارم',
        'سابقه بیماری‌های عفونی شدید را داشته‌ام',
        'سابقه تب و تشنج داشته‌ام',
        'همه بیماری‌های جسمی‌ام درمان شده‌اند',
        'سابقه مشکل جسمی که زمینه مشکلات زناشویی و خانوادگی باشد ندارم',
        'در باره سلامت جسمی‌ام اطلاعاتی ندارم',
        'سابقه ناراحتی عصبی دارم',
        'گاهی آنقدر خلقم تنگ می‌شود که نمی‌توانم آن را کنترل کنم',
        'عصبانیت‌های غیر قابل کنترل (مهار) دارم',
        'استرس‌های مختلف توانم را کاهش داده‌اند',
        'از درون احساس ناامنی می‌کنم',
        'در برقراری و نگهداری ارتباط چندان موفق نیستم',
        'مرتب شغلم را تغییر می‌دهم',
        'احساس ضعف روانی می‌کنم',
        'برخی کارهای تکراری دارم که اگر انجام ندهم دچار اضطراب شدید می‌شوم',
        'قبلاً مواد مخدر مصرف می‌کردم',
        'در حال حاضر به طور تفریحی مصرف مواد دارم',
        'در حال حاضر به طور تفریحی از مشروبات الکلی استفاده می‌کنم',
        'قبلاً از مشروبات الکلی استفاده می‌کردم',
      ].asMap().entries.map(
        (e) => PmcQuestion(
          id: 'health_t7_${e.key + 292}',
          text: '${(e.key + 268).toString().toPersianDigit()}. ${e.value}',
          type: PmcInputType.likert,
          options: ['کاملاً درست', 'درست', 'تا حدی درست', 'غلط', 'کاملاً غلط'],
        ),
      ),

      // رضایت از زندگی 312-316
      ...[
        'زندگی من در اکثر موارد با ایده‌آل‌هایم تطبیق دارد',
        'شرایط زندگی من عالی است',
        'از زندگیم راضی هستم',
        'تا کنون هر آنچه را که در زندگی می‌خواستم به دست آوردم',
        'اگر می‌شد زندگی را دوباره شروع کنم (به عقب برگردم) تقریباً هیچ چیز را تغییر نمی‌دادم',
      ].asMap().entries.map(
        (e) => PmcQuestion(
          id: 'life_sat_${e.key + 312}',
          text: '${(e.key + 288).toString().toPersianDigit()}. ${e.value}',
          type: PmcInputType.likert,
          options: [
            'کاملاً موافقم',
            'موافقم',
            'نظری ندارم',
            'مخالفم',
            'کاملاً مخالفم',
          ],
        ),
      ),

      // محور پنجم (ادامه) - خانواده
      PmcQuestion(
        id: 'parents_alive_status',
        text: 'آیا پدر و مادر شما در قید حیات هستند؟',
        type: PmcInputType.group,
        subQuestions: [
          PmcQuestion(
            id: 'father_alive',
            text: 'پدر',
            type: PmcInputType.radio,
            options: ['بلی', 'خیر'],
          ),
          PmcQuestion(
            id: 'father_death_date',
            text: 'تاریخ فوت پدر',
            type: PmcInputType.date,
            dependsOn: 'father_alive',
            showIfValue: 'خیر',
          ),
          PmcQuestion(
            id: 'father_death_cause',
            text: 'علت فوت پدر',
            type: PmcInputType.text,
            dependsOn: 'father_alive',
            showIfValue: 'خیر',
          ),
          PmcQuestion(
            id: 'mother_alive',
            text: 'مادر',
            type: PmcInputType.radio,
            options: ['بلی', 'خیر'],
          ),
          PmcQuestion(
            id: 'mother_death_date',
            text: 'تاریخ فوت مادر',
            type: PmcInputType.date,
            dependsOn: 'mother_alive',
            showIfValue: 'خیر',
          ),
          PmcQuestion(
            id: 'mother_death_cause',
            text: 'علت فوت مادر',
            type: PmcInputType.text,
            dependsOn: 'mother_alive',
            showIfValue: 'خیر',
          ),
        ],
      ),
      PmcQuestion(
        id: 'father_specs',
        text: 'مشخصات پدر',
        type: PmcInputType.group,
        subQuestions: [
          PmcQuestion(id: 'father_age', text: 'سن', type: PmcInputType.number),
          PmcQuestion(id: 'father_job', text: 'شغل', type: PmcInputType.text),
          PmcQuestion(
            id: 'father_edu',
            text: 'میزان تحصیلات',
            type: PmcInputType.text,
          ),
        ],
      ),
      PmcQuestion(
        id: 'father_traits',
        text: 'سه ویژگی پدر',
        type: PmcInputType.group,
        subQuestions: [
          PmcQuestion(id: 'father_trait_1', text: '۱', type: PmcInputType.text),
          PmcQuestion(id: 'father_trait_2', text: '۲', type: PmcInputType.text),
          PmcQuestion(id: 'father_trait_3', text: '۳', type: PmcInputType.text),
        ],
      ),
      PmcQuestion(
        id: 'mother_specs',
        text: 'مشخصات مادر',
        type: PmcInputType.group,
        subQuestions: [
          PmcQuestion(id: 'mother_age', text: 'سن', type: PmcInputType.number),
          PmcQuestion(id: 'mother_job', text: 'شغل', type: PmcInputType.text),
          PmcQuestion(
            id: 'mother_edu',
            text: 'میزان تحصیلات',
            type: PmcInputType.text,
          ),
        ],
      ),
      PmcQuestion(
        id: 'mother_traits',
        text: 'سه ویژگی مادر',
        type: PmcInputType.group,
        subQuestions: [
          PmcQuestion(id: 'mother_trait_1', text: '۱', type: PmcInputType.text),
          PmcQuestion(id: 'mother_trait_2', text: '۲', type: PmcInputType.text),
          PmcQuestion(id: 'mother_trait_3', text: '۳', type: PmcInputType.text),
        ],
      ),
      PmcQuestion(
        id: 'similarity_mother',
        text: 'کدامیک از ویژگی‌های شما به مادر شباهت دارند؟',
        type: PmcInputType.textarea,
      ),
      PmcQuestion(
        id: 'similarity_father',
        text: 'کدامیک از ویژگی‌های شما به پدرتان شباهت دارند؟',
        type: PmcInputType.textarea,
      ),
      PmcQuestion(
        id: 'closeness_parent',
        text: 'با کدامیک از والدین خود احساس نزدیکی بیشتری می‌کنید؟',
        type: PmcInputType.radio,
        options: ['پدر', 'مادر', 'دیگری'],
      ),
      PmcQuestion(
        id: 'closeness_other',
        text: 'بنویسید',
        type: PmcInputType.text,
        dependsOn: 'closeness_parent',
        showIfValue: 'دیگری',
      ),

      PmcQuestion(
        id: 'siblings_specs_group',
        text: 'مشخصات خواهرها و برادرها',
        type: PmcInputType.group,
        subQuestions: [
          PmcQuestion(
            id: 'siblings_sync',
            text: 'هماهنگی خواهرها و برادرهای دو طرف',
            type: PmcInputType.radio,
            options: ['بلی', 'خیر'],
          ),
          PmcQuestion(
            id: 'siblings_table',
            text: 'جدول مشخصات خواهر/برادر',
            type: PmcInputType.dynamicTable,
            matrixConfig: {
              'cols': [
                'نام خواهر/برادر به ترتیب تولد',
                'سن',
                'تحصیلات',
                'شغل',
                'وضعیت تأهل',
                'وضعیت سلامت',
              ],
            },
          ),
        ],
      ),

      PmcQuestion(
        id: 'step_parent_group',
        text: 'تجربه زندگی با ناپدری/نامادری',
        type: PmcInputType.group,
        subQuestions: [
          PmcQuestion(
            id: 'step_father_exp',
            text: 'تجربه زندگی با ناپدری',
            type: PmcInputType.radio,
            options: ['بلی', 'خیر'],
          ),
          PmcQuestion(
            id: 'step_mother_exp',
            text: 'تجربه زندگی با نامادری',
            type: PmcInputType.radio,
            options: ['بلی', 'خیر'],
          ),
        ],
      ),

      PmcQuestion(
        id: 'family_history_matrix',
        text: 'سابقه موارد در خانواده',
        type: PmcInputType.matrix,
        matrixConfig: {
          'rows': [
            'طلاق',
            'بیماری مزمن جسمی',
            'مشروبات الکلی',
            'بیماری روانی مزمن (اسکیزوفرنی، دوقطبی و ...)',
            'مصرف داروی اعصاب',
            'بیماری عصبی (افسردگی، اضطراب،...)',
            'بحران مالی/ ورشکستگی',
            'بحران‌های خانوادگی (درگیری، زلزله، دزدی و ...)',
            'مهاجرت',
            'بیماری‌های مقاربتی',
            'بیماری‌های ژنتیک',
            'اعتیاد',
            'موارد دیگر',
          ],
          'cols': ['پدر', 'مادر', 'خواهر/برادر', 'بستگان نزدیک'],
        },
      ),

      // سوالات پایانی 317-321
      PmcQuestion(
        id: 'final_feel',
        text: '۲۹۳. حالا که این دفترچه را تکمیل کرده‌اید چه احساسی دارید؟',
        type: PmcInputType.textarea,
      ),
      PmcQuestion(
        id: 'final_opinion',
        text: '۲۹۴. نظر کلی خود را درباره محورها یا سؤال‌های آن بنویسید.',
        type: PmcInputType.textarea,
      ),
      PmcQuestion(
        id: 'final_help_info',
        text: '۲۹۵. آیا اطلاعاتی وجود دارد که به مشاور کمک کند؟',
        type: PmcInputType.textarea,
      ),
      PmcQuestion(
        id: 'final_point',
        text: '۲۹۶. اگر نقطه‌نظر خاصی درباره پرسشنامه دارید بنویسید.',
        type: PmcInputType.textarea,
      ),
      PmcQuestion(
        id: 'final_ambiguity',
        text: '۲۹۷. اگر در پاسخ‌دهی جایی ابهام داشتید بنویسید.',
        type: PmcInputType.textarea,
      ),

      // ازدواج مجدد (Conditional Section)
      PmcQuestion(
        id: 'remarriage_status',
        text: '۳۰۱. وضعیت ازدواج مجدد',
        type: PmcInputType.radio,
        isRequired: false,
        options: [
          'بیشتر از شش ماه است که طلاق گرفته‌ام',
          'با رضایت همسر اولم، می‌خواهم ازدواج مجدد داشته باشم',
          'کمتر از شش ماه است که طلاق گرفته‌ام',
          'هنوز طلاق قطعی نشده است',
          'بدون رضایت همسر اولم، می‌خواهم ازدواج مجدد داشته باشم',
          'با عدم اطلاع همسر اولم، می‌خواهم ازدواج مجدد داشته باشم',
          'هنوز به طلاق اقدام نکرده‌ام',
        ],
      ),
      PmcQuestion(
        id: 'remarriage_reason',
        text: '۳۰۲. دلیل ازدواج مجدد',
        type: PmcInputType.radio,
        options: [
          'فوت همسر قبلی',
          'طلاق',
          'ناسازگاری',
          'رضایت همسر اول',
          'عدم ارضاء نیاز',
          'حمایت',
          'دلایل دیگر',
        ],
      ),
      PmcQuestion(
        id: 'remarriage_reason_other',
        text: 'توضیح دهید',
        type: PmcInputType.textarea,
        dependsOn: 'remarriage_reason',
        showIfValue: 'دلایل دیگر',
      ),

      PmcQuestion(
        id: 'remarriage_problem',
        text: '۳۰۳. آیا وضعیت ازدواج قبلی باعث مشکلی خواهد شد؟',
        type: PmcInputType.radio,
        options: ['بلی', 'خیر'],
      ),
      PmcQuestion(
        id: 'remarriage_problem_desc',
        text: 'توضیح دهید',
        type: PmcInputType.textarea,
        dependsOn: 'remarriage_problem',
        showIfValue: 'بلی',
      ),

      PmcQuestion(
        id: 'remarriage_children',
        text: '۳۰۴. آیا از ازدواج قبلی فرزند(ان)ی دارید؟',
        type: PmcInputType.radio,
        options: ['بلی', 'خیر'],
      ),
      PmcQuestion(
        id: 'remarriage_children_specs',
        text: 'اطلاعات فرزندان',
        type: PmcInputType.dynamicTable,
        dependsOn: 'remarriage_children',
        showIfValue: 'بلی',
        matrixConfig: {
          'cols': ['جنس', 'سن', 'با چه کسی زندگی می‌کند؟'],
        },
      ),

      PmcQuestion(
        id: 'remarriage_children_trouble',
        text: '۳۰۵. آیا نگهداری از فرزندان باعث اختلاف می‌شود؟',
        type: PmcInputType.radio,
        options: ['بلی', 'خیر'],
      ),
      PmcQuestion(
        id: 'remarriage_children_trouble_desc',
        text: 'توضیح دهید',
        type: PmcInputType.textarea,
        dependsOn: 'remarriage_children_trouble',
        showIfValue: 'بلی',
      ),

      PmcQuestion(
        id: 'remarriage_future_barrier',
        text: '۳۰۶. آیا پیش‌بینی می‌کنید ازدواج قبلی مانعی در ازدواج فعلی شود؟',
        type: PmcInputType.radio,
        options: ['بلی', 'خیر'],
      ),
      PmcQuestion(
        id: 'remarriage_future_barrier_desc',
        text: 'توضیح دهید',
        type: PmcInputType.textarea,
        dependsOn: 'remarriage_future_barrier',
        showIfValue: 'بلی',
      ),

      // موافقت با عبارات ازدواج قبلی 331-337
      ...[
        'هنوز رنج‌های ناشی از مشکلات قبلی را فراموش نکرده‌ام',
        'هنوز ذهنم به خوبی‌های همسر قبل مشغول است',
        'هنوز کشمکش‌های قانونی ادامه دارد',
        'فرزندانی دارم که با توافق مدتی با من و مدتی با او هستند',
        'اگر بهتر عمل می‌کردم زندگی قبلی از هم نمی‌پاشید',
        'جدایی بیش از روابط به علت دخالت دیگران بود',
        'علت شکست را ناسازگاری خودم با او / او با من می‌دانم',
      ].asMap().entries.map(
        (e) => PmcQuestion(
          id: 'remarriage_statement_${e.key + 331}',
          text: '${(e.key + 307).toString().toPersianDigit()}. ${e.value}',
          type: PmcInputType.radio,
          options: ['بلی / موافق', 'خیر / مخالف'],
        ),
      ),

      PmcQuestion(
        id: 'remarriage_divorce_reason',
        text: '۳۱۴. علت متارکه از همسر قبلی چه بود؟',
        type: PmcInputType.textarea,
      ),
      PmcQuestion(
        id: 'remarriage_transfer_problems',
        text:
            '۳۱۵. چه مشکلاتی از زندگی قبلی ممکن است به زندگی جدید انتقال یابد؟',
        type: PmcInputType.textarea,
      ),
      PmcQuestion(
        id: 'final_custom_ambiguity',
        text:
            'اگر در پاسخ دهی جایی به نظر خودتان ابهام داشته و مناسب پاسخ نداده اید (با ذکر صفحه و سؤال) بنویسید:',
        type: PmcInputType.textarea,
        isRequired: false,
      ),
    ],
  ),
];
