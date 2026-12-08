// الروابط المباشرة في لوحة التاجر: كل مسار بيفتح تابته من أول تحميل،
// والمسار المجهول بيروح «نظرة عامة» بدل آخر تاب اتفتح.
import 'package:flutter_test/flutter_test.dart';

import 'package:sahaba_merchant/app/routes.dart';

void main() {
  test('كل مسار في اللوحة بيفتح تابته هو', () {
    for (var i = 0; i < appRoutes.length; i++) {
      expect(initialScreenIndex(urlPath: appRoutes[i].path, storedPath: null), i,
          reason: '/${appRoutes[i].path} مش بيفتح تابعه');
    }
  });

  test('المسار المعروف بيفوز على التاب المحفوظ', () {
    expect(initialScreenIndex(urlPath: 'reports', storedPath: 'orders'),
        routeIndex('reports'));
    expect(initialScreenIndex(urlPath: 'store', storedPath: 'hours'),
        routeIndex('store'));
  });

  test('المسار المجهول بيروح نظرة عامة، مش آخر تاب', () {
    expect(initialScreenIndex(urlPath: 'finance', storedPath: 'orders'), 0);
    expect(initialScreenIndex(urlPath: 'settings', storedPath: 'reports'), 0);
    expect(initialScreenIndex(urlPath: 'ads-prices', storedPath: 'store'), 0);
    expect(appRoutes[0].path, 'overview');
  });

  test('مفيش مسار في العنوان: آخر تاب محفوظ، وإلا نظرة عامة', () {
    expect(initialScreenIndex(urlPath: null, storedPath: 'hours'), routeIndex('hours'));
    expect(initialScreenIndex(urlPath: '', storedPath: 'hours'), routeIndex('hours'));
    expect(initialScreenIndex(urlPath: null, storedPath: null), 0);
    expect(initialScreenIndex(urlPath: null, storedPath: 'nonsense'), 0);
  });

  test('إخفاء تبويب الإعلانات مابيغيّرش أرقام التابات', () {
    // القايمة الجانبية بتتبني من visibleRoutes، لكن اللي بيتخزن هو رقم التاب
    // في appRoutes — لازم الأرقام تفضل متطابقة.
    final withoutAds = visibleRoutes(adsEnabled: false);
    for (final r in withoutAds) {
      expect(appRoutes[routeIndex(r.path)].path, r.path);
    }
  });
}
