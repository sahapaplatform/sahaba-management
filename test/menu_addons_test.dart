import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/features/menu/presentation/addons_page.dart';
import 'package:sahaba_merchant/features/menu/presentation/menu_page.dart';

/// سيرفر وهمى للإضافات والترتيب: نفس شكل دالة `merchant` (v12).
class FakeAddonsServer {
  final groups = <Map<String, dynamic>>[
    {
      'id': 'g1',
      'name': 'الحجم',
      'is_active': true,
      'sort_order': 0,
      'options': <Map<String, dynamic>>[
        {'id': 'o1', 'name': 'كبير', 'price': 10, 'is_active': true, 'sort_order': 0},
      ],
      'item_ids': <String>['i1'],
    },
  ];
  final cats = <Map<String, dynamic>>[
    {
      'id': 'c1',
      'name': 'المشويات',
      'is_active': true,
      'sort_order': 10,
      'items': <Map<String, dynamic>>[
        {'id': 'i1', 'name': 'كفتة', 'price': 120, 'is_available': true, 'image_url': '', 'modifier_groups': []},
      ],
    },
    {
      'id': 'c2',
      'name': 'المشروبات',
      'is_active': true,
      'sort_order': 20,
      'items': <Map<String, dynamic>>[],
    },
  ];
  final calls = <String>[];
  int _seq = 100;

  http.Client client() => MockClient((req) async {
        final p = req.url.path;
        final body = req.body.isEmpty
            ? <String, dynamic>{}
            : Map<String, dynamic>.from(jsonDecode(req.body) as Map);
        calls.add('${req.method} $p ${req.body}');

        if (req.method == 'GET' && p.endsWith('/menu')) return _ok({'categories': cats});
        if (req.method == 'GET' && p.endsWith('/modifier-groups')) return _ok({'groups': groups});

        if (req.method == 'POST' && p.endsWith('/modifier-groups')) {
          groups.add(<String, dynamic>{
            'id': 'g${_seq++}',
            'name': body['name'],
            'is_active': true,
            'sort_order': 0,
            'options': <Map<String, dynamic>>[],
            'item_ids': <String>[],
          });
          return _ok({'group': groups.last}, 201);
        }
        if (req.method == 'PATCH' && p.contains('/modifier-groups/')) {
          final id = p.split('/').last;
          final g = groups.firstWhere((e) => e['id'] == id);
          g.addAll(body);
          return _ok({'group': g});
        }
        if (req.method == 'DELETE' && p.contains('/modifier-groups/')) {
          groups.removeWhere((e) => e['id'] == p.split('/').last);
          return _ok({'deleted': true});
        }
        if (req.method == 'POST' && p.endsWith('/modifier-options')) {
          final g = groups.firstWhere((e) => e['id'] == body['modifier_group_id']);
          (g['options'] as List).add(<String, dynamic>{
            'id': 'o${_seq++}',
            'name': body['name'],
            'price': body['price'],
            'is_active': true,
            'sort_order': 0,
          });
          return _ok({'option': (g['options'] as List).last}, 201);
        }
        if (req.method == 'PATCH' && p.contains('/modifier-options/')) {
          final id = p.split('/').last;
          for (final g in groups) {
            for (final o in (g['options'] as List)) {
              if ((o as Map)['id'] == id) {
                (o as Map<String, dynamic>).addAll(body);
                return _ok({'option': o});
              }
            }
          }
          return _err(404, 'NOT_FOUND');
        }
        if (req.method == 'DELETE' && p.contains('/modifier-options/')) {
          for (final g in groups) {
            (g['options'] as List).removeWhere((o) => (o as Map)['id'] == p.split('/').last);
          }
          return _ok({'deleted': true});
        }
        if (req.method == 'PATCH' && p.contains('/categories/')) {
          final id = p.split('/').last;
          final c = cats.firstWhere((e) => e['id'] == id);
          c.addAll(body);
          return _ok({'category': c});
        }
        if (req.method == 'PUT' && p.contains('/modifier-groups')) {
          return _ok({'ok': true});
        }
        return _err(404, 'NOT_FOUND');
      });

  http.Response _ok(Object j, [int code = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(j)), code,
      headers: {'content-type': 'application/json'});

  http.Response _err(int code, String e) => _ok({'error': e}, code);
}

/// كل نداء متخزن فى الصورة `METHOD path body`، فبنطابق المسار لوحده.
bool hit(String call, String method, String suffix) {
  final parts = call.split(' ');
  return parts.length >= 2 && parts[0] == method && parts[1].endsWith(suffix);
}

