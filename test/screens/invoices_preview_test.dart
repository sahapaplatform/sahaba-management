import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/theme/app_colors.dart';
import 'package:sahaba_merchant/core/utils/format.dart';
import 'package:sahaba_merchant/features/shell/presentation/sidebar.dart';
import 'package:sahaba_merchant/features/subscription/presentation/subscription_page.dart';

import 'fake_server.dart';
import 'test_fonts.dart';

/// لقطة طويلة لشاشة «الاشتراك والفواتير» بعد إضافة قسم «الفواتير»،
/// عشان القسم الجديد يبان كامل تحت كارت الحسابات.
/// التحديث: `flutter test test/screens/invoices_preview_test.dart --update-goldens`
/// بيانات تجريبية للحالات التلاتة (مستحق/مسدد/مسدد جزئيًا) — مش بيانات
/// المتجر الحقيقي. اللقطة دي للعرض بس، عشان الشارات تبان.
class _StatusServer extends FakeServer {
  @override
  Map<String, dynamic> get billing => {
    'balance': 135.0,
    'month_total': 135.0,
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
      {
        'month': '2026-09',
        'total': -50.0,
        'paid_total': 0,
        'carried_total': 0,
        'remaining': -50.0,
        'status': 'clear',
      },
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
        'kind': 'commission',
        'amount': 250.0,
        'created_at': '2026-11-10T10:00:00Z',
      },
    ],
  };
}

void main() {
  setUpAll(() async {
    // 2026-12-09: تثبيت «النهارده» — عدّاد «الأيام المتبقية» في كارت الاشتراك
    // بيتحسب من clockNow()، فكان بينقص كل يوم واللقطة تفشل بعد يوم من توليدها.
    clockNow = () => DateTime(2026, 12, 8, 13, 34);
    await initializeDateFormatting('ar', null);
    await loadTestFonts();
  });

  tearDownAll(() => clockNow = DateTime.now);

  Future<void> shot(
    WidgetTester t,
    Size size,
    String name, {
    bool shell = true,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.pumpWidget(
      MaterialApp(
        theme: testTheme(),
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [Locale('ar', 'EG')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (c, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: Scaffold(
          body: shell
              ? Row(
                  children: [
                    MerchantSidebar(
                      current: 10,
                      storeName: 'برجر لاب',
                      adsEnabled: true,
                      onSelect: (_) {},
                    ),
                    const VerticalDivider(width: 1),
                    const Expanded(
                      child: ColoredBox(color: kBg, child: SubscriptionPage()),
                    ),
                  ],
                )
              : const ColoredBox(color: kBg, child: SubscriptionPage()),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('لقطة قسم الفواتير', (t) async {
    useFakeServer(FakeServer());
    await shot(t, const Size(1280, 1800), 'invoices_preview');
  });

  testWidgets('لقطة حالات الفواتير (بيانات تجريبية)', (t) async {
    useFakeServer(_StatusServer());
    await shot(t, const Size(1280, 1800), 'invoices_status_preview');
  });

  testWidgets('لقطة قسم الفواتير موبايل', (t) async {
    useFakeServer(FakeServer());
    await shot(
      t,
      const Size(390, 1600),
      'invoices_preview_mobile',
      shell: false,
    );
  });
}
