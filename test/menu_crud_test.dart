import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/features/menu/presentation/menu_page.dart';

/// سيرفر وهمى بيرد بنفس شكل دالة `merchant` الحقيقية، عشان الشاشة تتختبر
/// بنداءات حقيقية: إضافة قسم، إضافة صنف، تعديل، حذف.
class FakeServer {
  final cats = <Map<String, dynamic>>[
    {
      'id': 'c1',
      'name': 'المشويات',
      'description': 'على الفحم',
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'i1',
          'name': 'كفتة',
          'price': 120,
          'is_available': true,
          'description': 'نص كيلو',
          'image_url': '',
          'modifier_groups': [],
        },
      ],
    },
  ];
  final groups = <Map<String, dynamic>>[];
  final calls = <String>[];
  int _seq = 100;

  http.Client client() => MockClient((req) async {
        final p = req.url.path;
        final body = req.body.isEmpty
            ? <String, dynamic>{}
            : Map<String, dynamic>.from(jsonDecode(req.body) as Map);
        calls.add('${req.method} $p ${req.body}');

        if (req.method == 'GET' && p.endsWith('/menu')) {
          return _ok({'categories': cats});
        }
        if (req.method == 'GET' && p.endsWith('/modifier-groups')) {
          return _ok({'groups': groups});
        }

        // الأقسام
        if (req.method == 'POST' && p.endsWith('/categories')) {
          cats.add(<String, dynamic>{
            'id': 'c${_seq++}',
            'name': body['name'],
            'description': body['description'] ?? '',
            'items': <Map<String, dynamic>>[],
          });
          return _ok({'category': cats.last}, 201);
        }
        final cid = _idAfter(p, 'categories');
        if (cid != null && req.method == 'PATCH') {
          final c = cats.firstWhere((e) => e['id'] == cid);
          c['name'] = body['name'] ?? c['name'];
          c['description'] = body['description'] ?? c['description'];
          return _ok({'category': c});
        }
        if (cid != null && req.method == 'DELETE') {
          cats.removeWhere((e) => e['id'] == cid);
          return _ok({'deleted': true});
        }

        // الأصناف
        if (req.method == 'POST' && p.endsWith('/items')) {
          final c = cats.firstWhere((e) => e['id'] == body['category_id']);
          (c['items'] as List).add(<String, dynamic>{
            'id': 'i${_seq++}',
            'name': body['name'],
            'price': body['price'],
            'description': body['description'] ?? '',
            'is_available': true,
            'image_url': '',
            'modifier_groups': [],
          });
          return _ok({'item': (c['items'] as List).last}, 201);
        }
        final iid = _idAfter(p, 'items');
        if (iid != null && req.method == 'PATCH') {
          for (final c in cats) {
            for (final it in (c['items'] as List)) {
              if ((it as Map)['id'] == iid) {
                (it as Map<String, dynamic>).addAll(Map<String, dynamic>.from(body));
                return _ok({'item': it});
              }
            }
          }
          return _err(404, 'NOT_FOUND');
        }
        if (iid != null && req.method == 'DELETE') {
          for (final c in cats) {
            (c['items'] as List).removeWhere((it) => (it as Map)['id'] == iid);
          }
          return _ok({'deleted': true});
        }

        return _err(404, 'NOT_FOUND');
      });

  String? _idAfter(String path, String table) {
    final parts = path.split('/');
    final i = parts.indexOf(table);
    if (i < 0 || i == parts.length - 1) return null;
    return parts[i + 1];
  }

  http.Response _ok(Object j, [int code = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(j)), code,
      headers: {'content-type': 'application/json'});

  http.Response _err(int code, String e) =>
      _ok({'error': e}, code);
}

Future<void> _pump(WidgetTester t, FakeServer s) async {
  await t.pumpWidget(const MaterialApp(
    locale: Locale('ar'),
    home: Scaffold(body: MenuPage()),
  ));
  await t.pumpAndSettle();
}

