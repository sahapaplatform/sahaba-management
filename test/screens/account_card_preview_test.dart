import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/theme/app_colors.dart';
import 'package:sahaba_merchant/core/utils/format.dart';
import 'package:sahaba_merchant/features/shell/presentation/sidebar.dart';
import 'package:sahaba_merchant/features/subscription/presentation/subscription_page.dart';

import 'fake_server.dart';
import 'test_fonts.dart';

/// لقطة طويلة لشاشة «الاشتراك والفواتير» بكارت «الحسابات» كامل:
/// الدفعات والترحيل + الصافي بعد الدفعات + قايمة الدفعات المسجّلة.
/// التحديث: `flutter test test/screens/account_card_preview_test.dart --update-goldens`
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

  testWidgets('لقطة كارت الحسابات', (t) async {
    useFakeServer(FakeServer());
    await shot(t, const Size(1280, 1500), 'account_card_preview');
  });

  testWidgets('لقطة كارت الحسابات موبايل', (t) async {
    useFakeServer(FakeServer());
    await shot(
      t,
      const Size(390, 1500),
      'account_card_preview_mobile',
      shell: false,
    );
  });
}
