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

  /// لو متظبط، POST /ads/request بيرجع الخطأ ده بدل ما ينشئ حملة.
  /// failStatus = -1 معناه انقطاع نت (مفيش رد أصلاً).
  int? failStatus;
  String? failCode;
  String? failMessage;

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
          if (failStatus == -1) throw http.ClientException('network down');
          if (failStatus != null) {
            return _ok({
              'error': failCode,
              if (failMessage != null) 'message': failMessage,
            }, failStatus!);
          }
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

  Future<void> submitExpecting(WidgetTester t, String expected) async {
    await _openSheet(t);
    await t.tap(find.text('ابعت الطلب'));
    await t.pumpAndSettle();
    expect(find.text(expected), findsOneWidget);
    // الفورم فضل مفتوح، فالتاجر يقدر يصلّح ويبعت تانى
    expect(find.text('ابعت الطلب'), findsOneWidget);
  }

  testWidgets('ADS_NOT_ENABLED: رسالة عربية واضحة مش فشل ساكت', (t) async {
    srv.failStatus = 409;
    srv.failCode = 'ADS_NOT_ENABLED';
    await submitExpecting(t, 'الإعلانات مش مفعّلة لمتجرك، كلّم الدعم.');
    expect(srv.campaigns, isEmpty);
    expect(find.text('مفيش طلبات'), findsOneWidget);
  });

  testWidgets('المتجر الموقوف: بنعرض رسالة السيرفر نفسها', (t) async {
    srv.failStatus = 403;
    srv.failCode = 'STORE_DEACTIVATED';
    srv.failMessage = 'المتجر موقوف حاليًا عن العمل، مش هيستقبل طلبات. تواصل مع الدعم.';
    await submitExpecting(
        t, 'المتجر موقوف حاليًا عن العمل، مش هيستقبل طلبات. تواصل مع الدعم.');
  });

  testWidgets('كود مش معروف من غير رسالة: بنعرض الكود بدل «حدث خطأ»', (t) async {
    srv.failStatus = 409;
    srv.failCode = 'SOMETHING_NEW';
    await submitExpecting(t, 'مقدرناش نبعت الطلب (كود الخطأ: SOMETHING_NEW)');
  });

  testWidgets('انقطاع نت: رسالة عامة مفهومة', (t) async {
    srv.failStatus = -1;
    await submitExpecting(t, 'مقدرناش نبعت الطلب، اتأكد من النت وجرّب تاني');
  });

  test('كل كود معروف ليه رسالته', () {
    String msg(String code, [int status = 400, String? server]) =>
        adsRequestError(ApiError(status, code, server));
    expect(msg('ADS_NOT_ENABLED', 409), 'الإعلانات مش مفعّلة لمتجرك، كلّم الدعم.');
    expect(msg('ACCOUNT_EXPIRED', 403),
        'اشتراك المتجر منتهى، جدّده الأول وبعدها ابعت طلب إعلان.');
    expect(msg('ACCOUNT_DUE', 403),
        'عليك مستحقات متأخرة، سدّدها الأول وبعدها ابعت طلب إعلان.');
    expect(msg('ADS_MIN_DAYS', 422), 'عدد الأيام أقل من الحد الأدنى اللى بتقبله المنصة.');
    expect(msg('CATEGORY_NOT_FOR_STORE', 422),
        'التصنيف اللى اخترته مش تابع لمتجرك، اختار تصنيف تانى.');
    expect(msg('CATEGORY_NOT_FOUND', 404),
        'التصنيف اللى اخترته مش موجود، اختار تصنيف تانى.');
    expect(msg('INVALID_REQUEST', 400),
        'البيانات مش مظبوطة، راجع عدد الأيام والتصنيف وجرّب تانى.');
    expect(msg('TOO_MANY_ATTEMPTS', 429), 'حاولت كتير فى وقت قصير، استنى شوية وجرّب تانى.');
    expect(msg('UNAUTHENTICATED', 401), 'الجلسة انتهت، سجّل دخول تانى.');
    expect(msg('INTERNAL', 500), 'السيرفر مشغول، جرّب بعد شوية.');
    // السيرفر بعت رسالة عربية: بنستخدمها زى ما هى
    expect(msg('STORE_ACCOUNTS_HIDDEN', 403, 'كارت الحسابات متوقف للمتجر ده.'),
        'كارت الحسابات متوقف للمتجر ده.');
    // مش ApiError (نت مقطوع)
    expect(adsRequestError(Exception('x')),
        'مقدرناش نبعت الطلب، اتأكد من النت وجرّب تاني');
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