void main() {
  late FakeServer srv;

  setUp(() {
    Api.token = 'test-token';
    MerchantApi.available = true;
    srv = FakeServer();
    Api.client = srv.client();
  });

  testWidgets('الشاشة بتعرض الأقسام والأصناف والأسعار', (t) async {
    await _pump(t, srv);
    expect(find.text('المشويات'), findsOneWidget);
    expect(find.text('كفتة'), findsOneWidget);
    expect(find.text('120 ج.م'), findsOneWidget);
    expect(find.text('1 قسم • صنف واحد'), findsOneWidget);
  });

  testWidgets('إضافة قسم جديد', (t) async {
    await _pump(t, srv);
    await t.tap(find.text('قسم جديد'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(1), 'الحلويات');
    await t.tap(find.text('إضافة القسم'));
    await t.pumpAndSettle();

    expect(srv.calls.any((c) => c.startsWith('POST ') && c.contains('/categories') && c.contains('الحلويات')),
        isTrue);
    expect(find.text('الحلويات'), findsOneWidget);
    expect(find.text('2 قسم • صنف واحد'), findsOneWidget);
  });

  testWidgets('إضافة صنف لقسم', (t) async {
    await _pump(t, srv);
    await t.tap(find.text('صنف جديد'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(1), 'طرب');
    await t.enterText(find.byType(TextField).at(2), '95');
    await t.tap(find.text('إضافة الصنف'));
    await t.pumpAndSettle();

    final post = srv.calls.firstWhere((c) => c.startsWith('POST ') && c.contains('/items'));
    expect(post.contains('"category_id":"c1"'), isTrue);
    expect(post.contains('طرب'), isTrue);
    expect(find.text('طرب'), findsOneWidget);
    expect(find.text('95 ج.م'), findsOneWidget);
  });

  testWidgets('سعر فاضى مابيبعتش للسيرفر', (t) async {
    await _pump(t, srv);
    await t.tap(find.text('صنف جديد'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(1), 'طرب');
    await t.tap(find.text('إضافة الصنف'));
    await t.pumpAndSettle();

    expect(srv.calls.any((c) => c.startsWith('POST ') && c.contains('/items')), isFalse);
    expect(find.text('اكتب سعر صحيح أكبر من صفر'), findsOneWidget);
  });

  testWidgets('تعديل صنف: السعر والاتاحة', (t) async {
    await _pump(t, srv);
    await t.tap(find.text('تعديل').first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(2), '150');
    await t.tap(find.byType(Switch).last);
    await t.pumpAndSettle();
    await t.tap(find.text('حفظ'));
    await t.pumpAndSettle();

    final patch = srv.calls.firstWhere((c) => c.startsWith('PATCH ') && c.contains('/items/i1'));
    expect(patch.contains('"price":150'), isTrue);
    expect(patch.contains('"is_available":false'), isTrue);
    expect(find.text('150 ج.م'), findsOneWidget);
    expect(find.text('موقوف'), findsOneWidget);
  });

  testWidgets('حذف صنف بعد تأكيد', (t) async {
    await _pump(t, srv);
    await t.tap(find.text('حذف').first);
    await t.pumpAndSettle();
    expect(find.text('حذف صنف «كفتة»؟'), findsOneWidget);
    await t.tap(find.text('حذف الصنف'));
    await t.pumpAndSettle();

    expect(srv.calls.any((c) => c.startsWith('DELETE ') && c.contains('/items/i1')), isTrue);
    expect(find.text('كفتة'), findsNothing);
  });

  testWidgets('حذف قسم بيحذر لو فيه أصناف', (t) async {
    await _pump(t, srv);
    await t.tap(find.text('حذف القسم').first);
    await t.pumpAndSettle();
    expect(find.text('حذف قسم «المشويات»؟'), findsOneWidget);
    expect(find.textContaining('فيه 1 صنف'), findsOneWidget);
    await t.tap(find.text('رجوع'));
    await t.pumpAndSettle();
    expect(srv.calls.any((c) => c.startsWith('DELETE ') && c.contains('/categories')), isFalse);
    expect(find.text('المشويات'), findsOneWidget);
  });
}
