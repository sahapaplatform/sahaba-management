import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/features/ads/presentation/ads_page.dart';

/// رصيد الإعلانات رقم فلوس من السيرفر: لو الرد جاي من غير `balance` الشاشة
/// تقول «مش متاح» — مش «رصيد 0 ج.م» اللي معناها إن الرصيد اتحسب وطلع صفر.
http.Client _client(Map<String, dynamic> ads) => MockClient((req) async {
      final p = req.url.path;
      if (p.endsWith('/ads')) {
        return http.Response.bytes(
            utf8.encode(jsonEncode(ads)), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }
      return http.Response.bytes(utf8.encode(jsonEncode({'ok': true})), 200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });

Map<String, dynamic> _ads({bool withBalance = true}) => {
      'enabled': true,
      'daily_price': 15,
      'all_daily_price': 40,
      'min_days': 3,
      'block_title': 'مطاعم مميزة',
      if (withBalance) 'balance': 250.0,
      'categories': <Map<String, dynamic>>[],
      'campaigns': <Map<String, dynamic>>[],
      'requests': <Map<String, dynamic>>[],
    };

Future<void> _pump(WidgetTester t, Map<String, dynamic> ads) async {
  Api.token = 'test-token';
  MerchantApi.available = true;
  Api.client = _client(ads);
  await t.pumpWidget(const MaterialApp(
    locale: Locale('ar'),
    home: Scaffold(body: AdsPage()),
  ));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async => initializeDateFormatting('ar', null));

  testWidgets('رصيد ناقص: «مش متاح» مش صفر', (t) async {
    await _pump(t, _ads(withBalance: false));

    expect(find.text('الرصيد: مش متاح'), findsOneWidget);
    expect(find.textContaining('رصيد 0'), findsNothing);
  });

  testWidgets('رصيد موجود: بيتعرض زي ما السيرفر بعته', (t) async {
    await _pump(t, _ads());

    expect(find.textContaining('رصيد'), findsWidgets);
    expect(find.textContaining('250'), findsWidgets);
    expect(find.text('الرصيد: مش متاح'), findsNothing);
  });
}
