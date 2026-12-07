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
import 'package:sahaba_merchant/features/overview/state/overview_cubit.dart';

/// متوسط الفاتورة كان بيقسم مبيعات اليوم على كل طلبات اليوم، فالطلب الملغي
/// بيقلل المتوسط: ٣٦٩.٧٠ ÷ ٤ = ٩٢.٤٣ بدل ١٢٣.٢٣. المقام لازم يكون عدد
/// الطلبات اللي اتحسبت بس (بدون الملغاة).

Map<String, dynamic> _order(num total, String status, {int n = 1}) => {
      'order_number': n,
      'customer_name': 'عميل $n',
      'status': status,
      'total': total,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };

http.Response _json(Object j, [int code = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(j)), code,
    headers: {'content-type': 'application/json'});

void main() {
  group('averageInvoice', () {
    test('الطلب الملغي مش بيدخل المقام', () {
      final today = [
        _order(123.23, 'delivered', n: 1),
        _order(123.23, 'delivered', n: 2),
        _order(123.24, 'new', n: 3),
        _order(100, 'cancelled', n: 4),
      ];
      expect(averageInvoice(today), closeTo(123.2333, 0.001));
    });

    test('يوم كله ملغي ⇒ صفر مش قسمة على صفر', () {
      expect(averageInvoice([_order(50, 'cancelled')]), 0);
    });

    test('مفيش طلبات ⇒ صفر', () {
      expect(averageInvoice([]), 0);
    });

    test('طلبات من غير مبلغ بتتحسب صفر مش بتكسر الحساب', () {
      expect(averageInvoice([{}, _order(30, 'delivered')]), closeTo(15, 0.001));
    });
  });

  testWidgets('نظرة عامة: كارت متوسط الفاتورة بيستثني الملغي', (t) async {
    await initializeDateFormatting('ar', null);
    Api.token = 'test-token';
    MerchantApi.available = true;
    StoreRepo.i.reset();
    Api.client = MockClient((req) async {
      final p = req.url.path;
      if (p.endsWith('/orders')) {
        return _json({
          'orders': [
            _order(123.23, 'delivered', n: 1),
            _order(123.23, 'delivered', n: 2),
            _order(123.24, 'new', n: 3),
            _order(100, 'cancelled', n: 4),
          ],
        });
      }
      if (p.endsWith('/account')) {
        return _json({
          'subscription': {'plan_name': 'باقة النسبة 5%', 'status': 'active'},
          'balance': 0,
          'month_total': 0,
          'due': false,
          'expired': false,
          'cap_reached': false,
          'can_take_orders': true,
          'can_request_ads': true,
        });
      }
      if (p.endsWith('/store')) return _json({'store': {'name': 'متجر تجربة'}});
      return _json({'ok': true});
    });

    await t.pumpWidget(const MaterialApp(
        locale: Locale('ar'), home: Scaffold(body: OverviewPage())));
    await t.pumpAndSettle();

    expect(find.text('متوسط الفاتورة'), findsOneWidget);
    expect(find.textContaining('123.23'), findsWidgets,
        reason: '٣٦٩.٧٠ ÷ ٣ مش ÷ ٤');
    expect(find.textContaining('92.43'), findsNothing,
        reason: 'ده الرقم الغلط القديم');
  });
}
