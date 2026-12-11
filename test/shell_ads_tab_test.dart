import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/app/routes.dart';
import 'package:sahaba_merchant/features/shell/presentation/sidebar.dart';

Future<void> _pumpSidebar(WidgetTester t,
    {required bool adsEnabled, void Function(int)? onSelect}) async {
  // شاشة أطول من القايمة كلها عشان كل التبويبات تتبنى مش بس اللى فوق
  await t.binding.setSurfaceSize(const Size(400, 1200));
  addTearDown(() => t.binding.setSurfaceSize(null));
  await t.pumpWidget(MaterialApp(
    locale: const Locale('ar'),
    home: Scaffold(
      body: SizedBox(
        width: 300,
        height: 1100,
        child: MerchantSidebar(
          current: 0,
          storeName: 'متجر تجريبى',
          adsEnabled: adsEnabled,
          onSelect: onSelect ?? (_) {},
        ),
      ),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  test('قايمة الشاشات: الإعلانات بتظهر بس لما تكون مفعّلة للمتجر', () {
    expect(visibleRoutes(adsEnabled: false).any((r) => r.path == 'ads'), isFalse);
    expect(visibleRoutes(adsEnabled: true).any((r) => r.path == 'ads'), isTrue);
    // الباقى زى ما هو، مفيش شاشة تانية بتتشال
    expect(visibleRoutes(adsEnabled: false).length, appRoutes.length - 1);
  });

  testWidgets('الإعلانات مقفولة: مفيش تبويب ومفيش عنوان «التسويق»', (t) async {
    await _pumpSidebar(t, adsEnabled: false);
    expect(find.text('الإعلانات'), findsNothing);
    expect(find.text('التسويق'), findsNothing);
    // باقى القايمة زى ما هى
    expect(find.text('نظرة عامة'), findsOneWidget);
    expect(find.text('المنيو'), findsOneWidget);
    expect(find.text('الاشتراك والفواتير'), findsOneWidget);
  });

  testWidgets('الإعلانات مفتوحة: التبويب ظاهر وبيفتح شاشتها', (t) async {
    var tapped = -1;
    await _pumpSidebar(t, adsEnabled: true, onSelect: (i) => tapped = i);
    expect(find.text('الإعلانات'), findsOneWidget);
    expect(find.text('التسويق'), findsOneWidget);
    await t.tap(find.text('الإعلانات'));
    await t.pumpAndSettle();
    expect(tapped, routeIndex('ads'));
  });

  testWidgets('عنوان «الإعدادات» بيفتح «إعدادات المتجر» على طول', (t) async {
    var tapped = -1;
    await _pumpSidebar(t, adsEnabled: false, onSelect: (i) => tapped = i);
    expect(find.text('إعدادات المتجر'), findsOneWidget);
    await t.tap(find.text('الإعدادات'));
    await t.pumpAndSettle();
    expect(tapped, routeIndex('store'));
  });

  testWidgets('اسم المتجر في الشريحة بيفتح «إعدادات المتجر»', (t) async {
    var tapped = -1;
    await _pumpSidebar(t, adsEnabled: false, onSelect: (i) => tapped = i);
    expect(find.text('متجر تجريبى'), findsOneWidget);
    await t.tap(find.text('متجر تجريبى'));
    await t.pumpAndSettle();
    expect(tapped, routeIndex('store'));
  });

  testWidgets('عنوان مجموعة فيها أكتر من شاشة مابيغيّرش الشاشة', (t) async {
    var tapped = -1;
    await _pumpSidebar(t, adsEnabled: false, onSelect: (i) => tapped = i);
    await t.tap(find.text('المتجر'));
    await t.pumpAndSettle();
    expect(tapped, -1);
  });
}
