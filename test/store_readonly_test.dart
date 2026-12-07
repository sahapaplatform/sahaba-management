import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/data/store_repo.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/features/store/presentation/store_page.dart';

/// سيرفر وهمى بيرد ببيانات متجر واحدة، وبيسجّل كل نداء بيتعمل عشان نتأكد
/// إن الشاشة مابتبعتش أى تعديل.
class StoreServer {
  final calls = <String>[];
  final store = <String, dynamic>{
    'id': 'r1',
    'name': 'برجر لاب',
    'slug': 'burger-lab',
    'phone': '01001234567',
    'address': 'سموحة، الإسكندرية',
    'store_type': 'مطاعم',
    'is_published': true,
    'is_accepting_orders': false,
  };

  http.Client client() => MockClient((req) async {
        calls.add('${req.method} ${req.url.path}');
        if (req.method == 'GET' && req.url.path.endsWith('/store')) {
          return _json({'store': store}, 200);
        }
        if (req.method == 'PATCH' && req.url.path.endsWith('/store')) {
          return _json({'error': 'ADMIN_ONLY_FIELD'}, 403);
        }
        return _json({'error': 'NOT_FOUND'}, 404);
      });

  http.Response _json(Object j, int code) => http.Response.bytes(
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

  setUp(() {
    Api.token = 'test-token';
    MerchantApi.available = true;
    StoreRepo.i.reset();
    srv = StoreServer();
    Api.client = srv.client();
  });

  testWidgets('بيانات المتجر بتظهر للتاجر قراءة بس', (t) async {
    await _pump(t);
    expect(find.text('برجر لاب'), findsOneWidget);
    expect(find.text('01001234567'), findsOneWidget);
    expect(find.text('سموحة، الإسكندرية'), findsOneWidget);
    expect(find.text('التعديل من إدارة سحابة بس. محتاج تغيّر حاجة؟ كلّم الدعم.'),
        findsOneWidget);
  });

  testWidgets('مفيش حقول تعديل ولا زرار حفظ ولا أى تعديل بيتبعت', (t) async {
    await _pump(t);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('حفظ'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    expect(srv.calls.any((c) => c.startsWith('PATCH')), isFalse);
  });

  testWidgets('الحالة بتعرض قيم السيرفر', (t) async {
    await _pump(t);
    expect(find.text('/burger-lab'), findsOneWidget);
    expect(find.text('أيوة'), findsOneWidget); // مفتوح للعملاء
    expect(find.text('لأ'), findsOneWidget); // بيستقبل طلبات
  });
}
