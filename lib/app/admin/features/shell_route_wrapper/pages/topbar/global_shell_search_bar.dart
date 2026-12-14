// جستجوی سراسری هدر — پالت فرمان روی همهٔ ماژول‌ها و مسیرهای مجاز.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/shell_route_wrapper/pages/models.dart';
enum _SearchKind { menu, module, route, action }

class GlobalShellSearchBar extends StatefulWidget {
  const GlobalShellSearchBar({super.key});

  @override
  State<GlobalShellSearchBar> createState() => _GlobalShellSearchBarState();
}

class _GlobalShellSearchBarState extends State<GlobalShellSearchBar>
    with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _layerLink = LayerLink();
  OverlayEntry? _overlay;
  List<_SearchHit> _hits = const [];
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _rebuildOverlay();
      } else {
        Future<void>.delayed(const Duration(milliseconds: 140), _removeOverlay);
      }
    });
    _controller.addListener(_onQuery);
  }

  @override
  void dispose() {
    _removeOverlay();
    _glow.dispose();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onQuery() {
    _hits = _query(_controller.text.trim());
    _rebuildOverlay();
    setState(() {});
  }

  List<_SearchHit> _allCatalog() {
    final menus = context.read<SidebarMenuProvider>().menus;
    final leaves = <_SearchHit>[];
    for (final group in menus) {
      final module = _moduleLabel(group);
      for (final node in group.menu ?? const <SidebarNode>[]) {
        _collect(node, leaves, module: module);
      }
    }
    for (final e in routeBreadcrumbMap.entries) {
      final path = e.key;
      if (path.isEmpty || path == '/') continue;
      if (path.contains(':')) continue; // مسیر پارامتری مستقیم باز نمی‌شود
      if (leaves.any((h) => h.url == path)) continue;
      final parent = (e.value.parentRoute).trim();
      leaves.add(
        _SearchHit(
          title: e.value.title,
          url: path,
          hint: parent.isEmpty ? 'مسیر سامانه' : parent,
          module: parent.isEmpty ? 'سامانه' : parent,
          kind: _SearchKind.route,
          keywords: [
            e.value.title,
            e.value.childRoute,
            parent,
            path,
          ],
        ),
      );
    }
    // اقدامات سریع ثابت (همیشه در کاتالوگ)
    leaves.addAll(const [
      _SearchHit(
        title: 'داشبورد',
        url: '/dashboard',
        hint: 'خانه عملیاتی',
        module: 'اقدام سریع',
        kind: _SearchKind.action,
        keywords: ['خانه', 'dashboard', 'داشبورد'],
      ),
      _SearchHit(
        title: 'پشتیبانی',
        url: '/support/admin',
        hint: 'تیکت‌ها و گفت‌وگو',
        module: 'اقدام سریع',
        kind: _SearchKind.action,
        keywords: ['تیکت', 'پشتیبانی', 'support'],
      ),
    ]);
    return leaves;
  }

  List<_SearchHit> _query(String q) {
    final leaves = _allCatalog();
    if (q.isEmpty) {
      // پیشنهادهای اولیه: اقدام + منوهای داغ
      final hot = [
        ...leaves.where((h) => h.kind == _SearchKind.action),
        ...leaves.where((h) => h.kind == _SearchKind.menu).take(6),
      ];
      return hot.take(10).toList(growable: false);
    }
    final nq = _norm(q);
    final tokens = nq.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);

    int score(_SearchHit h) {
      final hay = _norm(
        [h.title, h.hint, h.module, h.url, ...h.keywords].join(' '),
      );
      if (hay == nq) return 100;
      if (hay.startsWith(nq)) return 90;
      if (_norm(h.title).contains(nq)) return 80;
      if (hay.contains(nq)) return 70;
      var s = 0;
      for (final t in tokens) {
        if (hay.contains(t)) s += 18;
      }
      return s;
    }

    final ranked = <(_SearchHit, int)>[
      for (final h in leaves)
        if (score(h) > 0) (h, score(h)),
    ]..sort((a, b) => b.$2.compareTo(a.$2));

    // یکتا بر اساس url
    final seen = <String>{};
    final out = <_SearchHit>[];
    for (final (h, _) in ranked) {
      if (!seen.add(h.url)) continue;
      out.add(h);
      if (out.length >= 16) break;
    }
    return out;
  }

  void _collect(
    SidebarNode node,
    List<_SearchHit> out, {
    required String module,
  }) {
    if (!node.isAllowed) return;
    if (node.children.isEmpty) {
      if (node.url.isNotEmpty && node.url != '#') {
        out.add(
          _SearchHit(
            title: node.title,
            url: node.url,
            hint: 'منو · $module',
            module: module,
            kind: _SearchKind.menu,
            keywords: [node.title, module, node.url],
          ),
        );
      }
      return;
    }
    for (final c in node.children) {
      _collect(c, out, module: module);
    }
  }

  String _moduleLabel(SidebarGroup group) {
    if (group.type == 'global') return AppConfig.globalInstituteName;
    if (group.type == 'region') return group.name ?? 'موسسه';
    if (group.type == 'center') {
      return (group.center?['name'] as String?) ?? 'مرکز';
    }
    return group.name ?? 'ماژول';
  }

  String _norm(String s) => s
      .replaceAll('\u200c', '')
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .toLowerCase()
      .trim();

  void _open(String url) {
    _controller.clear();
    _focus.unfocus();
    _removeOverlay();
    context.go(url);
  }

  void _rebuildOverlay() {
    _removeOverlay();
    if (!_focus.hasFocus) return;
    final overlay = Overlay.of(context);
    _overlay = OverlayEntry(
      builder: (ctx) {
        final box = context.findRenderObject() as RenderBox?;
        final width = (box?.size.width ?? 420).clamp(320.0, 640.0);
        final grouped = _groupHits(_hits);
        return Positioned(
          width: width,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: const Offset(0, 50),
            child: Material(
              elevation: 16,
              color: context.cardBackground,
              borderRadius: BorderRadius.circular(20),
              shadowColor: context.primary.withValues(alpha: 0.22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        14,
                        16,
                        8,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 16,
                            color: context.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _controller.text.isEmpty
                                  ? 'جستجو در همهٔ ماژول‌ها، منوها و مسیرها'
                                  : '${_hits.length} نتیجه در کل سامانه',
                              style: AdminText.ts(
                                12,
                                FontWeight.w700,
                                context.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: context.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: context.outlineVariant),
                            ),
                            child: Text(
                              'Esc',
                              style: AdminText.ts(
                                10.5,
                                FontWeight.w700,
                                context.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: _hits.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                'چیزی پیدا نشد — کلیدواژهٔ دیگری امتحان کنید',
                                style: AdminText.ts(
                                  13,
                                  FontWeight.w500,
                                  context.onSurfaceVariant,
                                ),
                              ),
                            )
                          : ListView(
                              padding: const EdgeInsets.only(bottom: 10),
                              shrinkWrap: true,
                              children: [
                                for (final entry in grouped.entries) ...[
                                  Padding(
                                    padding:
                                        const EdgeInsetsDirectional.fromSTEB(
                                      16,
                                      10,
                                      16,
                                      4,
                                    ),
                                    child: Text(
                                      entry.key,
                                      style: AdminText.ts(
                                        11,
                                        FontWeight.w800,
                                        context.primary,
                                      ),
                                    ),
                                  ),
                                  for (final hit in entry.value)
                                    _HitTile(
                                      hit: hit,
                                      onTap: () => _open(hit.url),
                                    ),
                                ],
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(_overlay!);
  }

  Map<String, List<_SearchHit>> _groupHits(List<_SearchHit> hits) {
    final map = <String, List<_SearchHit>>{};
    for (final h in hits) {
      final key = switch (h.kind) {
        _SearchKind.action => 'اقدام سریع',
        _SearchKind.menu => 'منو · ${h.module}',
        _SearchKind.module => 'ماژول · ${h.module}',
        _SearchKind.route => 'مسیر · ${h.module}',
      };
      map.putIfAbsent(key, () => []).add(h);
    }
    return map;
  }

  void _removeOverlay() {
    _overlay?.remove();
    _overlay = null;
  }

  @override
  Widget build(BuildContext context) {
    // گوش به منوها تا با تعویض دامنه کاتالوگ جستجو تازه شود.
    context.watch<SidebarMenuProvider>().menus;
    final focused = _focus.hasFocus;

    return CompositedTransformTarget(
      link: _layerLink,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () {
            _controller.clear();
            _focus.unfocus();
            _removeOverlay();
          },
        },
        child: AnimatedBuilder(
          animation: _glow,
          builder: (context, _) {
            final g = focused ? 0.16 + 0.08 * _glow.value : 0.06;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 44,
              constraints: const BoxConstraints(maxWidth: 560, minWidth: 180),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    context.surfaceContainerLow,
                    Color.lerp(
                      context.surfaceContainerLow,
                      context.primary,
                      focused ? 0.06 : 0.02,
                    )!,
                  ],
                ),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: focused
                      ? context.primary.withValues(alpha: 0.45)
                      : context.outlineVariant,
                  width: focused ? 1.4 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: context.primary.withValues(alpha: g),
                    blurRadius: focused ? 18 : 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsetsDirectional.only(start: 12, end: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.travel_explore_rounded,
                    size: 18,
                    color: context.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focus,
                      textInputAction: TextInputAction.search,
                      style: AdminText.ts(
                        13.5,
                        FontWeight.w600,
                        context.onSurface,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: 'جستجو در ماژول‌ها و مسیرها…',
                        hintStyle: AdminText.ts(
                          13,
                          FontWeight.w500,
                          context.onSurfaceVariant,
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                      onSubmitted: (_) {
                        if (_hits.isNotEmpty) _open(_hits.first.url);
                      },
                    ),
                  ),
                  if (_controller.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _controller.clear();
                        _focus.requestFocus();
                      },
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: context.onSurfaceVariant,
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: context.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'سراسری',
                        style: AdminText.ts(
                          10.5,
                          FontWeight.w800,
                          context.primary,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

}

class _HitTile extends StatefulWidget {
  const _HitTile({required this.hit, required this.onTap});

  final _SearchHit hit;
  final VoidCallback onTap;

  @override
  State<_HitTile> createState() => _HitTileState();
}

class _HitTileState extends State<_HitTile> {
  bool _hover = false;

  IconData get _icon => switch (widget.hit.kind) {
        _SearchKind.action => Icons.flash_on_rounded,
        _SearchKind.menu => Icons.menu_open_rounded,
        _SearchKind.module => Icons.widgets_rounded,
        _SearchKind.route => Icons.alt_route_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          margin: const EdgeInsetsDirectional.symmetric(horizontal: 8),
          padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 10, 10),
          decoration: BoxDecoration(
            color: _hover
                ? context.primary.withValues(alpha: 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      context.primary,
                      Color.lerp(context.primary, Colors.teal, 0.35)!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(_icon, size: 18, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.hit.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(
                        13.5,
                        FontWeight.w800,
                        context.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.hit.hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AdminText.ts(
                        11,
                        FontWeight.w500,
                        context.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.north_west_rounded,
                size: 16,
                color: context.primary.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchHit {
  const _SearchHit({
    required this.title,
    required this.url,
    required this.hint,
    required this.module,
    required this.kind,
    this.keywords = const [],
  });

  final String title;
  final String url;
  final String hint;
  final String module;
  final _SearchKind kind;
  final List<String> keywords;
}
