// Taban (center_id=46) consolidated sidebar — nested IA matching Bahar Neko.
// Hatef / دل‌آرام (43) and بهار نکو (region=0) must never use this filter.

import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/authentication/pages/staff_login_routing.dart'
    show kTabanCenterId, kTabanRegionId;

export 'package:smart_admin_app/shared/authentication/pages/staff_login_routing.dart'
    show kTabanCenterId, kTabanRegionId;

class _TabanLeaf {
  const _TabanLeaf(this.title, this.url, this.icon);
  final String title;
  final String url;
  final String icon;
}

class _TabanEntry {
  const _TabanEntry.leaf(this.leaf) : groupTitle = null, groupIcon = null, children = null;
  const _TabanEntry.group(this.groupTitle, this.groupIcon, this.children) : leaf = null;

  final _TabanLeaf? leaf;
  final String? groupTitle;
  final String? groupIcon;
  final List<_TabanLeaf>? children;
}

const List<_TabanEntry> _kTabanNav = <_TabanEntry>[
  _TabanEntry.leaf(_TabanLeaf(
    'داشبورد و گزارش‌ها',
    '/reporting/indicators',
    'bi bi-speedometer2',
  )),
  _TabanEntry.leaf(_TabanLeaf(
    'تقویم، منابع و کارگاه‌ها',
    '/calendar-scheduling',
    'bi bi-calendar3',
  )),
  _TabanEntry.leaf(_TabanLeaf(
    'میز پذیرش',
    '/desk/reception',
    'bi bi-person-workspace',
  )),
  _TabanEntry.leaf(_TabanLeaf(
    'مراجعان و پرونده‌ها',
    '/profiles/clients',
    'bi bi-folder2-open',
  )),
  _TabanEntry.leaf(_TabanLeaf(
    'فرم‌ساز',
    '/form-builder/manage',
    'bi bi-ui-checks-grid',
  )),
  _TabanEntry.group(
    'ارتباطات و پشتیبانی',
    'bi bi-headset',
    <_TabanLeaf>[
      _TabanLeaf('پشتیبانی', '/support/admin', 'bi bi-life-preserver'),
      _TabanLeaf('چت و پیام‌رسانی', '/messaging/admin', 'bi bi-chat-dots'),
    ],
  ),
  _TabanEntry.leaf(_TabanLeaf(
    'مدیریت مالی و تسویه',
    '/accounting/settlements',
    'bi bi-cash-stack',
  )),
  _TabanEntry.leaf(_TabanLeaf(
    'کدهای تخفیف',
    '/discounts/admin',
    'bi bi-ticket-perforated',
  )),
  _TabanEntry.group(
    'اشتراک‌ها و پلن‌ها',
    'bi bi-card-checklist',
    <_TabanLeaf>[
      _TabanLeaf(
        'پلن‌های مراجع',
        '/client-subscriptions/plans',
        'bi bi-card-checklist',
      ),
    ],
  ),
  _TabanEntry.leaf(_TabanLeaf(
    'مدیریت مرکز',
    '/centers/manage',
    'bi bi-building',
  )),
  _TabanEntry.group(
    'هوش مصنوعی',
    'bi bi-cpu',
    <_TabanLeaf>[
      _TabanLeaf('پیکربندی', '/ai-gateway/config', 'bi bi-sliders2'),
      _TabanLeaf(
        'صف تأیید پیش‌نویس',
        '/ai-gateway/drafts',
        'bi bi-check2-square',
      ),
      _TabanLeaf(
        'تاریخچه تماس‌ها',
        '/ai-gateway/logs',
        'bi bi-clock-history',
      ),
    ],
  ),
  _TabanEntry.group(
    'مدیریت کاربران و دسترسی‌ها',
    'bi bi-shield-check',
    <_TabanLeaf>[
      _TabanLeaf('کاربران', '/accounts/users', 'bi bi-people'),
      _TabanLeaf('نقش‌ها و نگاشت نقش', '/access/roles', 'bi bi-person-gear'),
      _TabanLeaf(
        'رویدادهای امنیتی',
        '/access/security-events',
        'bi bi-shield-lock',
      ),
    ],
  ),
];

