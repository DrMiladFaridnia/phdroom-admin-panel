// lib/app/pages/personality_tests/cattell_interpretations.dart

class FactorInterpretation {
  final String low;
  final String high;
  final String description;

  FactorInterpretation({
    required this.low,
    required this.high,
    required this.description,
  });
}

final Map<String, FactorInterpretation> cattellInterpretations = {
  "A": FactorInterpretation(
    description:
        "مردم‌آمیزی (Warmth): میزان تمایل فرد به برقراری ارتباط با دیگران و صمیمیت.",
    low: "سرد، غیرصمیمی، کناره‌گیر و نقاد.",
    high: "خون‌گرم، صمیمی، مردم‌آمیز و مشارکت‌جو.",
  ),
  "B": FactorInterpretation(
    description: "استدلال (Reasoning): توانایی ذهنی و تفکر انتزاعی.",
    low: "دارای تفکر عینی، هوش متبلور پایین‌تر.",
    high: "دارای تفکر انتزاعی، هوش سیال بالاتر، یادگیری سریع.",
  ),
  "C": FactorInterpretation(
    description:
        "پایداری هیجانی (Emotional Stability): توانایی مدیریت استرس و ثبات خلقی.",
    low: "تاثیرپذیر از احساسات، ناپایدار، زودرنج.",
    high: "پایدار، آرام، واقع‌بین و دارای قدرت مدیریت هیجان.",
  ),
  "E": FactorInterpretation(
    description: "سلطه‌گری (Dominance): میزان تمایل به اعمال نفوذ بر دیگران.",
    low: "متواضع، مطیع، سازش‌کار و صلح‌جو.",
    high: "سلطه‌گر، قاطع، مستقل و خودرای.",
  ),
  "F": FactorInterpretation(
    description: "سرزندگی (Liveliness): سطح انرژی و شور و شوق در زندگی.",
    low: "جدی، هوشیار، ساکت و محتاط.",
    high: "پرشور، شاد، خودانگیخته و معاشرتی.",
  ),
  "G": FactorInterpretation(
    description:
        "باوجدان بودن (Rule-Consciousness): میزان پایبندی به قوانین و اصول اخلاقی.",
    low: "مصلحت‌گرا، بی‌تفاوت به قوانین، راحت‌طلب.",
    high: "قانون‌مدار، کمال‌گرا، باوجدان و وظیفه‌شناس.",
  ),
  "H": FactorInterpretation(
    description:
        "جسارت اجتماعی (Social Boldness): توانایی مواجهه با موقعیت‌های اجتماعی پرخطر.",
    low: "خجالتی، حساس به تهدید، ترسو.",
    high: "ماجراجو، جسور، نترس و اجتماعی.",
  ),
  "I": FactorInterpretation(
    description: "حساسیت (Sensitivity): میزان ظرافت طبع و تاثیرپذیری عاطفی.",
    low: "سخت‌گیر، واقع‌بین، متکی به خود.",
    high: "حساس، متکی به دیگران، ظریف‌طبع و خیال‌پرداز.",
  ),
  "L": FactorInterpretation(
    description: "شکاکیت (Vigilance): میزان اعتماد یا بدبینی به دیگران.",
    low: "خوش‌بین، پذیرنده، زودباور.",
    high: "شکاک، بدگمان، دیرباور و مراقب.",
  ),
  "M": FactorInterpretation(
    description:
        "خیال‌پردازی (Abstractedness): میزان توجه به دنیای درونی یا بیرونی.",
    low: "عمل‌گرا، واقع‌بین، متمرکز بر مسائل عینی.",
    high: "خیال‌پرداز، غرق در افکار، بی‌توجه به مسائل روزمره.",
  ),
  "N": FactorInterpretation(
    description:
        "محافظه‌کاری (Privateness): میزان تمایل به فاش کردن اسرار شخصی.",
    low: "بی‌تکلف، صریح، گشاده‌رو.",
    high: "بسته، دیپلماتیک، حسابگر و تودار.",
  ),
  "O": FactorInterpretation(
    description: "نگرانی (Apprehension): میزان تمایل به تجربه اضطراب و گناه.",
    low: "مطمئن به خود، آرام، بی‌خیال.",
    high: "نگران، مضطرب، خودسرزنش‌گر و حساس.",
  ),
  "Q1": FactorInterpretation(
    description:
        "تجربه‌گرایی (Openness to Change): تمایل به نوآوری در مقابل سنت‌گرایی.",
    low: "سنت‌گرا، مخالف تغییر، محافظه‌کار.",
    high: "نوگرا، تحلیل‌گر، پذیرا و منتقد.",
  ),
  "Q2": FactorInterpretation(
    description: "خودکفایی (Self-Reliance): تمایل به کار مستقل یا گروهی.",
    low: "وابسته به گروه، پیرو، اجتماعی.",
    high: "خودکفا، مستقل، متکی به خود.",
  ),
  "Q3": FactorInterpretation(
    description: "کمال‌گرایی (Perfectionism): میزان کنترل بر خود و نظم.",
    low: "بی‌نظم، انعطاف‌پذیر بیش از حد، لاابالی.",
    high: "منضبط، کمال‌گرا، دارای اراده قوی.",
  ),
  "Q4": FactorInterpretation(
    description: "تنش (Tension): میزان برانگیختگی و فشار درونی.",
    low: "آرام، خونسرد، صبور.",
    high: "تنش‌زا، بی‌قرار، برانگیخته و عصبی.",
  ),
};

final Map<String, String> secondaryDescriptions = {
  "EXVIA": "برون‌گرایی: میزان تمایل به دنیای بیرون و تعاملات اجتماعی.",
  "ANXIETY": "اضطراب: سطح کلی فشار روانی و عدم آرامش فرد.",
  "CORTERIA": "انعطاف‌پذیری ذهنی: توانایی سازگاری با محیط و پویایی فکری.",
  "INDEPENDENCE": "استقلال: میزان تمایل به خودمختاری و اتخاذ تصمیمات شخصی.",
  "DISCREETNESS": "کنترل و خویشتن‌داری: قدرت مهار تکانه‌ها و رفتارهای نسنجیده.",
  "SUBJECTIVITY":
      "ذهنی‌گرایی: میزان تکیه بر تجربیات درونی در مقابل واقعیات بیرونی.",
  "INTELLIGENCE": "هوش کلی: ظرفیت عمومی برای یادگیری و حل مسئله.",
  "GOOD_UPBRINGING":
      "سازگاری (تربیت خوب): میزان انطباق با هنجارهای اجتماعی و تربیتی.",
};
