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
    expect(initialScreenIndex(urlPath: 'whatever', storedPath: 'orders'), 0);
    expect(initialScreenIndex(urlPath: 'ads-price', storedPath: 'reports'), 0);
    expect(initialScreenIndex(urlPath: 'settings-old', storedPath: 'store'), 0);
    expect(appRoutes[0].path, 'overview');
  });

  test('المسارات القديمة بتروح شاشتها هي، مش نظرة عامة', () {
    expect(initialScreenIndex(urlPath: 'finance', storedPath: 'orders'), routeIndex('reports'));
    expect(initialScreenIndex(urlPath: 'settings', storedPath: 'orders'), routeIndex('store'));
    expect(initialScreenIndex(urlPath: 'ads-prices', storedPath: 'orders'), routeIndex('ads'));
    // كل اسم قديم لازم يشاور على مسار موجود فعلًا، وميكونش هو نفسه مسار حقيقي
    for (final entry in routeAliases.entries) {
      expect(appRoutes.any((r) => r.path == entry.value), isTrue,
          reason: '/${entry.key} بيشاور على /${entry.value} اللى مش في appRoutes');
      expect(appRoutes.any((r) => r.path == entry.key), isFalse,
          reason: '/${entry.key} بقى مسار حقيقي — شيله من routeAliases');
    }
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
