import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/features/ads/presentation/ads_page.dart';

/// سيرفر وهمى بيرد بنفس شكل GET/POST merchant/ads من الدالة الحقيقية.
class AdsFakeServer {
  final calls = <String>[];
  final campaigns = <Map<String, dynamic>>[];

  http.Client client() => MockClient((req) async {
        final p = req.url.path;
        calls.add('${req.method} $p ${req.body}');
        if (req.method == 'GET' && p.endsWith('/ads')) {
          return _ok({
            'enabled': true,
            'daily_price': 15,
            'all_daily_price': 40,
            'min_days': 3,
            'block_title': 'مطاعم مميزة',
            'balance': 0,
            'categories': [
              {'id': 'c1', 'name': 'برجر', 'daily_price': 22},
              {'id': 'c2', 'name': 'مشاوى', 'daily_price': null},
            ],
            'campaigns': campaigns,
            'requests': campaigns.where((c) => c['status'] == 'pending').toList(),
          });
        }
        if (req.method == 'POST' && p.endsWith('/ads/request')) {
          final body = Map<String, dynamic>.from(jsonDecode(req.body) as Map);
          final c = <String, dynamic>{
            'id': 'k1',
            'category_id': body['category_id'],
            'category_name': body['category_id'] == null
                ? null
                : (body['category_id'] == 'c1' ? 'برجر' : 'مشاوى'),
            'days': body['days'],
            'status': 'pending',
            'created_at': '2026-12-07T06:00:00Z',
          };
          campaigns.add(c);
          return _ok({'campaign': c}, 201);
        }
        return _ok({'error': 'NOT_FOUND'}, 404);
      });

  http.Response _ok(Object j, [int code = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(j)), code,
      headers: {'content-type': 'application/json'});
}

Future<void> _openSheet(WidgetTester t) async {
  await t.pumpWidget(const MaterialApp(
    locale: Locale('ar'),
    home: Scaffold(body: AdsPage()),
  ));
  await t.pumpAndSettle();
  await t.tap(find.widgetWithText(FilledButton, 'طلب إعلان'));
  await t.pumpAndSettle();
}

String _requestCall(AdsFakeServer s) =>
    s.calls.firstWhere((c) => c.startsWith('POST ') && c.contains('/ads/request'));

void main() {
  late AdsFakeServer srv;

  setUpAll(() async => initializeDateFormatting('ar', null));

  setUp(() {
    Api.token = 'test-token';
    MerchantApi.available = true;
    srv = AdsFakeServer();
    Api.client = srv.client();
  });

  testWidgets('الفورم بيفتح على «كل التصنيفات» وبيبعت category_id = null', (t) async {
    await _openSheet(t);

    expect(find.text('كل التصنيفات'), findsOneWidget);
    expect(find.text('برجر'), findsNothing);

    await t.tap(find.text('ابعت الطلب'));
    await t.pumpAndSettle();

    final post = _requestCall(srv);
    expect(post.contains('"category_id":null'), isTrue);
    expect(post.contains('"days":7'), isTrue);
    // الطلب رجع من السيرفر وظهر فى قايمة الطلبات باسم «كل التصنيفات»
    expect(find.text('كل التصنيفات'), findsWidgets);
  });

  testWidgets('اختيار تصنيف معيّن بيتبعت بالـid بتاعه', (t) async {
    await _openSheet(t);

    await t.tap(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('برجر').last);
    await t.pumpAndSettle();

    await t.tap(find.text('ابعت الطلب'));
    await t.pumpAndSettle();

    final post = _requestCall(srv);
    expect(post.contains('"category_id":"c1"'), isTrue);
    expect(post.contains('"category_id":null'), isFalse);
  });

  testWidgets('الإجمالى بيظهر قبل الإرسال: «كل التصنيفات» ٤٠ × ٧ = ٢٨٠', (t) async {
    await _openSheet(t);
    expect(find.byKey(const Key('ad-total')), findsOneWidget);
    expect(find.textContaining('الإجمالى 280 ج.م'), findsOneWidget);
    expect(find.textContaining('سعر اليوم 40 ج.م'), findsOneWidget);
    // مفيش طلب اتبعت لحد دلوقتى
    expect(srv.calls.where((c) => c.startsWith('POST ')), isEmpty);
  });

  testWidgets('تصنيف له سعر: برجر ٢٢ × ٧ = ١٥٤، وتغيير الأيام بيحدّث الإجمالى', (t) async {
    await _openSheet(t);
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('برجر').last);
    await t.pumpAndSettle();
    expect(find.textContaining('سعر اليوم 22 ج.م'), findsOneWidget);
    expect(find.textContaining('الإجمالى 154 ج.م'), findsOneWidget);

    await t.enterText(find.byType(TextField).first, '10');
    await t.pumpAndSettle();
    expect(find.textContaining('الإجمالى 220 ج.م'), findsOneWidget);
  });

  testWidgets('تصنيف من غير سعر بيرجع للسعر العام: مشاوى ١٥ × ٧ = ١٠٥', (t) async {
    await _openSheet(t);
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('مشاوى').last);
    await t.pumpAndSettle();
    expect(find.textContaining('سعر اليوم 15 ج.م'), findsOneWidget);
    expect(find.textContaining('الإجمالى 105 ج.م'), findsOneWidget);
  });

  test('adDailyPrice: نفس ترتيب الحل (تصنيف ثم العام، والكل ثم العام)', () {
    final d = {
      'daily_price': 15,
      'all_daily_price': 40,
      'categories': [
        {'id': 'c1', 'daily_price': 22},
        {'id': 'c2', 'daily_price': null},
      ],
    };
    expect(adDailyPrice(d, null), 40);
    expect(adDailyPrice(d, 'c1'), 22);
    expect(adDailyPrice(d, 'c2'), 15);
    expect(adDailyPrice(d, 'zzz'), 15);
    expect(adDailyPrice({'daily_price': 15}, null), 15);
    expect(adDailyPrice({}, null), isNull);
  });
}
