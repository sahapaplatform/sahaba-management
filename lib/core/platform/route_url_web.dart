import 'dart:html' as html;

const _routeKey = 'sahaba.merchant.screen';

/// الشاشة اللي في عنوان الصفحة دلوقتي (`/orders` → `orders`).
String? urlPath() {
  final seg = Uri.base.pathSegments.where((e) => e.isNotEmpty).toList();
  return seg.isEmpty ? null : seg.first;
}

/// آخر شاشة اتفتحت في نفس التاب.
String? storedPath() {
  try {
    return html.window.sessionStorage[_routeKey];
  } catch (_) {
    return null;
  }
}

void storePath(String path) {
  try {
    html.window.sessionStorage[_routeKey] = path;
  } catch (_) {}
}

/// بنكتب المسار في العنوان من غير ما الصفحة تعمل reload.
void writeUrl(String path) {
  try {
    html.window.history.replaceState(null, '', '/$path');
  } catch (_) {}
}

/// فتح لينك خارجي (واتساب الدعم مثلًا).
void openExternal(String url) {
  html.window.open(url, '_blank');
}
