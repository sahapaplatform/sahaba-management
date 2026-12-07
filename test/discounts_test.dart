import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/data/store_repo.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/features/discounts/presentation/discounts_page.dart';

/// الخصومات من لوحة التاجر: التاجر بيعمل خصم وبيسرى على طول من غير موافقة،
/// والمنصة بتشوفه وتقدر توقفه. الشاشة بتقرا من merchant/discounts وبتكتب فيه.
class FakeDiscountsServer {
  final rows = <Map<String, dynamic>>[
    {
      'id': 'd1',
      'title': 'خصم على البرجر',
      'discount_type': 'percentage',
      'discount_value': 20,
      'is_active': true,
      'funded_by': 'restaurant',
      'min_order_amount': null,
      'max_discount_amount': null,
    },
    {
      'id': 'd2',
      'title': 'خصم المنصة',
      'discount_type': 'fixed_amount',
      'discount_value': 15,
      'is_active': true,
      'funded_by': 'platform',
      'min_order_amount': 100,
      'max_discount_amount': null,
    },
  ];
  final menu = <Map<String, dynamic>>[
    {
      'id': 'c1',
      'name': 'برجر',
      'items': <Map<String, dynamic>>[
        {'id': 'i1', 'name': 'كلاسيك برجر', 'price': 50},
        {'id': 'i2', 'name': 'تشيز برجر', 'price': 65},
      ],
    },
  ];
  final calls = <String>[];
  int _seq = 10;

  http.Client client() => MockClient((req) async {
        final p = req.url.path;
        final body = req.body.isEmpty
            ? <String, dynamic>{}
            : Map<String, dynamic>.from(jsonDecode(req.body) as Map);
        calls.add('${req.method} $p ${req.body}');
        if (req.method == 'GET' && p.endsWith('/discounts')) return _ok({'discounts': rows});
        if (req.method == 'GET' && p.endsWith('/menu')) return _ok({'categories': menu});
        if (req.method == 'POST' && p.endsWith('/discounts')) {
          final r = <String, dynamic>{
            'id': 'd${_seq++}',
            ...body,
            'is_active': true,
            'funded_by': 'restaurant',
          };
          rows.add(r);
          return _ok({'discount': r}, 201);
        }
        if (req.method == 'PATCH' && p.contains('/discounts/')) {
          final id = p.split('/').last;
          final r = rows.firstWhere((x) => x['id'] == id);
          r.addAll(body);
          return _ok({'discount': r});
        }
        if (req.method == 'DELETE' && p.contains('/discounts/')) {
          final id = p.split('/').last;
          rows.removeWhere((x) => x['id'] == id);
          return _ok({'deleted': true, 'id': id});
        }
        return _ok({'discounts': rows});
      });

  http.Response _ok(Object j, [int code = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(j)), code,
      headers: {'content-type': 'application/json'});
}

Future<void> _pump(WidgetTester t) async {
  await t.pumpWidget(const MaterialApp(
    locale: Locale('ar'),
    home: Scaffold(body: DiscountsPage()),
  ));
  await t.pumpAndSettle();
}

