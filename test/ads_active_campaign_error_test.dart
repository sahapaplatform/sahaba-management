import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/features/ads/presentation/ads_page.dart';

/// 409 ACTIVE_CAMPAIGN_EXISTS: المنصة بتسمح بحملة شغالة واحدة، فالطلب الجديد
/// بيرجع 409. التاجر لازم يقرا سبب عربي واضح — مش «كود الخطأ: ACTIVE_CAMPAIGN_EXISTS».
http.Client _client() => MockClient((req) async {
      final p = req.url.path;
      if (req.method == 'GET' && p.endsWith('/ads')) {
        return _json({
          'enabled': true,
          'daily_price': 15,
          'all_daily_price': 40,
          'min_days': 3,
          'balance': 375.0,
          'categories': <Map<String, dynamic>>[],
          'campaigns': [
            {
              'id': 'c1',
              'status': 'active',
              'days_purchased': 10,
              'days_used': 1,
              'category_name': 'مشاوي',
              'starts_at': '2026-12-07T08:09:44.277Z',
              'ends_at': '2026-12-17T08:09:44.277Z',
            },
          ],
          'requests': <Map<String, dynamic>>[],
        });
      }
      if (req.method == 'POST' && p.endsWith('/ads/request')) {
        return _json({'error': 'ACTIVE_CAMPAIGN_EXISTS'}, 409);
      }
      return _json({'ok': true});
    });

http.Response _json(Object j, [int code = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(j)), code,
    headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  setUpAll(() async => initializeDateFormatting('ar', null));

  testWidgets('409 ACTIVE_CAMPAIGN_EXISTS: رسالة عربية واضحة', (t) async {
    Api.token = 'test-token';
    MerchantApi.available = true;
    Api.client = _client();
    await t.pumpWidget(const MaterialApp(
      locale: Locale('ar'),
      home: Scaffold(body: AdsPage()),
    ));
    await t.pumpAndSettle();

    await t.tap(find.widgetWithText(FilledButton, 'طلب إعلان'));
    await t.pumpAndSettle();
    await t.tap(find.text('ابعت الطلب'));
    await t.pumpAndSettle();

    expect(
        find.text(
            'عندك حملة إعلانية شغالة بالفعل. استنى لما تخلص وبعدها ابعت طلب جديد.'),
        findsOneWidget);
    expect(find.textContaining('ACTIVE_CAMPAIGN_EXISTS'), findsNothing);
  });
}
