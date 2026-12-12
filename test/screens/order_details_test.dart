// تفاصيل الطلب: لما سحابة هي اللي بتوصّل، سطر الرسوم لازم يتسمّى باسمها
// («التوصيل على سحابة») عشان التاجر ما يفتكرش إنها فلوسه.
//
// الشيت مش جولدن: فيه سطر بتاريخ ووقت الطلب بيتغير مع الساعة، فاللقطة هتفشل
// مع الوقت. بدل كده بنقارن النص نفسه — ده اللي بيهم هنا.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/features/orders/presentation/order_details.dart';

import 'fake_server.dart';
import 'test_fonts.dart';

void main() {
  setUpAll(() async {
    await loadTestFonts();
    await initializeDateFormatting('ar');
  });

  testWidgets('رسوم التوصيل لما سحابة بتوصّل بتتسمّى باسمها', (tester) async {
    final server = FakeServer();
    useFakeServer(server);
    final order = server.orders.firstWhere((o) => '${o['delivery_by']}' == 'sahaba');

    await tester.pumpWidget(MaterialApp(
      theme: testTheme(),
      home: Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => showOrderDetails(ctx, order),
              child: const Text('افتح'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('افتح'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('التوصيل على سحابة'), findsOneWidget);
    expect(find.text('التوصيل'), findsNothing);
    // الإجمالي زي ما هو: دي إجمالي فاتورة العميل، مش إيراد التاجر.
    expect(find.text('الإجمالي'), findsOneWidget);
  });
}
