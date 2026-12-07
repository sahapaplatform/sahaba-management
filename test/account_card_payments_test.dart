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

/// قايمة الدفعات داخل كارت «الحسابات»: قراءة بس من `app/payments`.
/// المبلغ بييجي **نص عشري** ("250.50") فلازم يتحوّل صراحةً — لو اتعامل
/// كرقم هيتحسب صفر أو يرمي.
/// و`STORE_ACCOUNTS_HIDDEN` = الكارت مخفي للمتجر: القايمة تختفي، مش خطأ أحمر.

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
      'month_totals': {'commission': 60.0, 'payment_fee': 30.0},
      'payments_total': 340.5,
      'carried_total': 0,
      'net_after_payments': -90.0,
    };

Map<String, dynamic> _paymentsPayload() => {
      'payments': [
        {
          'id': 'p1',
          'direction': 'merchant_to_sahaba',
          'amount': '250.50',
          'method': 'vodafone_cash',
          'reference': 'SAMPLE-2',
          'paid_at': '2026-12-05T09:30:00.000Z',
          'note': null,
        },
        {
          'id': 'p2',
          'direction': 'sahaba_to_merchant',
          'amount': '90.00',
          'method': 'bank_transfer',
          'reference': 'TRF-771',
          'paid_at': '2026-11-20T13:00:00.000Z',
          'note': null,
        },
      ],
      'totals': {'to_sahaba': 250.5, 'to_merchant': 90, 'net': 160.5},
      'limit': 50,
      'offset': 0,
    };

http.Response _json(Object j, [int code = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(j)), code,
    headers: {'content-type': 'application/json'});

http.Client _client({int paymentsStatus = 200}) => MockClient((req) async {
      final p = req.url.path;
      if (p.endsWith('/account')) return _json(_account());
      if (p.endsWith('/payments')) {
        if (paymentsStatus != 200) {
          return _json({
            'error': 'STORE_ACCOUNTS_HIDDEN',
            'message': 'كارت الحسابات متوقف للمتجر ده.',
          }, paymentsStatus);
        }
        return _json(_paymentsPayload());
      }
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
  await t.pumpWidget(MaterialApp(
      locale: const Locale('ar'), home: const Scaffold(body: SubscriptionPage())));
  await t.pumpAndSettle();
}

void _start({int paymentsStatus = 200}) {
  Api.token = 'test-token';
  MerchantApi.available = true;
  StoreRepo.i.reset();
  Api.client = _client(paymentsStatus: paymentsStatus);
}

void main() {
  setUpAll(() async => initializeDateFormatting('ar', null));

  testWidgets('الدفعات بتظهر بالاتجاه والمرجع، والمبلغ النصي بيتحوّل صح',
      (t) async {
    _start();
    await _pump(t);

    expect(find.text('الدفعات المسجّلة'), findsOneWidget);
    // المبلغ النصي "250.50" لازم يتعرض 250.50 مش صفر.
    expect(find.textContaining('250.50'), findsWidgets);
    // money() بتحذف الأصفار: 90.00 تتعرض «90 ج.م».
    expect(find.textContaining('90 ج.م'), findsWidgets);
    // الاتجاه بالعربي.
    expect(find.textContaining('دفع لسحابة'), findsOneWidget);
    expect(find.textContaining('دفع للتاجر'), findsOneWidget);
    // المرجع والطريقة.
    expect(find.textContaining('SAMPLE-2'), findsOneWidget);
    expect(find.textContaining('فودافون كاش'), findsOneWidget);
  });

  testWidgets('كارت الحسابات مخفي للمتجر: القايمة تختفي، مفيش خطأ أحمر',
      (t) async {
    _start(paymentsStatus: 403);
    await _pump(t);

    expect(find.text('الدفعات المسجّلة'), findsNothing);
    expect(find.text('مقدرناش نجيب الدفعات'), findsNothing);
    // والكارت نفسه فاضل زي ما هو (قرار أحمد: الكروت مبتختفيش في لوحة التاجر).
    expect(find.text('الحسابات'), findsOneWidget);
  });

  testWidgets('مفيش أي زرار دفع في كارت التاجر', (t) async {
    _start();
    await _pump(t);

    expect(find.text('التاجر دفع'), findsNothing);
    expect(find.text('دفعنا للتاجر'), findsNothing);
    expect(find.text('رحّل للشهر الجاي'), findsNothing);
  });
}
