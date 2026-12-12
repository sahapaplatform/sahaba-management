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

/// المديونية وفترة السماح: كل الأرقام من السيرفر زي ما هي.
class AccountServer {
  AccountServer(this.account);

  final Map<String, dynamic> account;

  http.Client client() => MockClient((req) async {
        if (req.url.path.endsWith('/account')) {
          return http.Response.bytes(utf8.encode(jsonEncode(account)), 200,
              headers: {'content-type': 'application/json; charset=utf-8'});
        }
        return http.Response.bytes(
            utf8.encode(jsonEncode(<String, dynamic>{})), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      });
}

Map<String, dynamic> _account({
  num debt = 0,
  num? debtLimit = 500,
  bool over = false,
  num grace = 0,
}) =>
    {
      'expired': false,
      'due': false,
      'balance': 0,
      'month_total': 0,
      'debt': debt,
      'debt_limit': debtLimit,
      'debt_over_limit': over,
      'grace_days_left': grace,
      'subscription': {
        'plan_name': 'باقة شهرية',
        'status': 'active',
        'starts_at': '2026-12-01T00:00:00Z',
        'ends_at': '2026-12-31T00:00:00Z',
      },
      'month_totals': <String, dynamic>{},
    };

Future<void> _pump(WidgetTester t, Map<String, dynamic> account) async {
  Api.token = 'test-token';
  MerchantApi.available = true;
  StoreRepo.i.reset();
  Api.client = AccountServer(account).client();
  await t.pumpWidget(const MaterialApp(
    locale: Locale('ar'),
    home: Scaffold(body: SubscriptionPage()),
  ));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
  });

  testWidgets('فوق الحد: تحذير إن الطلبات بتترفض + المديونية مقابل الحد', (t) async {
    await _pump(t, _account(debt: 750, debtLimit: 500, over: true));
    expect(find.text('الطلبات الجديدة بتترفض لحد ما تسدد.'), findsOneWidget);
    expect(find.textContaining('المديونية'), findsOneWidget);
    expect(find.textContaining('500'), findsWidgets);
  });

  testWidgets('فترة سماح: «فاضل X يوم» وبدون تحذير رفض', (t) async {
    await _pump(t, _account(debt: 100, grace: 4));
    expect(find.text('فاضل 4 أيام في فترة السماح'), findsOneWidget);
    expect(find.text('الطلبات الجديدة بتترفض لحد ما تسدد.'), findsNothing);
  });

  testWidgets('الحد راجع null: «المديونية» بالرقم بس من غير «من null»', (t) async {
    await _pump(t, _account(debt: 300, debtLimit: null, over: true));
    expect(find.text('الطلبات الجديدة بتترفض لحد ما تسدد.'), findsOneWidget);
    expect(find.textContaining('من null'), findsNothing);
    expect(find.textContaining('المديونية'), findsOneWidget);
  });

  testWidgets('مفيش مديونية ولا سماح: مفيش أي تحذير على الشاشة', (t) async {
    await _pump(t, _account());
    expect(find.text('الطلبات الجديدة بتترفض لحد ما تسدد.'), findsNothing);
    expect(find.textContaining('فترة السماح'), findsNothing);
  });
}
