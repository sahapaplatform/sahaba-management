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

/// حالة الشهر (مستحق / مسدد / مسدد جزئيًا) جوه `months[]` من `app/billing`.
/// الحالة بتتقرا من السيرفر — مفيش أي حساب فلوس هنا. لو السيرفر بعت قيمة
/// مش معروفة بنستنتج من أرقامه هو، ولو مفيش أرقام مفيش شارة.

Map<String, dynamic> _account() => {
      'subscription': {
        'plan_name': 'باقة ٥٪',
        'status': 'active',
        'starts_at': '2026-12-01T00:00:00Z',
        'ends_at': '2026-12-31T00:00:00Z',
      },
      'balance': 250.5,
      'month_total': 135,
      'delivered_orders': 12,
      'debt': 0,
      'debt_limit': 500,
      'debt_over_limit': false,
      'grace_days_left': 0,
      'month_totals': {'commission': 120.0, 'payment_fee': 15.0},
    };

Map<String, dynamic> _entry(String month, String kind, num amount) => {
      'period_month': '$month-01',
      'kind': kind,
      'amount': amount,
      'created_at': '${month}-06T10:00:00Z',
    };

/// تلات حالات: جزئي، مسدد، مستحق.
Map<String, dynamic> _billingStatuses() => {
      'months': [
        {
          'month': '2026-12',
          'total': 135.0,
          'paid_total': 100.0,
          'carried_total': 0,
          'remaining': 35.0,
          'status': 'partial',
        },
        {
          'month': '2026-11',
          'total': 250.0,
          'paid_total': 250.0,
          'carried_total': 0,
          'remaining': 0,
          'status': 'paid',
        },
        {
          'month': '2026-10',
          'total': 80.0,
          'paid_total': 0,
          'carried_total': 80.0,
          'remaining': 80.0,
          'status': 'due',
        },
      ],
      'entries': [
        _entry('2026-12', 'commission', 120.0),
        _entry('2026-12', 'payment_fee', 15.0),
        _entry('2026-11', 'commission', 250.0),
        _entry('2026-10', 'commission', 80.0),
      ],
    };

/// قيمة status مش معروفة: مفيش شارة بدل التخمين.
Map<String, dynamic> _billingUnknownStatus() => {
      'months': [
        {
          'month': '2026-12',
          'total': 135.0,
          'paid_total': 100.0,
          'remaining': 35.0,
          'status': 'whatever_new_value',
        },
      ],
      'entries': [_entry('2026-12', 'commission', 120.0)],
    };

/// شهر clear: مفيش مستحق (رصيد للتاجر).
Map<String, dynamic> _billingClear() => {
      'months': [
        {
          'month': '2026-12',
          'total': -90.98,
          'paid_total': 0,
          'carried_total': 0,
          'remaining': -90.98,
          'status': 'clear',
        },
      ],
      'entries': [_entry('2026-12', 'platform_discount', -90.98)],
    };

/// سيرفر قديم: months[] فيها الإجمالي بس.
Map<String, dynamic> _billingOld() => {
      'months': [
        {'month': '2026-12', 'total': 135.0},
      ],
      'entries': [_entry('2026-12', 'commission', 120.0)],
    };

http.Response _json(Object j) => http.Response.bytes(
    utf8.encode(jsonEncode(j)), 200,
    headers: {'content-type': 'application/json'});

http.Client _client(Map<String, dynamic> billing) => MockClient((req) async {
      final p = req.url.path;
      if (p.endsWith('/account')) return _json(_account());
      if (p.endsWith('/billing')) return _json(billing);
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
  t.view.physicalSize = const Size(1200, 2200);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      locale: const Locale('ar'), home: const Scaffold(body: SubscriptionPage())));
  await t.pumpAndSettle();
}

void _start(Map<String, dynamic> billing) {
  Api.token = 'test-token';
  MerchantApi.available = true;
  StoreRepo.i.reset();
  Api.client = _client(billing);
}

void main() {
  setUpAll(() async => initializeDateFormatting('ar', null));

  testWidgets('شارة الحالة على كل شهر: جزئي / مسدد / مستحق', (t) async {
    _start(_billingStatuses());
    await _pump(t);

    expect(find.text('مسدد جزئيًا'), findsOneWidget);
    expect(find.text('مسدد'), findsOneWidget);
    expect(find.text('مستحق'), findsOneWidget);
  });

  testWidgets('سطور المسدد/الباقي اتشالت من الفواتير (مفيش تكرار)', (t) async {
    _start(_billingStatuses());
    await _pump(t);

    // 2026-12-09: تفصيل الشهر بقى في «حسابك مع سحابة»، وكارت الفواتير
    // بيعرض إجمالي الشهر وحالته بس.
    expect(find.text('المسدد من الشهر ده'), findsNothing);
    expect(find.text('الباقي على الشهر ده'), findsNothing);
    // إجمالي الشهر نفسه لسه ظاهر (135 ج.م في بيانات التست).
    expect(find.textContaining('135'), findsWidgets);
  });

  testWidgets('status مش معروف: مفيش شارة بدل التخمين', (t) async {
    _start(_billingUnknownStatus());
    await _pump(t);

    expect(find.text('مسدد جزئيًا'), findsNothing);
    expect(find.text('مستحق'), findsNothing);
    expect(find.text('متصفي'), findsNothing);
    expect(find.text('الفواتير'), findsOneWidget);
  });

  testWidgets('شهر clear: شارة «مفيش مستحق» ومن غير سطر «الباقي»', (t) async {
    _start(_billingClear());
    await _pump(t);

    expect(find.text('متصفي'), findsOneWidget);
    expect(find.text('الباقي على الشهر ده'), findsNothing);
    expect(find.text('المسدد من الشهر ده'), findsNothing);
    expect(find.textContaining('90.98'), findsWidgets);
  });

  testWidgets('سيرفر قديم من غير حقول الحالة: مفيش شارات', (t) async {
    _start(_billingOld());
    await _pump(t);

    expect(find.text('مستحق'), findsNothing);
    expect(find.text('مسدد'), findsNothing);
    expect(find.text('مسدد جزئيًا'), findsNothing);
    expect(find.text('المسدد من الشهر ده'), findsNothing);
    // والقسم نفسه لسه شغال.
    expect(find.text('الفواتير'), findsOneWidget);
  });
}
