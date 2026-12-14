// lib/app/widgets/sidebar/_sidebar_item_model.dart

part of '_sidebar.dart';

class SidebarItemModel {
  final String name;
  final String iconPath;
  final SidebarItemType sidebarItemType;
  final List<SidebarSubmenuModel>? submenus;
  final String? navigationPath;
  final bool isPage;

  SidebarItemModel({
    required this.name,
    required this.iconPath,
    this.sidebarItemType = SidebarItemType.tile,
    this.submenus,
    this.navigationPath,
    this.isPage = false,
  }) : assert(
         sidebarItemType != SidebarItemType.submenu ||
             (submenus != null && submenus.isNotEmpty),
         'Sub menus cannot be null or empty if the item type is submenu',
       );
}

class SidebarSubmenuModel {
  final String name;
  final String? navigationPath;
  final bool isPage;

  SidebarSubmenuModel({
    required this.name,
    this.navigationPath,
    this.isPage = false,
  });
}

class GroupedMenuModel {
  final String name;
  final List<SidebarItemModel> menus;

  GroupedMenuModel({required this.name, required this.menus});
}

enum SidebarItemType { tile, submenu }

List<SidebarItemModel> get _topMenus {
  return <SidebarItemModel>[
    SidebarItemModel(
      name: 'داشبورد',
      iconPath: 'assets/images/sidebar_icons/home-dash-star.svg',
      navigationPath: '/dashboard',
      sidebarItemType: SidebarItemType.submenu,
      submenus: [
        SidebarSubmenuModel(
          name: 'مدیریت فروشگاه',
          navigationPath: 'ecommerce-admin',
        ),
      ],
    ),
  ];
}

List<GroupedMenuModel> get _groupedMenus {
  return <GroupedMenuModel>[
    // ==================== Application Group ====================
    GroupedMenuModel(
      name: 'اپلیکیشن',
      menus: [
        SidebarItemModel(
          name: 'منوها',
          iconPath: 'assets/images/sidebar_icons/menu-book.svg',
          sidebarItemType: SidebarItemType.submenu,
          navigationPath: '/menus',
          submenus: [
            SidebarSubmenuModel(name: 'لیست منوها', navigationPath: 'list'),
          ],
        ),
        SidebarItemModel(
          name: 'کاربران',
          iconPath: 'assets/images/sidebar_icons/users-group.svg',
          sidebarItemType: SidebarItemType.submenu,
          navigationPath: '/users',
          submenus: [
            SidebarSubmenuModel(
              name: 'لیست کاربران',
              navigationPath: "user-list",
            ),
            SidebarSubmenuModel(
              name: 'کاربران (گرید)',
              navigationPath: "user-grid",
            ),
          ],
        ),
      ],
    ),

    // ==================== Cloud Group ====================
    GroupedMenuModel(
      name: 'ابر',
      menus: [
        SidebarItemModel(
          name: 'موسسه‌ها',
          iconPath: 'assets/images/sidebar_icons/cloud.svg',
          sidebarItemType: SidebarItemType.submenu,
          navigationPath: '/cloud',
          submenus: [
            SidebarSubmenuModel(name: 'لیست موسسه‌ها', navigationPath: 'regions'),
            SidebarSubmenuModel(name: 'لیست مراکز', navigationPath: 'centers'),
          ],
        ),
      ],
    ),

    // ==================== Tables & Forms Group ====================
    GroupedMenuModel(
      name: 'جداول و فرم‌ها',
      menus: [
        SidebarItemModel(
          name: 'جداول',
          iconPath: 'assets/images/sidebar_icons/clipboard-text.svg',
          sidebarItemType: SidebarItemType.submenu,
          navigationPath: '/tables',
          submenus: [
            SidebarSubmenuModel(
              name: 'جدول ساده',
              navigationPath: "basic-table",
            ),
            SidebarSubmenuModel(
              name: 'جدول داده',
              navigationPath: "data-table",
            ),
          ],
        ),
        SidebarItemModel(
          name: 'فرم‌ها',
          iconPath: 'assets/images/sidebar_icons/note-list.svg',
          sidebarItemType: SidebarItemType.submenu,
          navigationPath: '/forms',
          submenus: [
            SidebarSubmenuModel(
              name: 'فرم‌های ساده',
              navigationPath: 'basic-forms',
            ),
            SidebarSubmenuModel(
              name: 'انتخاب فرم',
              navigationPath: 'form-select',
            ),
            SidebarSubmenuModel(
              name: 'اعتبارسنجی',
              navigationPath: 'form-validation',
            ),
            SidebarSubmenuModel(
              name: 'همسان‌گزینی',
              navigationPath: 'matchmaking-wizard',
            ),
          ],
        ),
      ],
    ),

    // ==================== Pages Group ====================
    GroupedMenuModel(
      name: 'صفحات',
      menus: [
        SidebarItemModel(
          name: 'احراز هویت',
          iconPath: 'assets/images/sidebar_icons/note-list.svg',
          sidebarItemType: SidebarItemType.submenu,
          navigationPath: '/authentication',
          submenus: [
            SidebarSubmenuModel(
              name: 'ثبت‌نام',
              navigationPath: 'signup',
              isPage: true,
            ),
            SidebarSubmenuModel(
              name: 'ورود',
              navigationPath: 'signin',
              isPage: true,
            ),
          ],
        ),
      ],
    ),
  ];
}
