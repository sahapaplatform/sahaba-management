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
import 'package:sahaba_merchant/features/subscription/presentation/subscription_page.dart';

/// كروت الاشتراك والحسابات فى لوحة التاجر ثابتة مهما كانت إعدادات الإخفاء
/// (قرار أحمد 2026-12-07: الإخفاء بيخص تطبيق العميل/الاستقبال بس).
class CardsServer {
  CardsServer({this.accountStatus = 200, Map<String, dynamic>? subscription})
      : subscription = subscription ?? _defaultSubscription;

  /// اشتراك افتراضى كامل الحقول — الاختبارات بتبدله باشتراك زى اللى بيرجع
  /// من الـapi فعلاً (من غير days_left ولا duration_days).
  static const Map<String, dynamic> _defaultSubscription = {
    'plan_name': 'باقة سنوية',
    'status': 'active',
    'days_left': 30,
    'duration_days': 365,
    'starts_at': '2026-12-01T00:00:00Z',
    'ends_at': '2027-12-01T00:00:00Z',
  };

  final Map<String, dynamic> subscription;

  /// 200 = الحالة الطبيعية، 403 = السيرفر بيرفض بكود STORE_ACCOUNTS_HIDDEN.
  int accountStatus;
  final calls = <String>[];

  /// المتجر ده مخفى كروته للعميل: الفلاجين مفتوحين.
  final store = <String, dynamic>{
    'id': 'r1',
    'slug': 'sheep-purger',
    'name': 'SheepBurger',
    'phone': '01001234567',
    'address': 'سموحة',
    'store_type': 'مطاعم',
    'is_published': true,
    'is_accepting_orders': true,
    'accounts_card_hidden': true,
    'subscription_card_hidden': true,
  };

  http.Client client() => MockClient((req) async {
        final p = req.url.path;
        calls.add('${req.method} $p');
        if (p.endsWith('/account')) {
          if (accountStatus != 200) {
            return _json({
              'error': 'STORE_ACCOUNTS_HIDDEN',
              'message': 'كارت الحسابات متوقف للمتجر ده. كلم الدعم لو محتاج تعرف مستحقاتك.',
            }, accountStatus);
          }
          return _json({
            'subscription': subscription,
            'balance': 0,
            'month_total': 0,
            'due': false,
            'expired': false,
            'cap_reached': false,
            'can_take_orders': true,
            'can_request_ads': true,
            'support_whatsapp': null,
          });
        }
        if (p.endsWith('/store')) return _json({'store': store});
        if (p.endsWith('/orders')) return _json({'orders': []});
        return _json({'ok': true});
      });

  http.Response _json(Object j, [int code = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(j)), code,
      headers: {'content-type': 'application/json'});
}

Future<void> _pump(WidgetTester t, Widget page) async {
  await t.pumpWidget(MaterialApp(locale: const Locale('ar'), home: Scaffold(body: page)));
  await t.pumpAndSettle();
}

void main() {
  late CardsServer srv;

  setUpAll(() async => initializeDateFormatting('ar', null));

  void start([CardsServer? s]) {
    srv = s ?? CardsServer();
    Api.token = 'test-token';
    MerchantApi.available = true;
    StoreRepo.i.reset();
    Api.client = srv.client();
  }

  setUp(() => start());

  testWidgets('إخفاء الكروت للعميل مابيأثرش على لوحة التاجر: الباقة والحسابات ظاهرين', (t) async {
    await _pump(t, const SubscriptionPage());
    expect(find.text('الباقة الحالية'), findsOneWidget);
    expect(find.text('باقة سنوية'), findsOneWidget);
    expect(find.text('الحسابات'), findsOneWidget);
    expect(find.textContaining('كارت الحسابات مش ظاهر'), findsNothing);
  });

  testWidgets('لو السيرفر رجّع STORE_ACCOUNTS_HIDDEN: خطأ وزرار حاول تاني، مش إخفاء', (t) async {
    start(CardsServer(accountStatus: 403));
    await _pump(t, const SubscriptionPage());
    expect(find.textContaining('كارت الحسابات مش ظاهر'), findsNothing);
    expect(find.text('حاول تاني'), findsOneWidget);
  });

  testWidgets('نظرة عامة: كارت الباقة بيظهر بالباقة الحقيقية', (t) async {
    await _pump(t, const OverviewPage());
    expect(find.text('الباقة'), findsOneWidget);
    expect(find.text('باقة سنوية'), findsOneWidget);
    expect(find.text('مش ظاهرة من إعدادات المنصة'), findsNothing);
  });

  testWidgets('نظرة عامة: فشل النداء بيبقى خطأ واضح مش كارت مختفى', (t) async {
    start(CardsServer(accountStatus: 403));
    await _pump(t, const OverviewPage());
    expect(find.text('مش ظاهرة من إعدادات المنصة'), findsNothing);
    expect(find.text('مقدرناش نجيب الباقة، جرّب تحديث'), findsOneWidget);
  });

  testWidgets('نفس الاشتراك: الشاشتين مابيتناقضوش والأيام بتتحسب من التواريخ', (t) async {
    // اشتراك زى اللى بيرجع من الـapi: مفيش days_left ولا duration_days
    final now = DateTime.now();
    String iso(DateTime d) => DateTime.utc(d.year, d.month, d.day, 12).toIso8601String();
    final starts = now.subtract(const Duration(days: 6));
    final ends = now.add(const Duration(days: 25));
    start(CardsServer(subscription: {
      'plan_name': 'باقة النسبة 5%',
      'status': 'active',
      'starts_at': iso(starts),
      'ends_at': iso(ends),
    }));

    // شاشة الاشتراك: ساري، والأيام محسوبة من التواريخ
    await _pump(t, const SubscriptionPage());
    expect(find.text('ساري'), findsOneWidget);
    expect(find.text('25 يوم'), findsOneWidget);
    expect(find.text('31 يوم'), findsOneWidget);
    expect(find.textContaining('منتهي'), findsNothing);

    // والنظرة العامة بتقول نفس الكلام
    await _pump(t, const OverviewPage());
    expect(find.text('فاضل 25 يوم'), findsOneWidget);
    expect(find.text('منتهية'), findsNothing);
  });
}