void main() {
  late FakeAddonsServer srv;

  setUp(() {
    Api.token = 'test-token';
    MerchantApi.available = true;
    srv = FakeAddonsServer();
    Api.client = srv.client();
  });

  testWidgets('الإضافات: مجموعة جديدة', (t) async {
    await t.pumpWidget(const MaterialApp(locale: Locale('ar'), home: Scaffold(body: AddonsPage())));
    await t.pumpAndSettle();
    expect(find.text('الحجم'), findsOneWidget);
    expect(find.text('كبير'), findsOneWidget);
    expect(find.text('+10 ج.م'), findsOneWidget);

    await t.tap(find.text('مجموعة جديدة'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'الصوص');
    await t.tap(find.text('إضافة المجموعة'));
    await t.pumpAndSettle();

    final post = srv.calls.firstWhere((c) => hit(c, 'POST', '/modifier-groups'));
    expect(post.contains('الصوص'), isTrue);
    expect(find.text('الصوص'), findsOneWidget);
  });

  testWidgets('الإضافات: أقل عدد اختيارات مطلوب (min_select)', (t) async {
    await t.pumpWidget(const MaterialApp(locale: Locale('ar'), home: Scaffold(body: AddonsPage())));
    await t.pumpAndSettle();
    await t.tap(find.text('تعديل المجموعة'));
    await t.pumpAndSettle();
    // الأول = اسم المجموعة، التانى = أقل عدد اختيارات
    await t.enterText(find.byType(TextField).at(1), '1');
    await t.tap(find.text('حفظ'));
    await t.pumpAndSettle();

    final patch = srv.calls.firstWhere((c) => hit(c, 'PATCH', '/modifier-groups/g1'));
    expect(patch.contains('"min_select":1'), isTrue);
    expect(find.text('إجبارى • 1 اختيار'), findsOneWidget);
  });

  testWidgets('الإضافات: رقم أكبر من الخيارات المفعّلة ميتحفظش', (t) async {
    await t.pumpWidget(const MaterialApp(locale: Locale('ar'), home: Scaffold(body: AddonsPage())));
    await t.pumpAndSettle();
    await t.tap(find.text('تعديل المجموعة'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(1), '2');
    await t.tap(find.text('حفظ'));
    await t.pumpAndSettle();

    expect(find.text('الرقم أكبر من عدد الخيارات المفعّلة (1).'), findsOneWidget);
    expect(srv.calls.any((c) => hit(c, 'PATCH', '/modifier-groups/g1')), isFalse);
  });

  testWidgets('الإضافات: خيار جديد بسعره', (t) async {
    await t.pumpWidget(const MaterialApp(locale: Locale('ar'), home: Scaffold(body: AddonsPage())));
    await t.pumpAndSettle();
    await t.tap(find.text('خيار جديد'));
    await t.pumpAndSettle();
    // الأول = اسم الخيار، التانى = السعر
    await t.enterText(find.byType(TextField).at(0), 'وسط');
    await t.enterText(find.byType(TextField).at(1), '5');
    await t.tap(find.text('إضافة الخيار'));
    await t.pumpAndSettle();

    final post = srv.calls.firstWhere((c) => hit(c, 'POST', '/modifier-options'));
    expect(post.contains('"name":"وسط"'), isTrue);
    expect(post.contains('"price":5'), isTrue);
    expect(post.contains('"modifier_group_id":"g1"'), isTrue);
    expect(find.text('وسط'), findsOneWidget);
  });

  testWidgets('الإضافات: حذف خيار بعد تأكيد', (t) async {
    await t.pumpWidget(const MaterialApp(locale: Locale('ar'), home: Scaffold(body: AddonsPage())));
    await t.pumpAndSettle();
    await t.tap(find.text('حذف').first);
    await t.pumpAndSettle();
    expect(find.text('حذف خيار «كبير»؟'), findsOneWidget);
    await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('حذف')));
    await t.pumpAndSettle();

    expect(srv.calls.any((c) => hit(c, 'DELETE', '/modifier-options/o1')), isTrue);
    expect(find.text('كبير'), findsNothing);
  });

  testWidgets('ترتيب الأقسام: إنزال قسم لتحت بيعيد الترقيم', (t) async {
    await t.pumpWidget(const MaterialApp(locale: Locale('ar'), home: Scaffold(body: MenuPage())));
    await t.pumpAndSettle();

    // أول زرار «انزل تحت» = قسم المشويات
    await t.tap(find.byTooltip('انزل تحت').first);
    await t.pumpAndSettle();

    final patches = srv.calls.where((c) => hit(c, 'PATCH', '/categories/c1') || hit(c, 'PATCH', '/categories/c2')).toList();
    expect(patches.length, 2);
    // المشروبات بقت الأول (10) والمشويات التانى (20)
    expect(patches.any((c) => hit(c, 'PATCH', '/categories/c2') && c.contains('"sort_order":10')), isTrue);
    expect(patches.any((c) => hit(c, 'PATCH', '/categories/c1') && c.contains('"sort_order":20')), isTrue);
  });
}
