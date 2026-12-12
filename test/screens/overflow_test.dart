// حارس ضد الـoverflow: نتأكد إن الهيدر المشترك وأزراره ما بيفيضوش على أضيق عرض
// (390 بكسل) حتى مع أطول نص عربي. أي overflow بيرمي استثناء في التست ويفشل.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahaba_merchant/core/widgets/common_widgets.dart';

import 'test_fonts.dart';

const _longTitle = 'إعدادات المتجر ورسوم التوصيل وساعات العمل الأسبوعية';

Future<void> _pump(WidgetTester tester, Widget child, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: testTheme(),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ));
  await tester.pump();
}

void main() {
  setUpAll(loadTestFonts);

  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets('هيدر SectionCard بأزرار ما بيفضش على ${size.width.toInt()}', (tester) async {
      await _pump(
        tester,
        Padding(
          padding: const EdgeInsets.all(18),
          child: SectionCard(
            title: _longTitle,
            icon: Icons.storefront_outlined,
            tip: 'شرح مختصر',
            actions: [
              OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('تحديث'),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: () {}, child: const Text('حفظ')),
            ],
            child: const SizedBox(height: 40),
          ),
        ),
        size,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('صف التقارير ما بيفضش على ${size.width.toInt()}', (tester) async {
      await _pump(
        tester,
        Padding(
          padding: const EdgeInsets.all(18),
          child: Row(children: [
            for (final label in ['النهاردة', 'آخر ٧ أيام', 'الشهر ده'])
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(label: Text(label), selected: false, onSelected: (_) {}),
              ),
          ]),
        ),
        size,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
