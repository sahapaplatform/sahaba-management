import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/features/menu/presentation/menu_page.dart';

/// الأحجام (variants): الصنف اللى سعره بيتغيّر بالمقاس. الشاشة لازم تعرض
/// الأحجام بسعر كل واحد، والتاجر يضيف ويعدّل ويمسح من لوحة المتجر نفسها
/// (شكوى أحمد 2026-12-07: «الأحجام مش ظاهرة فى لوحة التاجر»).
class FakeSizesServer {
  final cats = <Map<String, dynamic>>[
    {
      'id': 'c1',
      'name': 'برجر',
      'items': <Map<String, dynamic>>[
        {
          'id': 'i1',
          'name': 'كلاسيك برجر',
          'price': 50,
          'pricing_mode': 'variants',
          'is_available': true,
          'image_url': '',
          'modifier_groups': <Map<String, dynamic>>[],
          'variants': <Map<String, dynamic>>[
            {'id': 'v1', 'name': 'وسط', 'price': 50, 'is_available': true, 'sort_order': 0},
            {'id': 'v2', 'name': 'كبير', 'price': 65, 'is_available': true, 'sort_order': 1},
          ],
        },
        {
          'id': 'i2',
          'name': 'ام علي',
          'price': 40,
          'pricing_mode': 'single',
          'is_available': true,
          'image_url': '',
          'modifier_groups': <Map<String, dynamic>>[],
          'variants': <Map<String, dynamic>>[],
        },
      ],
    },
  ];
  final calls = <String>[];
  int _seq = 100;

  Map<String, dynamic> _item(String id) {
    for (final c in cats) {
      for (final it in (c['items'] as List)) {
        if ('${(it as Map)['id']}' == id) return it as Map<String, dynamic>;
      }
    }
    throw StateError('no item $id');
  }

  Map<String, dynamic>? _variant(String id) {
    for (final c in cats) {
      for (final it in (c['items'] as List)) {
        for (final v in ((it as Map)['variants'] as List)) {
          if ('${(v as Map)['id']}' == id) return v as Map<String, dynamic>;
        }
      }
    }
    return null;
  }

  http.Client client() => MockClient((req) async {
        final p = req.url.path;
        final body = req.body.isEmpty
            ? <String, dynamic>{}
            : Map<String, dynamic>.from(jsonDecode(req.body) as Map);
        calls.add('${req.method} $p ${req.body}');

        if (req.method == 'GET' && p.endsWith('/menu')) return _ok({'categories': cats});
        if (req.method == 'GET' && p.endsWith('/modifier-groups')) return _ok({'groups': <Object>[]});

        // حجم جديد لصنف
        final parts = p.split('/');
        final vi = parts.indexOf('variants');
        if (req.method == 'POST' && vi > 0 && parts[vi - 1] == 'i1') {
          final it = _item('i1');
          final v = <String, dynamic>{
            'id': 'v${_seq++}',
            'name': body['name'],
            'price': body['price'],
            'is_available': true,
            'sort_order': (it['variants'] as List).length,
          };
          (it['variants'] as List).add(v);
          it['pricing_mode'] = 'variants';
          return _ok({'variant': v}, 201);
        }
        if (req.method == 'PATCH' && vi > 0) {
          final v = _variant(parts[vi + 1]);
          if (v == null) return _err(404, 'NOT_FOUND');
          v['name'] = body['name'] ?? v['name'];
          v['price'] = body['price'] ?? v['price'];
          return _ok({'variant': v});
        }
        if (req.method == 'DELETE' && vi > 0) {
          final id = parts[vi + 1];
          for (final c in cats) {
            for (final it in (c['items'] as List)) {
              (it as Map)['variants'] =
                  ((it['variants'] as List)).where((v) => '${(v as Map)['id']}' != id).toList();
            }
          }
          return _ok({'deleted': true, 'id': id});
        }
        return _err(404, 'NOT_FOUND');
      });

  http.Response _ok(Object j, [int code = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(j)), code,
      headers: {'content-type': 'application/json'});

