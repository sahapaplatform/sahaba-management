import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/data/store_repo.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/features/store/presentation/store_page.dart';

/// سيرفر وهمى بيرد بشكل دالة `merchant` الحقيقية، وبيقبل تعبئة خانة فاضية بس
/// وبيرفض أى تعديل على خانة مليانة (نفس قاعدة السيرفر).
class StoreServer {
  StoreServer({Map<String, dynamic>? store, this.supportWhatsapp = ''})
      : store = <String, dynamic>{
          'id': 'r1',
          'slug': 'burger-lab',
          'name': 'برجر لاب',
          'phone': '01001234567',
          'address': 'سموحة، الإسكندرية',
          'store_type': 'مطاعم',
          'is_published': true,
          'is_accepting_orders': false,
          ...?store,
        };

  final calls = <String>[];
  final Map<String, dynamic> store;
  final String supportWhatsapp;

  http.Client client() => MockClient((req) async {
        calls.add('${req.method} ${req.url.path} ${req.body}');
        if (req.method == 'GET' && req.url.path.endsWith('/store')) {
          return _json({'store': store});
        }
        if (req.method == 'GET' && req.url.path.endsWith('/account')) {
          return _json({
            'support_whatsapp': supportWhatsapp,
            'expired': false,
            'due': false,
            'balance': 0,
          });
        }
        if (req.method == 'PATCH' && req.url.path.endsWith('/store')) {
          final b = Map<String, dynamic>.from(jsonDecode(req.body) as Map);
          for (final k in const ['name', 'phone', 'address']) {
            if (!b.containsKey(k)) continue;
            if ('${store[k] ?? ''}'.trim().isNotEmpty) {
              return _json({'error': 'ADMIN_ONLY_FIELD'}, 403);
            }
            store[k] = b[k];
          }
          return _json({'store': store});
        }
        return _json({'error': 'NOT_FOUND'}, 404);
      });

  http.Response _json(Object j, [int code = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(j)), code,
      headers: {'content-type': 'application/json'});
}

Future<void> _pump(WidgetTester t) async {
  await t.pumpWidget(const MaterialApp(
    locale: Locale('ar'),
    home: Scaffold(body: StorePage()),
  ));
  await t.pumpAndSettle();
}

void main() {
  late StoreServer srv;

  void start(StoreServer s) {
    srv = s;
    Api.token = 'test-token';
    MerchantApi.available = true;
    StoreRepo.i.reset();
    Api.client = s.client();
  }

  setUp(() => start(StoreServer()));

  testWidgets('البيانات الكاملة بتظهر قراءة بس ومفيش أى تعديل', (t) async {
    await _pump(t);
    expect(find.text('برجر لاب'), findsOneWidget);
    expect(find.text('01001234567'), findsOneWidget);
    expect(find.text('سموحة، الإسكندرية'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('حفظ'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    expect(srv.calls.any((c) => c.startsWith('PATCH')), isFalse);
  });

  testWidgets('رابط المنيو مابيظهرش للمتجر خالص', (t) async {
    await _pump(t);
    expect(find.text('رابط المنيو'), findsNothing);
    expect(find.textContaining('burger-lab'), findsNothing);
  });

  testWidgets('بلوك الحالة فاضل فيه التصنيف والفتح والطلبات', (t) async {
    await _pump(t);
    expect(find.text('الحالة'), findsOneWidget);
    expect(find.text('التصنيف'), findsOneWidget);
    expect(find.text('مطاعم'), findsOneWidget);
    expect(find.text('مفتوح للعملاء'), findsOneWidget);
    expect(find.text('بيستقبل طلبات'), findsOneWidget);
    expect(find.text('أيوة'), findsOneWidget);
    expect(find.text('لأ'), findsOneWidget);
  });

  testWidgets('لو اللوحة مش متاحة: مفيش رابط منيو فى الكارت البديل', (t) async {
    MerchantApi.available = false;
    await _pump(t);
    expect(find.text('اسم المتجر'), findsOneWidget);
    expect(find.text('رابط المنيو'), findsNothing);
    expect(find.textContaining('burger-lab'), findsNothing);
  });

  testWidgets('الخانة الفاضية بس بتتفتح للتعبئة', (t) async {
    start(StoreServer(store: {'phone': null}));
    await _pump(t);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('حفظ'), findsOneWidget);
    // الاسم والعنوان صفوف قراءة عادى
    expect(find.text('برجر لاب'), findsOneWidget);
    expect(find.text('سموحة، الإسكندرية'), findsOneWidget);
  });

  testWidgets('تعبئة تليفون فاضى بتتبعت لوحدها وتظهر', (t) async {
    start(StoreServer(store: {'phone': ''}));
    await _pump(t);
    await t.enterText(find.byType(TextField), '01112223344');
    await t.tap(find.text('حفظ'));
    await t.pumpAndSettle();

    final patches = srv.calls.where((c) => c.startsWith('PATCH')).toList();
    expect(patches, hasLength(1));
    expect(patches.single.contains('"phone":"01112223344"'), isTrue);
    expect(patches.single.contains('"name"'), isFalse);
    expect(patches.single.contains('"address"'), isFalse);
    expect(find.text('01112223344'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('خانة مليانة مابتتبعتش حتى لو فيه خانة تانية ناقصة', (t) async {
    start(StoreServer(store: {'address': null}));
    await _pump(t);
    await t.enterText(find.byType(TextField), 'العجمى، الإسكندرية');
    await t.tap(find.text('حفظ'));
    await t.pumpAndSettle();

    final patch = srv.calls.firstWhere((c) => c.startsWith('PATCH'));
    expect(patch.contains('"address"'), isTrue);
    expect(patch.contains('"name"'), isFalse);
    expect(patch.contains('"phone"'), isFalse);
  });

  testWidgets('زرار واتساب بيظهر لما رقم الدعم متظبط', (t) async {
    start(StoreServer(supportWhatsapp: '+20 100 000 0000'));
    await _pump(t);
    expect(find.text('كلّم الدعم'), findsOneWidget);
    expect(find.text('التعديل من إدارة سحابة بس.'), findsOneWidget);
  });

  testWidgets('من غير رقم دعم: نص بس ومفيش زرار', (t) async {
    await _pump(t);
    expect(find.text('كلّم الدعم'), findsNothing);
    expect(find.text('التعديل من إدارة سحابة بس.'), findsOneWidget);
  });
}
