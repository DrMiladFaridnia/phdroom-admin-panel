class RegionModel {
  final int id;
  final String name;
  final String imagePath;
  final String managerName;
  final String managerPhone;

  const RegionModel({
    required this.id,
    required this.name,
    required this.imagePath,
    required this.managerName,
    required this.managerPhone,
  });
}

class CenterModel {
  final int id;
  final String name;
  final String address;
  final String phone;
  final String logo;
  final String category;
  final String region;
  final bool isActive;
  final String? description;
  final String managerName;
  final String managerPhone;

  const CenterModel({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.logo,
    required this.category,
    required this.region,
    this.isActive = true,
    this.description,
    required this.managerName,
    required this.managerPhone,
  });
}

// lib/app/pages/regions/demo_data/demo_regions.dart

class AllRegions {
  static List<RegionModel> allRegions = [
    const RegionModel(
      id: 1,
      name: 'همه موسسه‌ها',
      imagePath:
          'assets/images/static_images/product_images/product_image_24.png',
      managerName: 'مدیر کل',
      managerPhone: '۰۲۱-۱۲۳۴۵۶۷۸',
    ),
    const RegionModel(
      id: 2,
      name: 'تهران',
      imagePath:
          'assets/images/static_images/product_images/product_image_08.png',
      managerName: 'علی محمدی',
      managerPhone: '۰۲۱-۱۲۳۴۵۶۷۹',
    ),
    const RegionModel(
      id: 3,
      name: 'اصفهان',
      imagePath:
          'assets/images/static_images/product_images/product_image_21.png',
      managerName: 'رضا کریمی',
      managerPhone: '۰۳۱-۱۲۳۴۵۶۷۸',
    ),
    const RegionModel(
      id: 4,
      name: 'شیراز',
      imagePath:
          'assets/images/static_images/product_images/product_image_16.png',
      managerName: 'سارا حسینی',
      managerPhone: '۰۷۱-۱۲۳۴۵۶۷۸',
    ),
    const RegionModel(
      id: 5,
      name: 'مشهد',
      imagePath:
          'assets/images/static_images/product_images/product_image_17.png',
      managerName: 'مهدی احمدی',
      managerPhone: '۰۵۱-۱۲۳۴۵۶۷۸',
    ),
    const RegionModel(
      id: 6,
      name: 'تبریز',
      imagePath:
          'assets/images/static_images/product_images/product_image_19.png',
      managerName: 'نرگس رضایی',
      managerPhone: '۰۴۱-۱۲۳۴۵۶۷۸',
    ),
    const RegionModel(
      id: 7,
      name: 'کرج',
      imagePath:
          'assets/images/static_images/product_images/product_image_22.png',
      managerName: 'حسین مرادی',
      managerPhone: '۰۲۶-۱۲۳۴۵۶۷۸',
    ),
  ];
}

