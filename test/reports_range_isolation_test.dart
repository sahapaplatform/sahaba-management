import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sahaba_merchant/core/data/store_repo.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/features/overview/domain/overview_repo.dart';
import 'package:sahaba_merchant/features/reports/domain/reports_repo.dart';

/// صف 2026-12-10: «مبيعات ١٠ ديسمبر في المبيعات بالأيام (99.50) لا تطابق إجمالي
/// الطلب والنظرة العامة (99.90)».
///
/// السبب: `StoreRepo` كان فيه رد تقارير واحد مشترك بين النظرة العامة (بتحمّل
/// range=today) والتقارير (range=week/month). أي تحميل بيكتب فوق التاني، فشاشة
/// التقارير كانت تقرا رد «النهاردة» أو العكس.
///
/// الاختبار ده بيثبت إن رد كل فترة بقى لوحده: بعد ما النظرة العامة تحمّل «النهاردة»،
/// رد «الأسبوع» اللي شاشة التقارير شايفاه مايتغيّرش.
Map<String, dynamic> _report(String range, num sales, int orders) => {
      'from': '2026-12-04T00:00:00.000Z',
      'to': '2026-12-10T22:00:00.000Z',
      'range': range,
      'orders': orders,
      'cancelled': 0,
      'sales': sales,
      'delivery_fees': 0,
      'avg': orders == 0 ? 0 : (sales / orders),
      'top_items': <Map<String, dynamic>>[],
      'by_day': <Map<String, dynamic>>[],
      'by_hour': <Map<String, dynamic>>[],
    };

http.Response _json(Object j) => http.Response.bytes(
    utf8.encode(jsonEncode(j)), 200,
    headers: {'content-type': 'application/json'});

void main() {
  setUp(() {
    Api.token = 'test-token';
    MerchantApi.available = true;
    StoreRepo.i.reset();
    Api.client = MockClient((req) async {
      if (req.url.path.endsWith('/reports')) {
        final range = req.url.queryParameters['range'] ?? 'week';
        return _json(switch (range) {
          'today' => _report('today', 99.90, 1),
          'month' => _report('month', 12000.00, 120),
          _ => _report('week', 7706.49, 71),
        });
      }
      return _json(<String, dynamic>{});
    });
  });

  tearDown(() => StoreRepo.i.reset());

  test('رد «الأسبوع» مابيتداسش عليه لما النظرة العامة تحمّل «النهاردة»', () async {
    final reports = ReportsRepo(StoreRepo.i);
    final overview = OverviewRepo(StoreRepo.i);

    await reports.load('week');
    expect(reports.report?['sales'], 7706.49);
    expect(reports.range, 'week');

    // النظرة العامة بتحمّل «النهاردة» في نفس الجلسة.
    await overview.loadReport(OverviewRepo.reportRange);

    // التقارير لسه على الأسبوع وردها زي ما هو، والنظرة العامة شايفة «النهاردة».
    expect(reports.range, 'week');
    expect(reports.report?['sales'], 7706.49);
    expect(overview.report?['sales'], 99.90);
    expect(StoreRepo.i.reportFor('week')?['sales'], 7706.49);
    expect(StoreRepo.i.reportFor('today')?['sales'], 99.90);
  });

  test('كل فترة ليها حالتها: تحميل فترة مابيغيّرش حالة فترة تانية', () async {
    final reports = ReportsRepo(StoreRepo.i);
    await reports.load('week');
    expect(StoreRepo.i.reportLoadingFor('week'), isFalse);
    expect(StoreRepo.i.reportLoadingFor('month'), isFalse);
    await reports.load('month');
    expect(reports.range, 'month');
    expect(reports.report?['sales'], 12000.00);
    expect(StoreRepo.i.reportFor('week')?['sales'], 7706.49);
  });

  test('reset بينضّف كل الفترات', () async {
    final reports = ReportsRepo(StoreRepo.i);
    await reports.load('week');
    StoreRepo.i.reset();
    expect(StoreRepo.i.reportFor('week'), isNull);
    expect(StoreRepo.i.reportFor('today'), isNull);
  });
}
