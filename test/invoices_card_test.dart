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

/// قسم «الفواتير»: صف لكل شهر بإجماليه، والشهر بيتفتح على حركاته.
/// الداتا كلها من `app/billing` (نفس نداء تطبيق الاستقبال) — قراءة بس.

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
    };

Map<String, dynamic> _billing({bool empty = false}) => empty
    ? {'months': [], 'entries': []}
    : {
        'months': [
          {'month': '2026-12', 'total': 135.0},
          {'month': '2026-11', 'total': 250.0},
        ],
        'entries': [
          {
            'period_month': '2026-12-01',
            'kind': 'commission',
            'amount': 120.0,
            'order_number': 326,
            'created_at': '2026-12-06T10:00:00Z',
          },
          {
            'period_month': '2026-12-01',
            'kind': 'payment_fee',
            'amount': 15.0,
            'order_number': 326,
            'created_at': '2026-12-06T10:00:00Z',
          },
          {
            'period_month': '2026-11-01',
            'kind': 'settlement',
            'amount': -250.0,
            'created_at': '2026-11-28T10:00:00Z',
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

Future<void> _pump(WidgetTester t) async {
  // شاشة واسعة وطويلة: قسم الفواتير تحت كارت الحسابات، ولو الشاشة قصيرة
  // الـListView مابيبنيش الصفوف اللي تحت فالتست يبقى كذّاب.
  t.view.physicalSize = const Size(1200, 2200);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      locale: const Locale('ar'), home: const Scaffold(body: SubscriptionPage())));
  await t.pumpAndSettle();
}

void _start({bool emptyBilling = false}) {
  Api.token = 'test-token';
  MerchantApi.available = true;
  StoreRepo.i.reset();
  Api.client = _client(emptyBilling: emptyBilling);
}

void main() {
  setUpAll(() async => initializeDateFormatting('ar', null));

  testWidgets('قسم الفواتير: صف لكل شهر بإجماليه، وأحدث شهر مفتوح على حركاته',
      (t) async {
    _start();
    await _pump(t);

    expect(find.text('الفواتير'), findsOneWidget);
    // الشهور بأسماء عربية؛ بنطابق على الاسم نفسه عشان أي فرق في شكل الرقم
    // أو المسافة ما يكسرش الاختبار.
    // الشهور بأسماء عربية؛ بنطابق على الاسم نفسه عشان شكل الرقم (٢٠٢٦ / 2026)
    // يختلف بين خطوط التطبيق وبين بيئة التست.
    expect(find.textContaining('ديسمبر'), findsWidgets);
    expect(find.textContaining('نوفمبر'), findsOneWidget);
    // إجمالي ديسمبر 135 عليك، ونوفمبر 250 عليك.
    expect(find.textContaining('135'), findsWidgets);
    expect(find.textContaining('250'), findsWidgets);
    // أحدث شهر مفتوح افتراضيًا: حركاته ظاهرة. المطابقة على «· عمولة ·»
    // (السطر كله: تاريخ · نوع · أوردر) عشان «نسبة العمولة» في كارت الباقة
    // ما تتخلطش بالحركة.
    expect(find.textContaining('· عمولة ·'), findsOneWidget);
    expect(find.textContaining('#326'), findsWidgets);
  });

  testWidgets('الضغط على شهر بيفتح حركاته', (t) async {
    _start();
    await _pump(t);

    // نوفمبر مقفول في الأول: حركته مش ظاهرة.
    expect(find.textContaining('دفعة اتسددت'), findsNothing);
    await t.ensureVisible(find.textContaining('نوفمبر'));
    await t.tap(find.textContaining('نوفمبر'));
    await t.pumpAndSettle();
    expect(find.textContaining('دفعة اتسددت'), findsOneWidget);
  });

  testWidgets('مفيش حركات خالص: القسم مابيظهرش', (t) async {
    _start(emptyBilling: true);
    await _pump(t);

    expect(find.text('الفواتير'), findsNothing);
    // وباقي الشاشة زي ما هي.
    expect(find.text('الحسابات'), findsOneWidget);
    expect(find.text('الباقة الحالية'), findsOneWidget);
  });
}
