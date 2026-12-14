// lib/app/pages/dashboard/ecommerce_admin_dashboard/components/story_controller.dart

import 'package:flutter/material.dart';

class StoryController extends ChangeNotifier {
  int _currentStoryIndex = 0;
  int _currentBannerIndex = 0;
  bool _isExpanded = true;

  int get currentStoryIndex => _currentStoryIndex;
  int get currentBannerIndex => _currentBannerIndex;
  bool get isExpanded => _isExpanded;

  final List<StoryItemModel> stories = [
    StoryItemModel(
      id: '1',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_09.jpeg',
      name: 'جنی ویلسون',
      isViewed: false,
      hasLive: true,
    ),
    StoryItemModel(
      id: '2',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_10.jpeg',
      name: 'دیان راسل',
      isViewed: false,
      hasLive: false,
    ),
    StoryItemModel(
      id: '3',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_11.jpeg',
      name: 'وید وارن',
      isViewed: true,
      hasLive: false,
    ),
    StoryItemModel(
      id: '4',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_12.jpeg',
      name: 'دارل استوارد',
      isViewed: false,
      hasLive: false,
    ),
    StoryItemModel(
      id: '5',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_13.jpeg',
      name: 'بسی کوپر',
      isViewed: true,
      hasLive: true,
    ),
    StoryItemModel(
      id: '6',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_09.jpeg',
      name: 'لسلی الکساندر',
      isViewed: false,
      hasLive: false,
    ),
    StoryItemModel(
      id: '7',
      imagePath:
          'assets/images/static_images/avatars/person_images/person_image_10.jpeg',
      name: 'رالف ادواردز',
      isViewed: false,
      hasLive: false,
    ),
  ];

  final List<BannerModel> banners = [
    BannerModel(
      id: '1',
      title: 'تخفیف تابستانه',
      subtitle: 'فصل جدید، قیمت‌های جدید',
      description: 'تا ۵۰٪ تخفیف برای محصولات منتخب با کد تخفیف SUMMER50',
      image: 'assets/images/static_images/product_images/product_image_05.png',
      buttonTitle: 'خرید کنید',
      action: 'shop',
    ),
    BannerModel(
      id: '2',
      title: 'مجموعه جدید',
      subtitle: 'ترندهای بهار و تابستان',
      description: 'جدیدترین مدل‌ها و محصولات با کیفیت عالی',
      image: 'assets/images/static_images/product_images/product_image_06.png',
      buttonTitle: 'مشاهده',
      action: 'view',
    ),
    BannerModel(
      id: '3',
      title: 'ارسال رایگان',
      subtitle: 'بدون هزینه اضافی',
      description: 'برای سفارش‌های بالای ۵۰ دلار ارسال رایگان است',
      image: 'assets/images/static_images/product_images/product_image_07.png',
      buttonTitle: 'اطلاعات بیشتر',
      action: 'learn',
    ),
  ];

  void selectStory(int index) {
    if (_currentStoryIndex != index) {
      _currentStoryIndex = index;
      _currentBannerIndex = index % banners.length;
      notifyListeners();
    }
  }

  void selectBanner(int index) {
    if (_currentBannerIndex != index) {
      _currentBannerIndex = index;
      _currentStoryIndex = index % stories.length;
      notifyListeners();
    }
  }

  void toggleExpand() {
    _isExpanded = !_isExpanded;
    notifyListeners();
  }

  void nextStory() {
    _currentStoryIndex = (_currentStoryIndex + 1) % stories.length;
    _currentBannerIndex = _currentStoryIndex % banners.length;
    notifyListeners();
  }
}

class StoryItemModel {
  final String id;
  final String imagePath;
  final String name;
  final bool isViewed;
  final bool hasLive;

  const StoryItemModel({
    required this.id,
    required this.imagePath,
    required this.name,
    this.isViewed = false,
    this.hasLive = false,
  });
}

class BannerModel {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final String image;
  final String buttonTitle;
  final String action;

  const BannerModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.image,
    required this.buttonTitle,
    required this.action,
  });
}
