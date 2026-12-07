import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/data/store_repo.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/features/subscription/presentation/subscription_page.dart';

/// «طلبات اتسلمت الشهر ده» بييجي من `merchant/account` في المفتاح
/// `delivered_orders`. باج ٢٠٢٦-١٢-٠٨: الخريطة اللي كارت الحسابات بيقرا منها
/// (`StoreRepo.billing`) كانت مابنقلة المفتاح، فالشاشة كانت بتقع على `?? 0`
/// وتقول ٠ والمتجر عنده ٣٨ طلب متسلّم. الصفر الكذّاب أسوأ من رسالة فشل.

Map<String, dynamic> _account({bool withDelivered = true}) => {
      'subscription': {
        'plan_name': 'باقة ٥٪',
        'status': 'active',
        'starts_at': '2026-12-01T00:00:00Z',
        'ends_at': '2026-12-31T00:00:00Z',
      },
      'balance': 0,
      'month_total': 0,
      'due': false,
      'expired': false,
      'debt': 0,
      'debt_limit': 500,
      'debt_over_limit': false,
      'grace_days_left': 0,
      'month_totals': {'commission': 0.0},
      if (withDelivered) 'delivered_orders': 38,
    };

http.Response _json(Object j) => http.Response.bytes(
    utf8.encode(jsonEncode(j)), 200,
    headers: {'content-type': 'application/json'});

http.Client _client(Map<String, dynamic> account) => MockClient((req) async {
      final p = req.url.path;
      if (p.endsWith('/account')) return _json(account);
      if (p.endsWith('/store')) {
        return _json({
          'store': {
            'id': 'r1',
            'slug': 'test-store',
            'name': 'متجر اختبار',
            'is_published': true,
            'is_accepting_orders': true,
          }
        });
      }
      if (p.endsWith('/orders')) return _json({'orders': []});
      return _json({'ok': true});
    });

void _start(Map<String, dynamic> account) {
  Api.token = 'test-token';
  MerchantApi.available = true;
  StoreRepo.i.reset();
  Api.client = _client(account);
}

Future<void> _pump(WidgetTester t) async {
  await t.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      home: const Scaffold(body: SubscriptionPage())));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async => initializeDateFormatting('ar', null));

  testWidgets('الرقم اللي السيرفر بيرجّعه هو اللي بيتعرض، مش صفر', (t) async {
    _start(_account());
    await _pump(t);

    expect(find.text('طلبات اتسلمت الشهر ده: 38'), findsOneWidget);
    expect(find.text('طلبات اتسلمت الشهر ده: 0'), findsNothing);
  });

  testWidgets('سيرفر من غير المفتاح: «مش متاح» بدل صفر كذّاب', (t) async {
    _start(_account(withDelivered: false));
    await _pump(t);

    expect(find.text('طلبات اتسلمت الشهر ده: مش متاح'), findsOneWidget);
  });

  test('الخريطة بتنقل حقول الكارت من رد السيرفر بالاسم', () async {
    _start(_account());
    await StoreRepo.i.loadAccounts();

    final b = StoreRepo.i.billing!;
    expect(b['delivered_orders'], 38);
    expect(b['month_totals'], isA<Map>());
    // الحقول اللي الكارت بيقراها وبتيجي من نفس النداء.
    for (final k in [
      'balance',
      'month_total',
      'due',
      'expired',
      'debt',
      'debt_limit',
      'debt_over_limit',
      'grace_days_left',
      'delivered_orders',
      'month_totals',
      'payments_total',
      'carried_total',
      'net_after_payments',
    ]) {
      expect(b.containsKey(k), isTrue, reason: 'المفتاح $k ناقص من الخريطة');
    }
  });
}
