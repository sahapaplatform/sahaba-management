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

/// قسم «الفواتير والدفعات»: صف لكل شهر بإجماليه وحالته، والدفعات المسجّلة.
/// تفصيل العمولة ورسوم البوابة لكل أوردر في قسم «حسابك مع سحابة» — مش هنا.

Map<String, dynamic> _account() => {
      'subscription': {
        'plan_name': 'باقة ٥٪',
        'status': 'active',
        'starts_at': '2026-12-01T00:00:00Z',
        'ends_at': '2026-12-31T00:00:00Z',
      },
      'balance': 250.5,
      'month_total': 90,
      'delivered_orders': 12,
      'debt': 0,
      'debt_limit': 500,
      'debt_over_limit': false,
      'grace_days_left': 0,
      'month_totals': {'commission': 60.0},
      'payments_total': 100.0,
      'carried_total': 0.0,
      'net_after_payments': -250.5,
    };

Map<String, dynamic> _billing({bool empty = false}) => empty
    ? {'months': [], 'entries': []}
    : {
        'months': [
          {'month': '2026-12', 'total': 135.0, 'status': 'partial'},
          {'month': '2026-11', 'total': 250.0, 'status': 'paid'},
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
      };

http.Response _json(Object j) => http.Response.bytes(
    utf8.encode(jsonEncode(j)), 200,
    headers: {'content-type': 'application/json'});

http.Client _client({bool emptyBilling = false}) => MockClient((req) async {
      final p = req.url.path;
      if (p.endsWith('/account')) return _json(_account());
      if (p.endsWith('/billing')) return _json(_billing(empty: emptyBilling));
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

Future<void> _pump(WidgetTester t, {bool emptyBilling = false}) async {
  Api.token = 'test-token';
  MerchantApi.available = true;
  StoreRepo.i.reset();
  Api.client = _client(emptyBilling: emptyBilling);
  // شاشة واسعة وطويلة: قسم الفواتير تحت، ولو الشاشة قصيرة الـListView
  // مابيبنيش الصفوف اللي تحت فالتست يبقى كذّاب.
  t.view.physicalSize = const Size(1200, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      locale: const Locale('ar'), home: const Scaffold(body: SubscriptionPage())));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async => initializeDateFormatting('ar', null));

  testWidgets('الفواتير: صف لكل شهر بإجماليه وحالته', (t) async {
    await _pump(t);
    expect(find.text('الفواتير'), findsOneWidget);
    expect(find.textContaining('ديسمبر'), findsWidgets);
    expect(find.textContaining('نوفمبر'), findsOneWidget);
    expect(find.textContaining('135'), findsWidgets);
    expect(find.textContaining('250'), findsWidgets);
    expect(find.text('مسدد جزئيًا'), findsOneWidget);
    expect(find.text('مسدد'), findsOneWidget);
    // الدفعات مكانها كارت «الحسابات» — بتظهر مرة واحدة في الصفحة (مفيش تكرار).
    expect(find.text('إجمالي الدفعات المسجّلة'), findsOneWidget);
  });

  testWidgets('مفيش تفصيل قيود في الفواتير: القيود في قسم حسابك مع سحابة',
      (t) async {
    await _pump(t);
    // سطر الحركة القديم (تاريخ · نوع · أوردر) اتشال من هنا عن قصد.
    expect(find.textContaining('· عمولة ·'), findsNothing);
    expect(find.text('#326'), findsNothing);
  });

  testWidgets('مفيش فواتير خالص: القسم مابيظهرش', (t) async {
    await _pump(t, emptyBilling: true);
    expect(find.text('الفواتير'), findsNothing);
  });
}
