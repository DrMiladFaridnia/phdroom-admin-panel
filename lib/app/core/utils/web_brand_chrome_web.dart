import 'package:web/web.dart' as web;

const _kDefaultFavicon = 'favicon.png';
const _kBrandIconId = 'hatef-brand-favicon';

/// عنوان تب مرورگر و فاویکون را با برند مرکز/منطقه هم‌تراز می‌کند.
void applyWebBrandChrome({required String title, String? faviconUrl}) {
  final name = title.trim();
  if (name.isNotEmpty) {
    web.document.title = name;
    final apple = web.document.querySelector('meta[name="apple-mobile-web-app-title"]');
    if (apple != null) {
      apple.setAttribute('content', name);
    }
  }

  final href = (faviconUrl ?? '').trim();
  final resolved = href.isEmpty ? _kDefaultFavicon : href;
  _setIconLink(resolved);
}

void resetWebBrandChrome() {
  final host = web.window.location.hostname
      .trim()
      .toLowerCase()
      .replaceFirst(RegExp(r'\.$'), '');
  final title = host == 'admin.phdroom.ir' ? 'PhDRoom' : 'PhD Room';
  web.document.title = title;
  final apple = web.document.querySelector('meta[name="apple-mobile-web-app-title"]');
  if (apple != null) {
    apple.setAttribute('content', title);
  }
  _setIconLink(_kDefaultFavicon);
}

void _setIconLink(String href) {
  web.Element? link = web.document.getElementById(_kBrandIconId);
  link ??= web.document.querySelector('link[rel="icon"]');
  if (link == null) {
    final created = web.HTMLLinkElement();
    created.id = _kBrandIconId;
    created.rel = 'icon';
    created.href = href;
    web.document.head?.append(created);
    return;
  }
  link.setAttribute('id', _kBrandIconId);
  link.setAttribute('href', href);
  // bust cache وقتی لوگو عوض می‌شود
  if (!href.startsWith('data:') && !href.contains('favicon.png')) {
    final sep = href.contains('?') ? '&' : '?';
    link.setAttribute('href', '$href${sep}v=${DateTime.now().millisecondsSinceEpoch}');
  }
}