/// Titles that must never appear outside Taban (leakage into بهار نکو / دل‌آرام).
const Set<String> kTabanDedicatedTitles = <String>{
  'داشبورد و گزارش‌ها',
  'تقویم، منابع و کارگاه‌ها',
  'میز پذیرش',
  'مراجعان و پرونده‌ها',
  'فرم‌ساز',
  'پشتیبانی',
  'چت و پیام‌رسانی',
  'مدیریت مالی و تسویه',
  'مالی، تسویه و سازمان‌ها',
  'اشتراک‌ها و پلن‌ها',
  'پلن‌های مراجع',
  'کدهای تخفیف',
  'پلن‌ها',
  'مشترکین',
  'سازمان‌ها و کدهای تخفیف',
  'گزارش اشتراک',
  'مدیریت مرکز',
  'پیکربندی',
  'صف تأیید پیش‌نویس',
  'تاریخچه تماس‌ها',
  'پیکربندی هوش مصنوعی',
  'کاربران',
  'نقش‌ها و نگاشت نقش',
  'رویدادهای امنیتی',
  'کاربران و سطوح دسترسی',
  'ارتباطات و پشتیبانی',
  'هوش مصنوعی',
  'مدیریت کاربران و دسترسی‌ها',
  'ارتباطات',
  'عملیات روزانه',
  'مالی و مدیریت',
};

bool isTabanCenter(int? centerId) => centerId == kTabanCenterId;

String _normUrl(String url) {
  var u = url.trim();
  if (u.isEmpty || u == '#') return '#';
  final q = u.indexOf('?');
  final path = (q == -1 ? u : u.substring(0, q)).replaceAll(RegExp(r'/+$'), '');
  if (q == -1) return path.isEmpty ? '/' : path;
  return '${path.isEmpty ? '/' : path}?${u.substring(q + 1)}';
}

void _collectNodes(List<SidebarNode>? nodes, List<SidebarNode> out) {
  if (nodes == null) return;
  for (final n in nodes) {
    out.add(n);
    _collectNodes(n.children, out);
  }
}

SidebarNode? _pickLeaf(
  List<SidebarNode> flat,
  Map<String, List<SidebarNode>> byTitle,
  _TabanLeaf want,
) {
  var candidates = List<SidebarNode>.from(byTitle[want.title] ?? const []);
  if (candidates.isEmpty) {
    final norm = _normUrl(want.url);
    candidates = flat.where((n) => _normUrl(n.url) == norm).toList();
  }
  if (candidates.isEmpty) {
    final wantPath = _normUrl(want.url).split('?').first;
    candidates = flat
        .where((n) => _normUrl(n.url).split('?').first == wantPath)
        .toList();
  }
  if (candidates.isEmpty) return null;
  candidates.sort((a, b) {
    final as = _score(a, want.url);
    final bs = _score(b, want.url);
    return bs.compareTo(as);
  });
  return candidates.first;
}

SidebarNode _asLeaf(
  SidebarNode best,
  _TabanLeaf want, {
  required int order,
  required int centerId,
  required int regionId,
}) {
  return SidebarNode(
    obj: <String, dynamic>{
      ...best.obj,
      'title': want.title,
      'url': want.url,
      'icon': want.icon,
      'parent': null,
      'order': order,
    },
    children: const [],
    allowed: best.allowed,
    centerId: centerId,
    regionId: regionId,
    iconData: SidebarNode.iconFor(want.icon) ?? best.iconData,
  );
}