void main() {
  late FakeDiscountsServer srv;

  setUp(() {
    Api.token = 'test-token';
    MerchantApi.available = true;
    StoreRepo.i.discounts = [];
    StoreRepo.i.menu = [];
    StoreRepo.i.discountsError = false;
    srv = FakeDiscountsServer();
    Api.client = srv.client();
  });

  testWidgets('قايمة الخصومات بتظهر بالعنوان والنوع والمصدر', (t) async {
    await _pump(t);
    expect(find.text('خصم على البرجر'), findsOneWidget);
    expect(find.text('خصم المنصة'), findsOneWidget);
    expect(find.textContaining('خصم 20%'), findsOneWidget);
    // الخصم الممول من المنصة بيبان إنه مش من المتجر
    expect(find.textContaining('من المنصة'), findsOneWidget);
  });

  testWidgets('خصم جديد بيتبعت على طول من غير موافقة', (t) async {
    await _pump(t);
    await t.tap(find.text('خصم جديد'));
    await t.pumpAndSettle();

    await t.enterText(find.byType(TextField).first, 'خصم على الكل');
    await t.enterText(find.byType(TextField).at(1), '25');
    await t.tap(find.text('تشغيل الخصم'));
    await t.pumpAndSettle();

    final post = srv.calls.firstWhere((c) => c.startsWith('POST ') && c.contains('/discounts'));
    expect(post.contains('"title":"خصم على الكل"'), isTrue);
    expect(post.contains('"discount_type":"percentage"'), isTrue);
    expect(post.contains('"discount_value":25'), isTrue);
    // funded_by مابيتبعتش من اللوحة — السيرفر بيثبتها على المتجر
    expect(post.contains('funded_by'), isFalse);
    expect(find.text('خصم على الكل'), findsOneWidget);
  });

  testWidgets('إيقاف خصم بيبعت is_active=false', (t) async {
    await _pump(t);
    await t.tap(find.byType(Switch).first);
    await t.pumpAndSettle();
    final patch = srv.calls.firstWhere((c) => c.startsWith('PATCH ') && c.contains('/discounts/d1'));
    expect(patch.contains('"is_active":false'), isTrue);
  });

  testWidgets('مسح خصم بعد تأكيد', (t) async {
    await _pump(t);
    await t.tap(find.byTooltip('مسح الخصم').first);
    await t.pumpAndSettle();
    await t.tap(find.text('مسح الخصم'));
    await t.pumpAndSettle();
    expect(srv.calls.any((c) => c.startsWith('DELETE ') && c.contains('/discounts/d1')), isTrue);
    expect(find.text('خصم على البرجر'), findsNothing);
  });

  testWidgets('خصم على أصناف مختارة بيتبعت كـmenu_item_ids', (t) async {
    await _pump(t);
    await t.tap(find.text('خصم جديد'));
    await t.pumpAndSettle();

    await t.enterText(find.byType(TextField).first, 'خصم على البرجر');
    await t.enterText(find.byType(TextField).at(1), '10');
    await t.tap(find.text('أصناف مختارة'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('كلاسيك برجر'));
    await t.pumpAndSettle();
    await t.tap(find.text('كلاسيك برجر'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('تشغيل الخصم'));
    await t.pumpAndSettle();
    await t.tap(find.text('تشغيل الخصم'));
    await t.pumpAndSettle();

    final post = srv.calls.firstWhere((c) => c.startsWith('POST ') && c.contains('/discounts'));
    expect(post.contains('"menu_item_ids":"i1"'), isTrue);
  });

  testWidgets('أصناف مختارة من غير اختيار مابتتبعتش', (t) async {
    await _pump(t);
    await t.tap(find.text('خصم جديد'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'خصم فاضي');
    await t.enterText(find.byType(TextField).at(1), '10');
    await t.tap(find.text('أصناف مختارة'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('تشغيل الخصم'));
    await t.pumpAndSettle();
    await t.tap(find.text('تشغيل الخصم'));
    await t.pumpAndSettle();

    expect(find.textContaining('اختار صنف واحد على الأقل'), findsOneWidget);
    expect(srv.calls.any((c) => c.startsWith('POST ')), isFalse);
  });

  testWidgets('الخصم على المنيو كله بيتبعت من غير menu_item_ids', (t) async {
    await _pump(t);
    await t.tap(find.text('خصم جديد'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'خصم الكل');
    await t.enterText(find.byType(TextField).at(1), '15');
    await t.tap(find.text('تشغيل الخصم'));
    await t.pumpAndSettle();
    final post = srv.calls.firstWhere((c) => c.startsWith('POST ') && c.contains('/discounts'));
    expect(post.contains('"menu_item_ids":null'), isTrue);
    // الخصم من غير تاريخ نهاية بيتسجل null — بيتوقف من مفتاح الإيقاف
    expect(post.contains('"ends_at":null'), isTrue);
  });

  testWidgets('خصم من غير عنوان بيظهر بعنوان مقروء مش null', (t) async {
    srv.rows.add({
      'id': 'd3',
      'title': null,
      'discount_type': 'percentage',
      'discount_value': 25,
      'is_active': true,
      'funded_by': 'restaurant',
    });
    srv.rows.add({
      'id': 'd4',
      'title': '   ',
      'discount_type': 'fixed_amount',
      'discount_value': 50,
      'is_active': true,
      'funded_by': 'platform',
      'min_order_amount': 200,
    });
    await _pump(t);

    // ولا كلمة null فى الشاشة
    expect(find.textContaining('null'), findsNothing);
    // والعنوان بيتكوّن من نوع الخصم وقيمته، ومابيتكررش تحت
    expect(find.text('خصم 25%'), findsOneWidget);
    expect(find.text('خصم 50 ج.م'), findsOneWidget);
    expect(find.text('حد أدنى 200 ج.م • من المنصة'), findsOneWidget);
    expect(find.textContaining('خصم 50 ج.م •'), findsNothing);

    // ونفس العنوان بيتقال فى تأكيد المسح
    await t.tap(find.byTooltip('مسح الخصم').at(2));
    await t.pumpAndSettle();
    expect(find.text('مسح خصم «خصم 25%»؟'), findsOneWidget);
  });

  testWidgets('تاريخ البداية بيروح على «من» والنهاية على «لحد»', (t) async {
    final now = DateTime.now();
    final iso =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    await _pump(t);
    await t.tap(find.text('خصم جديد'));
    await t.pumpAndSettle();

    await t.ensureVisible(find.text('من مفتوح'));
    await t.pumpAndSettle();
    await t.tap(find.text('من مفتوح'));
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: find.byType(DatePickerDialog), matching: find.byType(TextButton)).last);
    await t.pumpAndSettle();

    expect(find.text('من $iso'), findsOneWidget);
    expect(find.text('لحد مفتوح'), findsOneWidget);

    await t.ensureVisible(find.text('لحد مفتوح'));
    await t.pumpAndSettle();
    await t.tap(find.text('لحد مفتوح'));
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: find.byType(DatePickerDialog), matching: find.byType(TextButton)).last);
    await t.pumpAndSettle();

    expect(find.text('من $iso'), findsOneWidget);
    expect(find.text('لحد $iso'), findsOneWidget);
  });
}