  http.Response _err(int code, String e) => _ok({'error': e}, code);
}

Future<void> _pump(WidgetTester t) async {
  await t.pumpWidget(const MaterialApp(
    locale: Locale('ar'),
    home: Scaffold(body: MenuPage()),
  ));
  await t.pumpAndSettle();
}

void main() {
  late FakeSizesServer srv;

  setUp(() {
    Api.token = 'test-token';
    MerchantApi.available = true;
    srv = FakeSizesServer();
    Api.client = srv.client();
  });

  testWidgets('الصنف اللى بأحجام بيظهر «يبدأ من» أرخص حجم + شيب لكل حجم', (t) async {
    await _pump(t);
    expect(find.text('يبدأ من 50 ج.م'), findsOneWidget);
    expect(find.text('وسط • 50 ج.م'), findsOneWidget);
    expect(find.text('كبير • 65 ج.م'), findsOneWidget);
  });

  testWidgets('الصنف بسعر واحد مابياخدش «يبدأ من»', (t) async {
    await _pump(t);
    expect(find.text('40 ج.م'), findsOneWidget);
    expect(find.textContaining('يبدأ من 40'), findsNothing);
  });

  testWidgets('شيت التعديل بيعرض الأحجام وبضيف حجم جديد', (t) async {
    await _pump(t);
    await t.tap(find.text('تعديل').first);
    await t.pumpAndSettle();

    expect(find.text('الأحجام والأسعار'), findsOneWidget);
    expect(find.text('وسط'), findsOneWidget);
    expect(find.text('كبير'), findsOneWidget);

    await t.tap(find.text('حجم جديد'));
    await t.pumpAndSettle();
    final nameField =
        find.ancestor(of: find.text('اسم الحجم'), matching: find.byType(TextField));
    final priceField =
        find.ancestor(of: find.text('السعر (جنيه)'), matching: find.byType(TextField));
    await t.enterText(nameField, 'جامبو');
    await t.enterText(priceField.last, '85');
    await t.tap(find.text('إضافة الحجم'));
    await t.pumpAndSettle();

    final post = srv.calls.firstWhere(
        (c) => c.startsWith('POST ') && c.contains('/items/i1/variants'));
    expect(post.contains('"name":"جامبو"'), isTrue);
    expect(post.contains('"price":85'), isTrue);
    // الشيت فضل مفتوح والأحجام اتحدّثت من السيرفر
    expect(find.text('الأحجام والأسعار'), findsOneWidget);
    expect(find.text('جامبو'), findsOneWidget);
  });

  testWidgets('مسح حجم بعد تأكيد', (t) async {
    await _pump(t);
    await t.tap(find.text('تعديل').first);
    await t.pumpAndSettle();

    await t.tap(find.byTooltip('مسح الحجم').first);
    await t.pumpAndSettle();
    expect(find.text('مسح الحجم «وسط»؟'), findsOneWidget);
    await t.tap(find.text('مسح الحجم'));
    await t.pumpAndSettle();

    expect(srv.calls.any((c) => c.startsWith('DELETE ') && c.contains('/variants/v1')), isTrue);
    expect(find.text('وسط'), findsNothing);
  });

  testWidgets('مسح حجم بيبعت سعر الصنف نفسه مع الطلب', (t) async {
    await _pump(t);
    await t.tap(find.text('تعديل').first);
    await t.pumpAndSettle();

    await t.tap(find.byTooltip('مسح الحجم').first);
    await t.pumpAndSettle();
    await t.tap(find.text('مسح الحجم'));
    await t.pumpAndSettle();

    // آخر حجم لما يتمسح السيرفر بيرجّع الصنف لسعر «الصنف»، فلازم يوصله
    // السعر ده مع المسح (سعر الصنف i1 = 50، والحجم المتمسح سعره 50).
    final del = srv.calls.firstWhere(
        (c) => c.startsWith('DELETE ') && c.contains('/variants/v1'));
    expect(del.contains('"price":50'), isTrue);
  });
}
