// جستجوی هوشمند سایدبار — منو، مسیر، کاربر، نقش، متقاضی، دوره، خبر.
// نتیجهٔ متقاضی/دوره/خبر مستقیم به همان آیتم می‌رود (نه لیست کلی).

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/blog/models/blog_models.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/matchmaking/models/matchmaking_case_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/role_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/sidebar_menu_model.dart';
import 'package:smart_admin_app/shared/_host/app/models/user_model.dart';
import 'package:smart_admin_app/shared/shell_route_wrapper/pages/models.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/providers/sidebar_menu_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';
import 'package:smart_admin_app/shared/blog/services/blog_service.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';
import 'package:smart_admin_app/shared/matchmaking/services/case_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/role_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/user_service.dart';

enum OmnibarKind {
  menu,
  route,
  user,
  role,
  customer,
  course,
  news,
  clinicClient,
  clinicCase,
  clinicAppointment,
  hint,
}

class OmnibarHit {
  const OmnibarHit({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.url,
    this.extra,
  });

  final OmnibarKind kind;
  final String title;
  final String subtitle;
  final IconData icon;
  final String? url;
  final Object? extra;
}

typedef OmnibarMenuFilter = void Function(String query);

class SidebarOmnibar extends StatefulWidget {
  const SidebarOmnibar({
    super.key,
    required this.onMenuFilter,
    this.compact = false,
    this.autofocus = false,
    this.onNavigate,
    /// در دیالوگ هدر: نتایج داخل خود ویجت (نه Overlay که پشت دیالوگ می‌افتد)
    this.inlineResults = false,
  });

  final OmnibarMenuFilter onMenuFilter;
  final bool compact;
  final bool autofocus;
  final VoidCallback? onNavigate;
  final bool inlineResults;

  @override
  State<SidebarOmnibar> createState() => _SidebarOmnibarState();
}

