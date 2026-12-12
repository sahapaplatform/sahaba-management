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

/// كارت «الحسابات»: الدفعات والترحيل والصافى بعد الدفعات — **قراءة بس**.
/// تسجيل الدفع شغل لوحة الأدمن، مش شغل التاجر (قرار أحمد ٧ ديسمبر ٢٠٢٦):
/// لو التاجر يسجّل بنفسه بيقفل مديونيته من غير ما حد يستلم حاجة.

Map<String, dynamic> _account({bool withDue = true}) => {
      'subscription': {
        'plan_name': 'باقة ٥٪',
        'status': 'active',
        'starts_at': '2026-12-01T00:00:00Z',
        'ends_at': '2026-12-31T00:00:00Z',
      },
      // 250.50 − 200 دفعات = 50.50 (الترحيل مش مطروح)
      'balance': 250.5,
      'month_total': 90,
      'delivered_orders': 12,
      'debt': 0,
      'debt_limit': 500,
      'debt_over_limit': false,
      'grace_days_left': 0,
      'month_totals': {'commission': 60.0, 'payment_fee': 30.0},
      if (withDue) ...{
        'payments_total': 200.0,
        'carried_total': 50.0,
        'net_after_payments': 50.5,
      },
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

Future<void> _pump(WidgetTester t) async {
  await t.pumpWidget(
      MaterialApp(locale: const Locale('ar'), home: const Scaffold(body: SubscriptionPage())));
  await t.pumpAndSettle();
}

void _start(Map<String, dynamic> account) {
  Api.token = 'test-token';
  MerchantApi.available = true;
  StoreRepo.i.reset();
  Api.client = _client(account);
}

void main() {
  setUpAll(() async => initializeDateFormatting('ar', null));

  testWidgets('السيرفر بيرجّع الدفعات: التلات أسطر بيظهروا جوه كارت الحسابات',
      (t) async {
    _start(_account());
    await _pump(t);

    expect(find.text('الحسابات'), findsOneWidget);
    expect(find.text('الدفعات والترحيل'), findsOneWidget);
    expect(find.text('إجمالي الدفعات المسجّلة'), findsOneWidget);
    expect(find.text('اترحّل للشهر الجاي'), findsOneWidget);
    // السطر الرئيسي بقى «الصافي بعد الدفعات» نفسه (قرار ٧ ديسمبر): 50.50 لصالح
    // التاجر، ورصيد الدفتر بينزل تحته كسطر مش عنوان.
    expect(find.text('سحابة مدينة لك بـ'), findsOneWidget);
    // 2026-12-09: سطور دفتر الشهر («حركة الدفتر الشهر ده» / «رصيد الدفتر»)
    // اتشالت من الكارت — تفصيل الشهر بقى في «حسابك مع سحابة» والفواتير،
    // عشان مفيش رقم فلوس بيتكرر في مكانين. الكارت بقى مؤشر واحد صغير.
    expect(find.text('حركة الدفتر الشهر ده'), findsNothing);
    expect(find.text('رصيد الدفتر'), findsNothing);
  });

  testWidgets('صافي الشهر يحمل تسمية مستحق الشهر وتوضيح الطلبات المتسلّمة',
      (t) async {
    final account = _account()..['net_after_payments'] = -58.43;
    _start(account);
    await _pump(t);

    expect(find.text('مستحق الشهر'), findsOneWidget);
    final tip = find.byTooltip(
        'مستحق الشهر من الطلبات المتسلّمة — مش إجمالي المستحق.');
    expect(tip, findsOneWidget);
    await t.tap(tip);
    await t.pumpAndSettle();
    expect(find.text('مستحق الشهر من الطلبات المتسلّمة — مش إجمالي المستحق.'),
        findsOneWidget);
    expect(find.text('عليك لسحابة'), findsNothing);
  });

  testWidgets('سيرفر قديم من غير المفاتيح: البلوك بيختفى، مفيش أصفار كذّابة',
      (t) async {
    _start(_account(withDue: false));
    await _pump(t);

    expect(find.text('الحسابات'), findsOneWidget);
    expect(find.text('الدفعات والترحيل'), findsNothing);
    expect(find.text('إجمالي الدفعات المسجّلة'), findsNothing);
    // من غير مفاتيح السيرفر: مفيش سطور دفتر في الكارت خالص.
    expect(find.text('حركة الدفتر الشهر ده'), findsNothing);
  });

  testWidgets('مفيش أي زرار دفع في كارت التاجر', (t) async {
    _start(_account());
    await _pump(t);

    expect(find.text('التاجر دفع'), findsNothing);
    expect(find.text('دفعنا للتاجر'), findsNothing);
    expect(find.text('رحّل للشهر الجاي'), findsNothing);
    // أي زرار دفع حقيقي هيكون TextButton/ElevatedButton — السطور دي نصوص بس.
    expect(find.textContaining('سجّل دفعة'), findsNothing);
    expect(find.textContaining('تسجيل دفع'), findsNothing);
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
  });
}
