import 'package:web/web.dart' as web;

const _authQueryKeys = {
  'site_access',
  'site_refresh',
  'site_user_type',
  'access',
  'refresh',
  'user_type',
};

/// بعد از خواندن handoff، توکن را از query و fragment حذف می‌کند
/// تا در تاریخچه، Referer و لاگ سرور نماند.
void stripSiteAccessFromUrl() {
  final uri = Uri.base;
  final query = Map<String, String>.from(uri.queryParameters);
  var queryChanged = false;
  for (final key in _authQueryKeys) {
    if (query.containsKey(key)) {
      query.remove(key);
      queryChanged = true;
    }
  }

  var fragChanged = false;
  var fragment = uri.fragment;
  if (fragment.contains('=')) {
    Map<String, String> frag;
    try {
      frag = Map<String, String>.from(Uri.splitQueryString(fragment));
    } catch (_) {
      frag = {};
    }
    for (final key in _authQueryKeys) {
      if (frag.containsKey(key)) {
        frag.remove(key);
        fragChanged = true;
      }
    }
    if (fragChanged) {
      fragment = frag.entries
          .map(
            (e) =>
                '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
          )
          .join('&');
    }
  }

  if (!queryChanged && !fragChanged) return;

  final cleaned = uri.replace(
    queryParameters: queryChanged ? query : null,
    fragment: fragChanged ? fragment : null,
  );
  web.window.history.replaceState(null, '', cleaned.toString());
}
