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

/// قسم «حسابك مع سحابة» (طلب أحمد ٩ ديسمبر ٢٠٢٦): العمولة ورسوم البوابة
/// ومصروف الإعلانات وقيود كل أوردر. كل رقم جاي من `merchant/billing` زي ما هو.

Map<String, dynamic> _account() => {
      'subscription': {
        'plan_name': 'باقة ٣٪',
        'status': 'active',
        'starts_at': '2026-12-01T00:00:00Z',
        'ends_at': '2026-12-31T00:00:00Z',
        'commission_percent': 3,
        'fixed_fee_per_order': 2.5,
      },
      'balance': 250.5,
      'month_total': 90,
      'delivered_orders': 12,
      'debt': 0,
      'debt_limit': 500,
      'debt_over_limit': false,
      'grace_days_left': 0,
      'month_totals': {'commission': 60.0, 'payment_fee': 15.0},
    };

Map<String, dynamic> _billing() => {
      'month': '2026-12-01',
      'months': [
        {'month': '2026-12', 'total': 135.0},
      ],
      'entries': [
        {
          'period_month': '2026-12-01',
          'kind': 'commission',
          'amount': 120.0,
          'order_number': 326,
          'created_at': '2026-12-06T10:00:00Z',
        },
      ],
      'entries_total': 1,
      'commission_total': 60.0,
      'fixed_fee_total': 0,
      'gateway_total': 15.0,
      'electronic_orders': 4,
      'ads_spent_month': 0,
      'ads_charge_days': 0,
      'order_charges': [
        {'order_number': 326, 'commission': 45.0, 'gateway': 15.0, 'total': 60.0},
        {'order_number': 331, 'commission': 15.0, 'gateway': 0, 'total': 15.0},
      ],
    };

http.Response _json(Object j) => http.Response.bytes(
    utf8.encode(jsonEncode(j)), 200,
    headers: {'content-type': 'application/json'});

http.Client _client({Map<String, dynamic>? billing}) => MockClient((req) async {
      final p = req.url.path;
      if (p.endsWith('/account')) return _json(_account());
      if (p.endsWith('/billing')) return _json(billing ?? _billing());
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

Future<void> _pump(WidgetTester t, {Map<String, dynamic>? billing}) async {
  Api.token = 'test-token';
  MerchantApi.available = true;
  StoreRepo.i.reset();
  Api.client = _client(billing: billing);
  t.view.physicalSize = const Size(1200, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      locale: const Locale('ar'), home: const Scaffold(body: SubscriptionPage())));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async => initializeDateFormatting('ar', null));

  testWidgets('الباقة بتعرض نسبة العمولة والرسم الثابت', (t) async {
    await _pump(t);
    expect(find.text('نسبة العمولة'), findsOneWidget);
    expect(find.text('3%'), findsOneWidget);
    expect(find.text('رسم ثابت لكل أوردر'), findsOneWidget);
  });

  testWidgets('قسم حسابك مع سحابة: العمولة والبوابة والإعلانات والأوردرات',
      (t) async {
    await _pump(t);
    expect(find.text('حسابك مع سحابة'), findsOneWidget);
    expect(find.text('إجمالي عمولة الشهر'), findsOneWidget);
    expect(find.text('رسوم البوابة (2.75% + 3 ج)'), findsOneWidget);
    // الرسم الثابت صفر برضه بيظهر — طلب أحمد ٩ ديسمبر ٢٠٢٦.
    expect(find.text('رسوم ثابتة على الأوردرات'), findsOneWidget);
    // مصروف الإعلانات صفر — بيظهر بصفر زي ما الطلب، مش بيتخفي.
    expect(find.text('مصروف الإعلانات'), findsOneWidget);
    expect(find.text('0 ج.م'), findsWidgets);
    // عدد الأوردرات الإلكترونية من السيرفر.
    expect(find.text('4'), findsWidgets);
    // قايمة الأوردرات اللي عليها عمولة أو رسوم بوابة.
    expect(find.text('#326'), findsWidgets);
    expect(find.text('#331'), findsWidgets);
    // الإجمالي لكل أوردر = ٦٠ و١٥ من السيرفر.
    expect(find.text('60 ج.م'), findsWidgets);
    expect(find.text('15 ج.م'), findsWidgets);
  });

  testWidgets('مفيش أوردرات عليها عمولة: جملة واحدة واضحة', (t) async {
    final b = _billing();
    b['order_charges'] = <Map<String, dynamic>>[];
    b['electronic_orders'] = 0;
    await _pump(t, billing: b);
    expect(find.text('مفيش أوردرات عليها عمولة أو رسوم بوابة الشهر ده.'),
        findsOneWidget);
    expect(find.text('مفيش أوردر إلكتروني الشهر ده'), findsOneWidget);
  });

  testWidgets('السيرفر القديم من غير تفصيل: القسم مابيظهرش', (t) async {
    final b = _billing()..remove('order_charges');
    await _pump(t, billing: b);
    expect(find.text('حسابك مع سحابة'), findsNothing);
  });
}