/// Keep only the Taban center group and project its tree to the nested IA.
SidebarMenuResponse scopeTabanSidebar(SidebarMenuResponse raw) {
  if (!isTabanCenter(raw.currentCenterId) &&
      !raw.menus.any(
        (g) =>
            g.isCenter &&
            (g.centerId == kTabanCenterId ||
                (g.center?['id'] as num?)?.toInt() == kTabanCenterId),
      )) {
    return raw;
  }

  SidebarGroup? centerGroup;
  for (final g in raw.menus) {
    final cid = g.centerId ?? (g.center?['id'] as num?)?.toInt();
    if (g.isCenter && cid == kTabanCenterId) {
      centerGroup = g;
      break;
    }
  }
  if (centerGroup == null) {
    for (final g in raw.menus) {
      if (g.isCenter) {
        centerGroup = g;
        break;
      }
    }
  }

  final regionId =
      raw.currentRegionId > 0 ? raw.currentRegionId : kTabanRegionId;

  if (centerGroup == null) {
    // API برای تابان چیزی نداده — درخت را خالی نکن؛ همان پاسخ خام
    // (مثلاً مدیریت کل) بماند تا سایدبار سفید نشود.
    return raw;
  }

  final flat = <SidebarNode>[];
  _collectNodes(centerGroup.menu, flat);
  _collectNodes(centerGroup.adminMenu, flat);
  for (final c in centerGroup.centers ?? const <SidebarCenter>[]) {
    _collectNodes(c.menu, flat);
  }

  final byTitle = <String, List<SidebarNode>>{};
  for (final n in flat) {
    byTitle.putIfAbsent(n.title, () => <SidebarNode>[]).add(n);
  }
  // Prior flat titles → new leaf titles
  void alias(String old, String neu) {
    final src = byTitle[old];
    if (src == null) return;
    byTitle.putIfAbsent(neu, () => <SidebarNode>[]).addAll(src);
  }

  alias('کاربران و سطوح دسترسی', 'کاربران');
  alias('مالی، تسویه و سازمان‌ها', 'مدیریت مالی و تسویه');
  alias('پلن‌ها', 'پلن‌های مراجع');

  final projected = <SidebarNode>[];
  var order = 0;
  for (final entry in _kTabanNav) {
    order += 1;
    if (entry.leaf != null) {
      final best = _pickLeaf(flat, byTitle, entry.leaf!);
      if (best == null) continue;
      projected.add(
        _asLeaf(
          best,
          entry.leaf!,
          order: order,
          centerId: kTabanCenterId,
          regionId: regionId,
        ),
      );
      continue;
    }

    final kids = <SidebarNode>[];
    var childOrder = 0;
    for (final child in entry.children ?? const <_TabanLeaf>[]) {
      childOrder += 1;
      final best = _pickLeaf(flat, byTitle, child);
      if (best == null) continue;
      kids.add(
        _asLeaf(
          best,
          child,
          order: childOrder,
          centerId: kTabanCenterId,
          regionId: regionId,
        ),
      );
    }
    if (kids.isEmpty) continue;
    projected.add(
      SidebarNode(
        obj: <String, dynamic>{
          'id': -(order + 1000),
          'title': entry.groupTitle,
          'url': '#',
          'icon': entry.groupIcon,
          'order': order,
          'parent': null,
          'is_active': true,
        },
        children: kids,
        allowed: true,
        centerId: kTabanCenterId,
        regionId: regionId,
        iconData: SidebarNode.iconFor(entry.groupIcon ?? ''),
      ),
    );
  }

  // اگر IA تابان روی این درخت جور نشد (بذر/API قدیمی)، منوی خام مرکز
  // را نگه دار — brand «تابان» با لیست خالی بدتر از منوی موقت Hatef است.
  final menuOut = projected.isNotEmpty
      ? projected
      : (centerGroup.menu ?? const <SidebarNode>[]);

  return SidebarMenuResponse(
    menus: [
      SidebarGroup(
        type: 'center',
        name: centerGroup.name,
        centerId: kTabanCenterId,
        regionId: regionId,
        logo: centerGroup.logo,
        center: centerGroup.center ??
            <String, dynamic>{'id': kTabanCenterId, 'name': 'تابان'},
        menu: menuOut,
      ),
    ],
    currentCenterId: kTabanCenterId,
    currentRegionId: regionId,
  );
}

/// Drop Taban-only titles from Bahar Neko / دل‌آرام (and any non-Taban scope).
SidebarMenuResponse stripTabanDedicatedMenus(SidebarMenuResponse raw) {
  if (isTabanCenter(raw.currentCenterId)) return raw;
  // Sole-center region responses can still carry a Taban center group while
  // currentCenterId stayed at the request id (-1). Never strip those leaves.
  final hasTabanGroup = raw.menus.any((g) {
    final cid = g.centerId ?? (g.center?['id'] as num?)?.toInt();
    return g.isCenter && isTabanCenter(cid);
  });
  if (hasTabanGroup) return scopeTabanSidebar(raw);

  List<SidebarNode> walk(List<SidebarNode>? nodes) {
    if (nodes == null) return const [];
    final out = <SidebarNode>[];
    for (final n in nodes) {
      if (kTabanDedicatedTitles.contains(n.title)) continue;
      out.add(
        SidebarNode(
          obj: n.obj,
          children: walk(n.children),
          allowed: n.allowed,
          centerId: n.centerId,
          regionId: n.regionId,
          iconData: n.iconData,
        ),
      );
    }
    return out;
  }

  final menus = raw.menus.map((g) {
    return SidebarGroup(
      type: g.type,
      name: g.name,
      centerId: g.centerId,
      regionId: g.regionId,
      logo: g.logo,
      center: g.center,
      menu: walk(g.menu),
      adminMenu: walk(g.adminMenu),
      centers: g.centers
          ?.map(
            (c) => SidebarCenter(
              center: c.center,
              menu: walk(c.menu),
              centerId: c.centerId,
            ),
          )
          .toList(),
    );
  }).toList();

  return SidebarMenuResponse(
    menus: menus,
    currentCenterId: raw.currentCenterId,
    currentRegionId: raw.currentRegionId,
  );
}

int _score(SidebarNode n, String wantUrl) {
  final url = _normUrl(n.url);
  final want = _normUrl(wantUrl);
  var score = 0;
  if (url == want) score += 100;
  final parent = n.obj['parent'];
  if (parent == null || parent == 0 || parent == '') score += 10;
  return score - n.id;
}
