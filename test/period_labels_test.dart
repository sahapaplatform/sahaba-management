import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/data/store_repo.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/features/overview/presentation/overview_page.dart';
import 'package:sahaba_merchant/features/reports/presentation/reports_page.dart';

/// متوسط الفاتورة في النظرة العامة (النهاردة: ١٨٩.٩١ ÷ ٢ = ٩٤.٩٥) وفي
/// التقارير (آخر ٧ أيام: ٥٨٩٣.٥٢ ÷ ٦٢ = ٩٥.٠٦) رقمين مختلفين، وكل واحد لازم
/// يقول فترته والمقام اللي اتقسم عليه. وكارت عدد الطلبات في التقارير كان
/// بيجمع المكتمل مع الملغي (٦٢ + ١٣٣ = ١٩٥) جنب متوسط مقامه ٦٢ — فالرقم
/// كان بيبان مناقض لنفسه.

Map<String, dynamic> _order(num total, String status, {int n = 1}) => {
      'order_number': n,
      'customer_name': 'عميل $n',
      'status': status,
      'total': total,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };

http.Response _json(Object j) => http.Response.bytes(
    utf8.encode(jsonEncode(j)), 200,
    headers: {'content-type': 'application/json'});

Map<String, dynamic> get _report => {
      'from': '2026-12-01T00:00:00.000Z',
      'to': '2026-12-08T00:00:00.000Z',
      'range': 'week',
      // أرقام اللايف: ٦٢ مكتمل، ١٣٣ ملغي، ٥٨٩٣.٥٢ مبيعات، متوسط ٩٥.٠٦.
      'orders': 62,
      'cancelled': 133,
      'sales': 5893.52,
      'delivery_fees': 0,
      'avg': 95.06,
      'top_items': <Map<String, dynamic>>[],
      'by_day': <Map<String, dynamic>>[],
      'by_hour': <Map<String, dynamic>>[],
    };

void _start({List<Map<String, dynamic>> orders = const [], Map<String, dynamic>? report,
      Map<String, dynamic>? todayReport}) {
  Api.token = 'test-token';
  MerchantApi.available = true;
  StoreRepo.i.reset();
  Api.client = MockClient((req) async {
    final p = req.url.path;
    if (p.endsWith('/reports')) {
      // النظرة العامة بتنادي ?range=today: لازم تاخد رد «النهاردة» مش رد الأسبوع،
      // وإلا بتعرض أرقام التقرير الأسبوعي جنب طلبات النهاردة.
      if (req.url.queryParameters['range'] == 'today' && todayReport != null) {
        return _json(todayReport);
      }
      return _json(report ?? _report);
    }
    if (p.endsWith('/orders')) return _json({'orders': orders});
    if (p.endsWith('/account')) {
      return _json({
        'subscription': {'plan_name': 'باقة ٥٪', 'status': 'active'},
        'balance': 0,
        'month_total': 0,
        'delivered_orders': 38,
        'due': false,
        'expired': false,
        'debt': 0,
        'debt_limit': 500,
        'debt_over_limit': false,
        'grace_days_left': 0,
      });
    }
    if (p.endsWith('/store')) return _json({'store': {'name': 'متجر تجربة'}});
    return _json({'ok': true});
  });
}

Future<void> _pump(WidgetTester t, Widget page) async {
  await t.pumpWidget(
      MaterialApp(locale: const Locale('ar'), home: Scaffold(body: page)));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async => initializeDateFormatting('ar', null));

  testWidgets('التقارير: العدد المحسوب بس، والملغي في سطره، والفترة مكتوبة',
      (t) async {
    _start();
    await _pump(t, const ReportsPage());

    expect(find.text('طلبات محسوبة'), findsOneWidget);
    expect(find.text('62'), findsWidgets, reason: 'المحسوب بس، مش 195');
    expect(find.text('195'), findsNothing,
        reason: 'ده مجموع المكتمل والملغي — مش عدد الطلبات اللي المتوسط بيتقسم عليها');
    expect(find.textContaining('133 ملغي'), findsOneWidget);
    expect(find.textContaining('آخر ٧ أيام'), findsWidgets);
    expect(find.textContaining('من 62 طلب محسوب'), findsOneWidget);
    expect(find.textContaining('95.06'), findsWidgets);
  });

  testWidgets('التقارير: تغيير الفترة بيغيّر الاسم المكتوب على الكروت',
      (t) async {
    _start();
    await _pump(t, const ReportsPage());

    await t.tap(find.text('النهاردة'));
    await t.pumpAndSettle();

    expect(find.textContaining('النهاردة'), findsWidgets);
    expect(find.textContaining('من 62 طلب محسوب · النهاردة'), findsOneWidget);
  });

  testWidgets('التقارير: رد ناقص بيقول «مش متاح» مش 0', (t) async {
    // سيرفر رجّع الفترة بس من غير أرقام: مفيش مبيعات ولا متوسط ولا عدد.
    _start(report: {
      'from': '2026-12-01T00:00:00.000Z',
      'to': '2026-12-08T00:00:00.000Z',
      'range': 'week',
      'top_items': <Map<String, dynamic>>[],
      'by_day': <Map<String, dynamic>>[],
      'by_hour': <Map<String, dynamic>>[],
    });
    await _pump(t, const ReportsPage());

    expect(find.text('مش متاح'), findsWidgets);
    expect(find.textContaining('0 ج.م'), findsNothing);
  });

  testWidgets('النظرة العامة: كارت المتوسط بيقول فترته ومقامه', (t) async {
    _start(orders: [
      _order(94.95, 'delivered', n: 1),
      _order(94.96, 'delivered', n: 2),
      _order(100, 'cancelled', n: 3),
    ], todayReport: {
      'range': 'today',
      'orders': 2,
      'cancelled': 1,
      'sales': 189.91,
      'avg': 94.96,
    });
    await _pump(t, const OverviewPage());

    expect(find.text('متوسط الفاتورة'), findsOneWidget);
    expect(find.textContaining('النهاردة · من 2 طلب محسوب'), findsOneWidget);
    expect(find.textContaining('النهاردة · 3 طلب · 2 محسوب (من غير الملغي)'), findsOneWidget);
  });
}