class _SidebarOmnibarState extends State<SidebarOmnibar> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  final _link = LayerLink();
  final _users = UserService();
  final _roles = RoleService();
  final _cases = CaseService();
  final _courses = CourseService();
  final _blog = BlogService();

  OverlayEntry? _overlay;
  Timer? _debounce;
  List<OmnibarHit> _hits = const [];
  List<OmnibarHit> _localCache = const [];
  List<OmnibarHit> _remoteCache = const [];
  bool _loadingRemote = false;
  int _searchGen = 0;
  int _pendingRemote = 0;
  CancelToken? _remoteCancel;

  static const Duration _remoteTimeout = Duration(seconds: 4);

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) {
        if (_hits.isEmpty && _ctrl.text.trim().isEmpty) {
          _localCache = _localHits('');
          _hits = _localCache;
        }
        _publish();
      } else if (!widget.inlineResults) {
        // تأخیر بیشتر تا کلیک روی نتیجه قبل از بستن Overlay ثبت شود
        Future<void>.delayed(const Duration(milliseconds: 280), () {
          if (!_focus.hasFocus) _removeOverlay();
        });
      }
    });
    _ctrl.addListener(_onChanged);
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _focus.requestFocus();
        if (widget.inlineResults && _hits.isEmpty) {
          _localCache = _localHits('');
          _hits = _localCache;
          setState(() {});
        }
      });
    }
  }

  void _dropRemote() {
    final token = _remoteCancel;
    _remoteCancel = null;
    if (token != null && !token.isCancelled) {
      token.cancel('جستجو لغو شد');
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchGen++;
    _dropRemote();
    _removeOverlay();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged() {
    final q = _ctrl.text;
    widget.onMenuFilter(q);
    _debounce?.cancel();
    // باطل‌کردن درخواست قبلی + نتیجهٔ ریموت کهنه
    _searchGen++;
    _dropRemote();
    _remoteCache = const [];
    // محلی فوری؛ ریموت با debounce تا درخواست‌های پشت‌سرهم کم شود
    final local = _localHits(q.trim());
    _localCache = local;
    _hits = local;
    if (mounted) {
      setState(() {
        _loadingRemote = q.trim().length >= 2;
        _pendingRemote = 0;
      });
    }
    _publish();
    _debounce = Timer(const Duration(milliseconds: 380), () => _search(q));
  }

  Future<void> _search(String raw) async {
    final q = raw.trim();
    _dropRemote();
    final token = CancelToken();
    _remoteCancel = token;
    final gen = ++_searchGen;
    final local = _localHits(q);
    _localCache = local;
    _remoteCache = const [];
    if (!mounted) return;
    setState(() {
      _hits = local;
      _loadingRemote = q.length >= 2;
      _pendingRemote = q.length >= 2 ? 6 : 0;
    });
    _publish();

    if (q.length < 2) {
      setState(() => _loadingRemote = false);
      _publish();
      return;
    }

    final center = context.read<CenterProvider>();
    final centerId = center.centerId;
    final regionId = center.regionId;

    // نتایج به‌محض رسیدن هر API ادغام می‌شوند (نه بعد از اتمام همه)
    Future<void> run(
      Future<List<OmnibarHit>> Function() fetch,
    ) async {
      List<OmnibarHit> remote = const [];
      try {
        remote = await fetch();
      } catch (_) {
        remote = const [];
      }
      if (!mounted || gen != _searchGen || _ctrl.text.trim() != q) return;
      if (remote.isNotEmpty) {
        _remoteCache = [..._remoteCache, ...remote];
        setState(() {
          _hits = _mergeHits(_localCache, _remoteCache);
          _pendingRemote = (_pendingRemote - 1).clamp(0, 99);
          _loadingRemote = _pendingRemote > 0;
        });
      } else {
        setState(() {
          _pendingRemote = (_pendingRemote - 1).clamp(0, 99);
          _loadingRemote = _pendingRemote > 0;
        });
      }
      _publish();
    }

    // هر API جدا تمام می‌شود و همان لحظه به نتایج اضافه می‌شود؛
    // کندترین پاسخ بقیه را معطل نمی‌کند.
    unawaited(run(() => _fetchClinic(q, centerId, regionId, token)));
    unawaited(run(() => _fetchCases(q, centerId, regionId, token)));
    unawaited(run(() => _fetchCourses(q, centerId, regionId, token)));
    unawaited(run(() => _fetchNews(q, token)));
    unawaited(run(() => _fetchUsers(q, centerId, regionId, token)));
    unawaited(run(() => _fetchRoles(q, centerId, regionId, token)));
  }

  Future<List<OmnibarHit>> _fetchClinic(
    String q,
    int centerId,
    int regionId,
    CancelToken cancelToken,
  ) async {
    final res = await ApiClient().dio.get(
      '/api/v1/profiles/quick-search/',
      queryParameters: {
        'q': q,
        if (centerId > 0) 'center_id': centerId,
        if (regionId > 0) 'region_id': regionId,
      },
      cancelToken: cancelToken,
      options: Options(receiveTimeout: _remoteTimeout),
    );
    final raw = res.data;
    final data = raw is Map
        ? (raw['data'] is Map
            ? Map<String, dynamic>.from(raw['data'] as Map)
            : Map<String, dynamic>.from(raw))
        : <String, dynamic>{};
    final out = <OmnibarHit>[];
    for (final c in ((data['clients'] as List?) ?? const []).take(4)) {
      if (c is! Map) continue;
      final m = Map<String, dynamic>.from(c);
      final id = (m['client_id'] as num?)?.toInt() ?? 0;
      if (id <= 0) continue;
      final name = (m['full_name'] as String?)?.trim() ?? '';
      final phone = (m['phone'] as String?)?.trim() ?? '';
      final nid = (m['national_id'] as String?)?.trim() ?? '';
      out.add(
        OmnibarHit(
          kind: OmnibarKind.clinicClient,
          title: name.isEmpty ? 'مراجع #$id' : name,
          subtitle: [
            if (phone.isNotEmpty) phone,
            if (nid.isNotEmpty) 'کدملی $nid',
            'مراجع کلینیک',
          ].join(' · '),
          icon: Icons.person_search_rounded,
          url: '/profiles/clients/$id',
        ),
      );
    }
    for (final c in ((data['cases'] as List?) ?? const []).take(4)) {
      if (c is! Map) continue;
      final m = Map<String, dynamic>.from(c);
      final id = (m['id'] as num?)?.toInt() ?? 0;
      if (id <= 0) continue;
      final code = (m['code'] as String?)?.trim() ?? '';
      final name = (m['client_name'] as String?)?.trim() ?? '';
      out.add(
        OmnibarHit(
          kind: OmnibarKind.clinicCase,
          title: code.isNotEmpty ? code : 'پرونده #$id',
          subtitle: [
            if (name.isNotEmpty) name,
            'پرونده بالینی',
          ].join(' · '),
          icon: Icons.folder_shared_rounded,
          url: '/clinical-cases/$id',
        ),
      );
    }
    for (final a in ((data['appointments'] as List?) ?? const []).take(4)) {
      if (a is! Map) continue;
      final m = Map<String, dynamic>.from(a);
      final id = (m['id'] as num?)?.toInt() ?? 0;
      if (id <= 0) continue;
      final code = (m['code'] as String?)?.trim() ?? '';
      final name = (m['client_name'] as String?)?.trim() ?? '';
      final start = (m['start_at'] as String?)?.trim() ?? '';
      out.add(
        OmnibarHit(
          kind: OmnibarKind.clinicAppointment,
          title: name.isNotEmpty
              ? name
              : (code.isNotEmpty ? code : 'نوبت #$id'),
          subtitle: [
            if (code.isNotEmpty) code,
            if (start.isNotEmpty) start,
            'نوبت پیش‌رو',
          ].join(' · '),
          icon: Icons.event_available_rounded,
          url: '/service-sessions',
          extra: id,
        ),
      );
    }
    return out;
  }

  Future<List<OmnibarHit>> _fetchCases(
    String q,
    int centerId,
    int regionId,
    CancelToken cancelToken,
  ) async {
    final res = await _cases.getCases(
      page: 1,
      pageSize: 5,
      search: q,
      centerId: centerId,
      regionId: regionId,
      lite: true,
      cancelToken: cancelToken,
      receiveTimeout: _remoteTimeout,
    );
    if (res['success'] != true) return const [];
    final out = <OmnibarHit>[];
    for (final c in ((res['results'] as List?) ?? const []).take(4)) {
      if (c is! MatchmakingCaseModel) continue;
      final cust = c.customer;
      final name = cust?.displayName ?? c.caseNumber;
      out.add(
        OmnibarHit(
          kind: OmnibarKind.customer,
          title: name,
          subtitle: [
            if ((cust?.phone ?? '').isNotEmpty) cust!.phone!,
            if ((cust?.nationalId ?? '').isNotEmpty)
              'کدملی ${cust!.nationalId}',
            if (c.caseNumber.isNotEmpty) c.caseNumber,
          ].where((e) => e.isNotEmpty).join(' · '),
          icon: Icons.favorite_rounded,
          url: '/matchmaking/cases/${c.id}',
        ),
      );
    }
    return out;
  }

  Future<List<OmnibarHit>> _fetchCourses(
    String q,
    int centerId,
    int regionId,
    CancelToken cancelToken,
  ) async {
    final res = await _courses.getCourses(
      q: q,
      page: 1,
      centerId: centerId,
      regionId: regionId,
      cancelToken: cancelToken,
      receiveTimeout: _remoteTimeout,
    );
    if (res['success'] != true) return const [];
    final data = res['data'];
    final list = data is CoursePaginated<Course> ? data.results : const <Course>[];
    return [
      for (final course in list.take(4))
        OmnibarHit(
          kind: OmnibarKind.course,
          title: course.title,
          subtitle: 'دوره آموزشی',
          icon: Icons.school_rounded,
          url: '/course/create?courseId=${course.id}',
        ),
    ];
  }

  Future<List<OmnibarHit>> _fetchNews(String q, CancelToken cancelToken) async {
    final res = await _blog.getPosts(
      q: q,
      page: 1,
      cancelToken: cancelToken,
      receiveTimeout: _remoteTimeout,
    );
    if (res['success'] != true) return const [];
    final data = res['data'];
    final list =
        data is BlogPaginated<BlogPost> ? data.results : const <BlogPost>[];
    return [
      for (final post in list.take(4))
        OmnibarHit(
          kind: OmnibarKind.news,
          title: post.title,
          subtitle: (post.categoryTitle ?? '').isNotEmpty
              ? 'خبر · ${post.categoryTitle}'
              : 'خبر / محتوا',
          icon: Icons.newspaper_rounded,
          url: '/blog/create?postId=${post.id}',
        ),
    ];
  }

  Future<List<OmnibarHit>> _fetchUsers(
    String q,
    int centerId,
    int regionId,
    CancelToken cancelToken,
  ) async {
    final res = await _users.getUsers(
      page: 1,
      pageSize: 5,
      query: q,
      centerId: centerId,
      regionId: regionId,
      cancelToken: cancelToken,
      receiveTimeout: _remoteTimeout,
    );
    if (res['success'] != true) return const [];
    final out = <OmnibarHit>[];
    for (final u in ((res['results'] as List?) ?? const []).take(4)) {
      if (u is! UserModel) continue;
      final name = (u.fullName?.trim().isNotEmpty == true)
          ? u.fullName!.trim()
          : u.username;
      final role = (u.roleDisplay ?? '').trim();
      out.add(
        OmnibarHit(
          kind: OmnibarKind.user,
          title: name,
          subtitle: [
            if (role.isNotEmpty) role,
            if (u.username.isNotEmpty && u.username != name) '@${u.username}',
          ].join(' · '),
          icon: Icons.person_rounded,
          url: '/accounts/users',
        ),
      );
    }
    return out;
  }

  Future<List<OmnibarHit>> _fetchRoles(
    String q,
    int centerId,
    int regionId,
    CancelToken cancelToken,
  ) async {
    final res = await _roles.getRoles(
      page: 1,
      query: q,
      centerId: centerId,
      regionId: regionId,
      cancelToken: cancelToken,
      receiveTimeout: _remoteTimeout,
    );
    if (res['success'] != true) return const [];
    final out = <OmnibarHit>[];
    for (final r in ((res['results'] as List?) ?? const []).take(4)) {
      if (r is! RoleModel) continue;
      out.add(
        OmnibarHit(
          kind: OmnibarKind.role,
          title: r.name,
          subtitle: r.code.isNotEmpty ? 'نقش · ${r.code}' : 'نقش سامانه',
          icon: Icons.badge_rounded,
          url: '/access/roles/${r.id}/edit/access',
        ),
      );
    }
    return out;
  }

  List<OmnibarHit> _mergeHits(List<OmnibarHit> local, List<OmnibarHit> remote) {
    final seen = <String>{};
    final merged = <OmnibarHit>[];
    // کلینیک (مراجع/پرونده/نوبت) اول، بعد متقاضی/دوره/خبر/…، بعد منو/مسیر
    final clinicKinds = {
      OmnibarKind.clinicClient,
      OmnibarKind.clinicCase,
      OmnibarKind.clinicAppointment,
    };
    final ordered = [
      ...remote.where((h) => clinicKinds.contains(h.kind)),
      ...remote.where((h) => h.kind == OmnibarKind.customer),
      ...remote.where((h) => h.kind == OmnibarKind.course),
      ...remote.where((h) => h.kind == OmnibarKind.news),
      ...remote.where(
        (h) =>
            h.kind == OmnibarKind.user || h.kind == OmnibarKind.role,
      ),
      ...local,
      ...remote.where(
        (h) =>
            !clinicKinds.contains(h.kind) &&
            h.kind != OmnibarKind.customer &&
            h.kind != OmnibarKind.course &&
            h.kind != OmnibarKind.news &&
            h.kind != OmnibarKind.user &&
            h.kind != OmnibarKind.role,
      ),
    ];
    for (final h in ordered) {
      final key = '${h.kind.name}:${h.title}:${h.url}';
      if (!seen.add(key)) continue;
      merged.add(h);
      if (merged.length >= 20) break;
    }
    return merged;
  }

  List<OmnibarHit> _localHits(String q) {
    final menus = context.read<SidebarMenuProvider>().menus;
    final out = <OmnibarHit>[];
    final nq = _norm(q);

    void walk(SidebarNode node, String module) {
      if (!node.isActive) return;
      if (node.children.isEmpty) {
        if (!node.allowed) return;
        if (node.url.isEmpty || node.url == '#') return;
        if (nq.isNotEmpty &&
            !_norm('${node.title} $module ${node.url}').contains(nq)) {
          return;
        }
        out.add(
          OmnibarHit(
            kind: OmnibarKind.menu,
            title: node.title,
            subtitle: 'منو · $module',
            icon: node.iconData ?? Icons.menu_rounded,
            url: node.url,
          ),
        );
        return;
      }
      for (final c in node.children) {
        walk(c, module);
      }
    }

    for (final g in menus) {
      final module = switch (g.type) {
        'global' => 'منو',
        'region' => g.name ?? 'موسسه',
        'center' => (g.center?['name'] as String?) ?? 'مرکز',
        _ => 'منو',
      };
      for (final n in g.menu ?? const <SidebarNode>[]) {
        walk(n, module);
      }
      for (final n in g.adminMenu ?? const <SidebarNode>[]) {
        walk(n, module);
      }
    }

    for (final e in routeBreadcrumbMap.entries) {
      final path = e.key;
      if (path.isEmpty || path == '/' || path.contains(':')) continue;
      final title = e.value.title;
      final parent = e.value.parentRoute;
      final hay = _norm('$title ${e.value.childRoute} $parent $path');
      if (nq.isNotEmpty && !hay.contains(nq)) continue;
      if (out.any((h) => h.url == path)) continue;
      out.add(
        OmnibarHit(
          kind: OmnibarKind.route,
          title: title,
          subtitle: parent.isEmpty ? 'مسیر سامانه' : parent,
          icon: Icons.alt_route_rounded,
          url: path,
        ),
      );
    }

    for (final e in pageHeaderTitleMap.entries) {
      final path = e.key;
      if (path.contains(':')) continue;
      final title = e.value;
      if (nq.isNotEmpty && !_norm('$title $path').contains(nq)) continue;
      if (out.any((h) => h.url == path || h.title == title)) continue;
      out.add(
        OmnibarHit(
          kind: OmnibarKind.route,
          title: title,
          subtitle: 'صفحه',
          icon: Icons.web_asset_rounded,
          url: path,
        ),
      );
    }

    if (nq.isEmpty) {
      return [
        const OmnibarHit(
          kind: OmnibarKind.hint,
          title: 'همه‌چیز را جستجو کنید',
          subtitle: 'مراجع، پرونده، نوبت، منو، کاربر، مسیر…',
          icon: Icons.auto_awesome_rounded,
        ),
        ...out.where((h) => h.kind == OmnibarKind.menu).take(6),
      ];
    }

    out.sort((a, b) {
      final as = _norm(a.title).startsWith(nq) ? 0 : 1;
      final bs = _norm(b.title).startsWith(nq) ? 0 : 1;
      return as.compareTo(bs);
    });
    return out.take(10).toList();
  }

  String _norm(String s) => s
      .replaceAll('\u200c', '')
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .toLowerCase()
      .trim();

  void _open(OmnibarHit hit) {
    if (hit.kind == OmnibarKind.hint) return;
    final url = hit.url;
    if (url == null || url.isEmpty) return;
    _ctrl.clear();
    widget.onMenuFilter('');
    _focus.unfocus();
    _removeOverlay();
    String route = url;
    final qi = route.indexOf('?');
    final path = qi == -1 ? route : route.substring(0, qi);
    final query = qi == -1 ? '' : route.substring(qi);
    if (path.length > 1 && path.endsWith('/')) {
      route = path.substring(0, path.length - 1) + query;
    }
    // قبل از بستن دیالوگ، روتر را نگه دار تا context دیالوگ dispose نشود
    final router = GoRouter.of(context);
    final extra = hit.extra;
    widget.onNavigate?.call();
    if (extra != null) {
      router.go(route, extra: extra);
    } else {
      router.go(route);
    }
  }

  void _publish() {
    if (widget.inlineResults) {
      if (mounted) setState(() {});
      return;
    }
    if (!_focus.hasFocus || !mounted) {
      _removeOverlay();
      return;
    }
    if (_overlay != null) {
      _overlay!.markNeedsBuild();
      return;
    }
    final overlay = Overlay.of(context);
    _overlay = OverlayEntry(
      builder: (ctx) {
        final box = context.findRenderObject() as RenderBox?;
        final width = (box?.size.width ?? 260).clamp(240.0, 360.0);
        final theme = Theme.of(context);
        final cs = theme.colorScheme;
        return Positioned(
          width: width,
          child: CompositedTransformFollower(
            link: _link,
            showWhenUnlinked: false,
            offset: const Offset(0, 56),
            child: Material(
              elevation: 14,
              color: Colors.white,
              shadowColor: cs.primary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 380),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                      child: Row(
                        children: [
                          Icon(
                            Icons.manage_search_rounded,
                            size: 16,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _loadingRemote
                                  ? 'در حال جستجو در همهٔ بخش‌ها…'
                                  : (_ctrl.text.trim().isEmpty
                                      ? 'پیشنهادهای سریع'
                                      : '${_hits.where((h) => h.kind != OmnibarKind.hint).length} نتیجه'),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (_loadingRemote)
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: cs.primary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.only(bottom: 8),
                        children: [
                          for (final hit in _hits)
                            _HitTile(hit: hit, onTap: () => _open(hit)),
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

  void _removeOverlay() {
    _overlay?.remove();
    _overlay = null;
  }

  Widget _field(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final focused = _focus.hasFocus;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: focused
              ? cs.primary.withValues(alpha: 0.5)
              : const Color(0xFFD8E2EC),
          width: focused ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withValues(alpha: focused ? 0.12 : 0.04),
            blurRadius: focused ? 16 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsetsDirectional.only(start: 14, end: 10),
      child: Theme(
        data: theme.copyWith(
          inputDecorationTheme: const InputDecorationTheme(
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            isDense: true,
            contentPadding: EdgeInsets.zero,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              size: 22,
              color: focused ? cs.primary : cs.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _ctrl,
                focusNode: _focus,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  height: 1.2,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  hintText: 'منو، کاربر، نقش، متقاضی، دوره، خبر…',
                  hintStyle: theme.textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant.withValues(alpha: 0.75),
                    fontWeight: FontWeight.w500,
                    fontSize: 13.5,
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
                onSubmitted: (_) {
                  final first = _hits.cast<OmnibarHit?>().firstWhere(
                        (h) => h?.kind != OmnibarKind.hint,
                        orElse: () => null,
                      );
                  if (first != null) _open(first);
                },
              ),
            ),
            if (_ctrl.text.isNotEmpty)
              InkWell(
                onTap: () {
                  _ctrl.clear();
                  widget.onMenuFilter('');
                  _focus.requestFocus();
                  _onChanged();
                },
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _inlinePanel(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final q = _ctrl.text.trim();
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Row(
                children: [
                  Icon(
                    Icons.manage_search_rounded,
                    size: 16,
                    color: cs.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _loadingRemote
                          ? 'در حال جستجو در همهٔ بخش‌ها…'
                          : (q.isEmpty
                              ? 'پیشنهادهای سریع'
                              : '${_hits.where((h) => h.kind != OmnibarKind.hint).length} نتیجه'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (_loadingRemote)
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: cs.primary,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _hits.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          q.length < 2
                              ? 'حداقل ۲ حرف برای جستجوی کامل بنویسید'
                              : 'نتیجه‌ای پیدا نشد',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 8),
                      children: [
                        for (final hit in _hits)
                          _HitTile(hit: hit, onTap: () => _open(hit)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final field = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          _ctrl.clear();
          widget.onMenuFilter('');
          _focus.unfocus();
          _removeOverlay();
          if (widget.inlineResults) setState(() {});
        },
      },
      child: _field(context),
    );

    if (widget.inlineResults) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          field,
          const SizedBox(height: 12),
          _inlinePanel(context),
        ],
      );
    }

    return CompositedTransformTarget(
      link: _link,
      child: field,
    );
  }
}

class _HitTile extends StatelessWidget {
  const _HitTile({required this.hit, required this.onTap});

  final OmnibarHit hit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final tint = switch (hit.kind) {
      OmnibarKind.user => const Color(0xFF0EA5E9),
      OmnibarKind.role => const Color(0xFF14B8A6),
      OmnibarKind.customer => const Color(0xFFE11D48),
      OmnibarKind.clinicClient => const Color(0xFF059669),
      OmnibarKind.clinicCase => const Color(0xFF2563EB),
      OmnibarKind.clinicAppointment => const Color(0xFFD97706),
      OmnibarKind.course => const Color(0xFF8B5CF6),
      OmnibarKind.news => const Color(0xFFF59E0B),
      OmnibarKind.menu => cs.primary,
      OmnibarKind.route => cs.tertiary,
      OmnibarKind.hint => cs.onSurfaceVariant,
    };

    return InkWell(
      onTap: hit.kind == OmnibarKind.hint ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(hit.icon, size: 17, color: tint),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hit.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                      fontSize: 13.5,
                    ),
                  ),
                  if (hit.subtitle.isNotEmpty)
                    Text(
                      hit.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            if (hit.kind != OmnibarKind.hint)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  switch (hit.kind) {
                    OmnibarKind.user => 'کاربر',
                    OmnibarKind.role => 'نقش',
                    OmnibarKind.customer => 'متقاضی',
                    OmnibarKind.clinicClient => 'مراجع',
                    OmnibarKind.clinicCase => 'پرونده',
                    OmnibarKind.clinicAppointment => 'نوبت',
                    OmnibarKind.course => 'دوره',
                    OmnibarKind.news => 'خبر',
                    OmnibarKind.menu => 'منو',
                    OmnibarKind.route => 'مسیر',
                    OmnibarKind.hint => '',
                  },
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: tint,
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