class AllCenters {
  static List<CenterModel> allCenters = [
    // تهران - ۳ مرکز
    const CenterModel(
      id: 1,
      name: 'مرکز خدماتی تهران',
      address: 'تهران، خیابان ولیعصر، پلاک ۱۲۳',
      phone: '۰۲۱-۱۲۳۴۵۶۷۸',
      logo: 'assets/images/static_images/product_images/product_image_02.png',
      category: 'خدماتی',
      region: 'تهران',
      isActive: true,
      description:
          'مرکز خدماتی با بیش از ۱۰ سال سابقه درخشان در زمینه ارائه خدمات به کسب‌وکارها',
      managerName: 'علی محمدی',
      managerPhone: '۰۹۱۲-۱۲۳-۴۵۶۷',
    ),
    const CenterModel(
      id: 2,
      name: 'مرکز ورزشی تهران',
      address: 'تهران، خیابان انقلاب، پلاک ۴۵۶',
      phone: '۰۲۱-۱۲۳۴۵۶۷۹',
      logo: 'assets/images/static_images/product_images/product_image_25.png',
      category: 'ورزشی',
      region: 'تهران',
      isActive: true,
      description: 'مجتمع ورزشی با امکانات کامل و سالن‌های مجهز',
      managerName: 'محمد رضایی',
      managerPhone: '۰۹۱۲-۱۲۳-۴۵۶۸',
    ),
    const CenterModel(
      id: 3,
      name: 'مرکز فناوری تهران',
      address: 'تهران، خیابان ولیعصر، پلاک ۷۸۹',
      phone: '۰۲۱-۱۲۳۴۵۶۸۰',
      logo: 'assets/images/static_images/product_images/product_image_26.png',
      category: 'فناوری',
      region: 'تهران',
      isActive: false,
      description: 'مرکز فناوری اطلاعات و ارتباطات با تیم حرفه‌ای',
      managerName: 'سارا حسینی',
      managerPhone: '۰۹۱۲-۱۲۳-۴۵۶۹',
    ),

    // اصفهان - ۳ مرکز
    const CenterModel(
      id: 4,
      name: 'مرکز تولیدی اصفهان',
      address: 'اصفهان، خیابان چهارباغ، پلاک ۱۲۳',
      phone: '۰۳۱-۱۲۳۴۵۶۷۸',
      logo: 'assets/images/static_images/product_images/product_image_27.png',
      category: 'تولیدی',
      region: 'اصفهان',
      isActive: true,
      description: 'واحد تولیدی با خطوط تولید پیشرفته',
      managerName: 'رضا کریمی',
      managerPhone: '۰۹۱۳-۲۳۴-۵۶۷۸',
    ),
    const CenterModel(
      id: 5,
      name: 'مرکز علمی اصفهان',
      address: 'اصفهان، خیابان جی، پلاک ۴۵۶',
      phone: '۰۳۱-۱۲۳۴۵۶۷۹',
      logo: 'assets/images/static_images/product_images/product_image_28.png',
      category: 'علمی',
      region: 'اصفهان',
      isActive: true,
      description: 'مرکز تحقیقاتی و علمی با همکاری دانشگاه‌ها',
      managerName: 'مریم زمانی',
      managerPhone: '۰۹۱۳-۲۳۴-۵۶۷۹',
    ),
    const CenterModel(
      id: 6,
      name: 'مرکز هنری اصفهان',
      address: 'اصفهان، خیابان چهارباغ، پلاک ۷۸۹',
      phone: '۰۳۱-۱۲۳۴۵۶۸۰',
      logo: 'assets/images/static_images/product_images/product_image_29.png',
      category: 'هنری',
      region: 'اصفهان',
      isActive: true,
      description: 'گالری هنری و مرکز آموزش هنرهای تجسمی',
      managerName: 'احمد نوری',
      managerPhone: '۰۹۱۳-۲۳۴-۵۶۸۰',
    ),

    // شیراز - ۲ مرکز
    const CenterModel(
      id: 7,
      name: 'مرکز آموزشی شیراز',
      address: 'شیراز، خیابان زند، پلاک ۱۲۳',
      phone: '۰۷۱-۱۲۳۴۵۶۷۸',
      logo: 'assets/images/static_images/product_images/product_image_30.png',
      category: 'آموزشی',
      region: 'شیراز',
      isActive: true,
      description: 'موسسه آموزشی با کادر مجرب و دوره‌های متنوع',
      managerName: 'زهرا موسوی',
      managerPhone: '۰۹۱۷-۳۴۵-۶۷۸۹',
    ),
    const CenterModel(
      id: 8,
      name: 'مرکز مالی شیراز',
      address: 'شیراز، خیابان سعدی، پلاک ۴۵۶',
      phone: '۰۷۱-۱۲۳۴۵۶۷۹',
      logo: 'assets/images/static_images/product_images/product_image_31.png',
      category: 'مالی',
      region: 'شیراز',
      isActive: true,
      description: 'ارائه خدمات مالی و مشاوره سرمایه‌گذاری',
      managerName: 'کیوان صادقی',
      managerPhone: '۰۹۱۷-۳۴۵-۶۷۹۰',
    ),

    // مشهد - ۳ مرکز
    const CenterModel(
      id: 9,
      name: 'مرکز درمانی مشهد',
      address: 'مشهد، خیابان امام رضا، پلاک ۱۲۳',
      phone: '۰۵۱-۱۲۳۴۵۶۷۸',
      logo: 'assets/images/static_images/product_images/product_image_32.png',
      category: 'درمانی',
      region: 'مشهد',
      isActive: true,
      description: 'مجموعه درمانی با پزشکان متخصص و تجهیزات مدرن',
      managerName: 'دکتر حسن کریمی',
      managerPhone: '۰۹۱۵-۴۵۶-۷۸۹۰',
    ),
    const CenterModel(
      id: 10,
      name: 'مرکز لجستیک مشهد',
      address: 'مشهد، خیابان احمدآباد، پلاک ۴۵۶',
      phone: '۰۵۱-۱۲۳۴۵۶۷۹',
      logo: 'assets/images/static_images/product_images/product_image_33.png',
      category: 'لجستیک',
      region: 'مشهد',
      isActive: true,
      description: 'مرکز توزیع و لجستیک با ناوگان حمل و نقل مدرن',
      managerName: 'محمد عباسی',
      managerPhone: '۰۹۱۵-۴۵۶-۷۸۹۱',
    ),
    const CenterModel(
      id: 11,
      name: 'مرکز گردشگری مشهد',
      address: 'مشهد، خیابان امام رضا، پلاک ۷۸۹',
      phone: '۰۵۱-۱۲۳۴۵۶۸۰',
      logo: 'assets/images/static_images/product_images/product_image_34.png',
      category: 'گردشگری',
      region: 'مشهد',
      isActive: false,
      description: 'خدمات گردشگری و اقامتی برای زائران و مسافران',
      managerName: 'علیرضا جعفری',
      managerPhone: '۰۹۱۵-۴۵۶-۷۸۹۲',
    ),

    // تبریز - ۲ مرکز
    const CenterModel(
      id: 12,
      name: 'مرکز فنی تبریز',
      address: 'تبریز، خیابان ولیعصر، پلاک ۱۲۳',
      phone: '۰۴۱-۱۲۳۴۵۶۷۸',
      logo: 'assets/images/static_images/product_images/product_image_35.png',
      category: 'فنی',
      region: 'تبریز',
      isActive: true,
      description: 'مرکز آموزش فنی و حرفه‌ای با کارگاه‌های مجهز',
      managerName: 'یوسف تقوی',
      managerPhone: '۰۹۱۴-۵۶۷-۸۹۰۱',
    ),
    const CenterModel(
      id: 13,
      name: 'مرکز صنعتی تبریز',
      address: 'تبریز، خیابان ۲۲ بهمن، پلاک ۴۵۶',
      phone: '۰۴۱-۱۲۳۴۵۶۷۹',
      logo: 'assets/images/static_images/product_images/product_image_23.jpeg',
      category: 'صنعتی',
      region: 'تبریز',
      isActive: true,
      description: 'واحد صنعتی تولید قطعات خودرو',
      managerName: 'بهرام سلیمانی',
      managerPhone: '۰۹۱۴-۵۶۷-۸۹۰۲',
    ),

    // کرج - ۲ مرکز
    const CenterModel(
      id: 14,
      name: 'مرکز خدماتی کرج',
      address: 'کرج، خیابان ولیعصر، پلاک ۱۲۳',
      phone: '۰۲۶-۱۲۳۴۵۶۷۸',
      logo: 'assets/images/static_images/product_images/product_image_18.jpeg',
      category: 'خدماتی',
      region: 'کرج',
      isActive: true,
      description: 'ارائه خدمات عمومی و اداری به کسب‌وکارها',
      managerName: 'مهدی احمدی',
      managerPhone: '۰۹۱۲-۶۷۸-۹۰۱۲',
    ),
    const CenterModel(
      id: 15,
      name: 'مرکز کشاورزی کرج',
      address: 'کرج، خیابان بهشتی، پلاک ۴۵۶',
      phone: '۰۲۶-۱۲۳۴۵۶۷۹',
      logo: 'assets/images/static_images/product_images/product_image_19.png',
      category: 'کشاورزی',
      region: 'کرج',
      isActive: true,
      description: 'مرکز تحقیقات و آموزش کشاورزی مدرن',
      managerName: 'ناصر فلاح',
      managerPhone: '۰۹۱۲-۶۷۸-۹۰۱۳',
    ),
  ];
}
