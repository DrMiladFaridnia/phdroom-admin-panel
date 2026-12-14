// test/sidebar_scope_group_test.dart
//
// قرارداد شکل پاسخ `/menus/customer-sidebar/` با مدل کلاینت.
//
// باگ: سرور گروه متقاضی را `type: "global"` می‌فرستاد و شل برای همین نوع،
// کارت ثابتِ «موسسه جانا گستر» (لوگوی hatef + عنوان مدیریت کل) را رسم می‌کرد؛
// متقاضیِ منطقهٔ «جانا» خودش را در مجموعهٔ گستر می‌دید. حالا سرور دامنهٔ
// واقعی را می‌فرستد (`region`/`center`) و کارت هدر همان نام و لوگو را می‌گیرد.

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';

Map<String, dynamic> _node(String title, String url) => {
  'obj': {
    'id': 1,
    'title': title,
    'url': url,
    'icon': 'bi bi-house',
    'order': 1,
    'parent': null,
  },
  'children': <dynamic>[],
  'allowed': true,
  'center_id': -1,
  'region_id': 29,
};

void main() {
  test('گروه region: نام و لوگوی موسسه، آیتم‌ها از admin_menu', () {
    final group = SidebarGroup.fromJson({
      'type': 'region',
      'name': 'جانا',
      'logo': '/media/center/logo/26/10/logo--568b20e6.png',
      'region_id': 29,
      'center_id': -1,
      'menu': [_node('داشبورد', '/dashboard')],
      'admin_menu': [_node('داشبورد', '/dashboard')],
    });

    expect(group.isRegion, isTrue);
    expect(group.isGlobal, isFalse);
    expect(group.name, 'جانا');
    expect(group.logo, contains('logo--568b20e6.png'));
    // رندرکنندهٔ سایدبار برای region از adminMenu می‌خواند:
    expect(group.adminMenu, isNotNull);
    expect(group.adminMenu!.single.title, 'داشبورد');
    // و تست‌های سمت سرور از menu می‌خوانند؛ هر دو پر است.
    expect(group.menu, isNotNull);
  });

  test('گروه center: کارت مرکز از نام و لوگوی خودِ مرکز', () {
    final group = SidebarGroup.fromJson({
      'type': 'center',
      'center': {'id': 7, 'name': 'مرکز هفت', 'logo_url': '/media/c.png'},
      'center_id': 7,
      'menu': [_node('داشبورد', '/dashboard')],
    });

    expect(group.isCenter, isTrue);
    expect(group.center!['name'], 'مرکز هفت');
    expect(group.menu, isNotNull);
  });

  test('بی‌دامنه: type=global دست‌نخورده می‌ماند (تنها حالت کارت گستر)', () {
    final group = SidebarGroup.fromJson({
      'type': 'global',
      'name': 'منوهای کاستومر',
      'menu': [_node('داشبورد', '/dashboard')],
    });

    expect(group.isGlobal, isTrue);
    expect(group.name, 'منوهای کاستومر');
  });
}
