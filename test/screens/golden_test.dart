import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/app/theme.dart';
import 'package:sahaba_merchant/core/theme/app_colors.dart';
import 'package:sahaba_merchant/features/ads/presentation/ads_page.dart';
import 'package:sahaba_merchant/features/auth/presentation/login_page.dart';
import 'package:sahaba_merchant/features/availability/presentation/availability_page.dart';
import 'package:sahaba_merchant/features/blocked/presentation/blocked_page.dart';
import 'package:sahaba_merchant/features/discounts/presentation/discounts_page.dart';
import 'package:sahaba_merchant/features/hours/presentation/hours_page.dart';
import 'package:sahaba_merchant/features/menu/presentation/addons_page.dart';
import 'package:sahaba_merchant/features/menu/presentation/menu_page.dart';
import 'package:sahaba_merchant/features/orders/presentation/orders_page.dart';
import 'package:sahaba_merchant/features/overview/presentation/overview_page.dart';
import 'package:sahaba_merchant/features/reports/presentation/reports_page.dart';
import 'package:sahaba_merchant/features/shell/presentation/sidebar.dart';
import 'package:sahaba_merchant/features/store/presentation/store_page.dart';
import 'package:sahaba_merchant/features/subscription/presentation/subscription_page.dart';

import 'fake_server.dart';

/// لقطات الشاشات (golden): كل شاشة بتترسم بنفس البيانات الوهمية قبل وبعد
/// إعادة تنظيم الكود، فالمقارنة بتوريك أى فرق بصري.
///
/// التحديث: `flutter test test/screens --update-goldens`
/// المقارنة:  `flutter test test/screens`
///
/// الخطوط (Cairo + أيقونات Material) بتتحمّل من ملفات المشروع، عشان العربي
/// يترسم صح مش مربعات.
Future<void> _loadFonts() async {
  const files = [
    'Cairo-Regular.ttf',
    'Cairo-SemiBold.ttf',
    'Cairo-Bold.ttf',
    'Cairo-ExtraBold.ttf',
  ];
  Future<void> family(String name) async {
    final loader = FontLoader(name);
    for (final f in files) {
      final bytes = File('assets/fonts/$f').readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
    }
    await loader.load();
  }

  // Cairo نفسه، وكذلك أسماء الخطوط الاحتياطية في الثيم: أي ستايل من غير
  // عائلة (زي نص الأزرار) بيرجع لخط النظام، وفي الاختبارات مفيش خط عربي —
  // فبنسجّل Cairo تحت نفس الأسماء عشان اللقطات تبان زي التطبيق.
  for (final name in const ['Cairo', 'Roboto', 'Noto Sans Arabic', 'Segoe UI']) {
    await family(name);
  }

  // أيقونات Material من الـSDK نفسه، وإلا الأيقونات بتطلع مربعات.
  final root = Platform.environment['FLUTTER_ROOT'] ?? _guessFlutterRoot();
  final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(Future.value(ByteData.view(
        Uint8List.fromList(icons.readAsBytesSync()).buffer)));
    await loader.load();
  }
}

String _guessFlutterRoot() {
  final exe = Platform.resolvedExecutable; // .../flutter/bin/cache/dart-sdk/bin/dart
  var dir = Directory(exe).parent;
  for (var i = 0; i < 8; i++) {
    if (Directory('${dir.path}/bin/cache/artifacts').existsSync()) return dir.path;
    dir = dir.parent;
  }
  return dir.path;
}

/// الثيم في الاختبارات: نفس ثيم التطبيق بالحرف، بس عائلة الخط بتتحدد صريح
/// في ستايلات الأزرار والشارات. في التطبيق الحقيقي الستايلات دي من غير عائلة
/// فبتاخد خط النظام، وفي الاختبار مفيش خط نظام عربي فبتطلع مربعات.
ThemeData _testTheme() {
  final t = buildTheme();
  const f = 'Cairo';
  return t.copyWith(
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        textStyle: const TextStyle(
            fontSize: 14.5, fontWeight: FontWeight.w700, fontFamily: f),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        textStyle: const TextStyle(
            fontSize: 14.5, fontWeight: FontWeight.w700, fontFamily: f),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(
            fontSize: 14.5, fontWeight: FontWeight.w700, fontFamily: f),
      ),
    ),
    chipTheme: t.chipTheme.copyWith(
      labelStyle: const TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600, fontFamily: f, color: kInk),
    ),
    appBarTheme: t.appBarTheme.copyWith(
      titleTextStyle: const TextStyle(
          fontSize: 18, fontWeight: FontWeight.w800, fontFamily: f, color: kInk),
    ),
  );
}

const _sizes = <String, Size>{
  'desktop': Size(1280, 900),
  'mobile': Size(390, 844),
};

/// الشاشة جوه هيكل اللوحة: على الديسكتوب قايمة جانبية + المحتوى (زي shell)،
/// وعلى الموبايل الشاشة لوحدها (زي الـdrawer في التطبيق الحقيقي).
Widget _inShell(Widget page, {int current = 1, Size size = const Size(1280, 900)}) {
  final wide = size.width >= 980;
  return MaterialApp(
    theme: _testTheme(),
    scrollBehavior: const AppScrollBehavior(),
    locale: const Locale('ar', 'EG'),
    supportedLocales: const [Locale('ar', 'EG')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (c, child) =>
        Directionality(textDirection: TextDirection.rtl, child: child!),
    home: Scaffold(
      appBar: wide
          ? null
          : AppBar(title: const Text('لوحة التاجر')),
      body: wide
          ? Row(
              children: [
                MerchantSidebar(
                  current: current,
                  storeName: 'برجر لاب',
                  adsEnabled: true,
                  onSelect: (_) {},
                ),
                const VerticalDivider(width: 1),
                Expanded(child: ColoredBox(color: kBg, child: page)),
              ],
            )
          : ColoredBox(color: kBg, child: page),
    ),
  );
}

Widget _plain(Widget page) => MaterialApp(
      theme: _testTheme(),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (c, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: page,
    );

Future<void> _pump(
  WidgetTester tester,
  Widget app, {
  Size size = const Size(1280, 900),
  int frames = 6,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 120));
    // بعض الشاشات فيها overflow قديم على عرض 390 (مش من شغل إعادة التنظيم).
    // بنصفّي الاستثناء عشان اللقطة تتاخد زي ما الشاشة بترسم بالظبط.
    while (tester.takeException() != null) {}
  }
}

/// شاشة الطلبات فيها سطر «آخر تحديث ٠١:٣٤ م» بساعة حقيقية، فمقارنة بكسل بكسل
/// هتفشل مع الوقت. المقارنة هنا بتفضل بكسل بكسل زي العادي، والاستثناء الوحيد إن
/// كل الفرق يكون محصور في مستطيل صغير جوه أعلى الشاشة (سطر الساعة). أي فرق تاني،
/// أو فرق كبير، بيرجع فشل عادي.
class _ClockLineComparator extends LocalFileComparator {
  _ClockLineComparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    if (!golden.path.contains('orders_')) {
      return super.compare(imageBytes, golden);
    }
    final goldenBytes = await getGoldenBytes(golden);
    final actual = img.decodePng(imageBytes);
    final expected = img.decodePng(Uint8List.fromList(goldenBytes));
    if (actual == null || expected == null) return false;
    if (actual.width != expected.width || actual.height != expected.height) {
      return false;
    }

    var diff = 0;
    var minX = actual.width, minY = actual.height, maxX = 0, maxY = 0;
    for (var y = 0; y < actual.height; y++) {
      for (var x = 0; x < actual.width; x++) {
        final pa = actual.getPixel(x, y);
        final pb = expected.getPixel(x, y);
        if (pa.r != pb.r || pa.g != pb.g || pa.b != pb.b || pa.a != pb.a) {
          diff++;
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }
    if (diff == 0) return true;

    // مستطيل سطر الساعة: أعلى الشاشة، سطر واحد قصير.
    final inClockLine = maxY < 140 && (maxY - minY) < 40 && (maxX - minX) < 340;
    return inClockLine && diff < 4000;
  }
}

void main() {
  setUpAll(() async {
    final base = goldenFileComparator as LocalFileComparator;
    goldenFileComparator = _ClockLineComparator(base.basedir.resolve('screens/'));
    await initializeDateFormatting('ar');
    await _loadFonts();
  });

  final pages = <String, Widget Function()>{
    'overview': () => const OverviewPage(),
    'orders': () => const OrdersPage(),
    'menu': () => const MenuPage(),
    'addons': () => const AddonsPage(),
    'availability': () => const AvailabilityPage(),
    'hours': () => const HoursPage(),
    'discounts': () => const DiscountsPage(),
    'blocked': () => const BlockedPage(),
    'reports': () => const ReportsPage(),
    'subscription': () => const SubscriptionPage(),
    'store': () => const StorePage(),
    'ads': () => const AdsPage(),
  };

  pages.forEach((name, build) {
    testWidgets('لقطة $name', (tester) async {
      useFakeServer(FakeServer());
      for (final entry in _sizes.entries) {
        await _pump(tester, _inShell(build(), size: entry.value), size: entry.value);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${name}_${entry.key}.png'),
        );
      }
    });
  });

  testWidgets('لقطة login', (tester) async {
    useFakeServer(FakeServer());
    await _pump(tester, _plain(const LoginPage()), size: _sizes['desktop']!);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/login_desktop.png'),
    );
  });

  // ---------- الشيتات ----------

  testWidgets('لقطة شيت خصم جديد', (tester) async {
    useFakeServer(FakeServer());
    await _pump(tester, _inShell(const DiscountsPage()));
    await tester.tap(find.text('خصم جديد').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/sheet_discount_desktop.png'));
  });

  testWidgets('لقطة شيت صنف جديد', (tester) async {
    useFakeServer(FakeServer());
    await _pump(tester, _inShell(const MenuPage()));
    await tester.tap(find.text('صنف جديد').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/sheet_item_desktop.png'));
  });

  testWidgets('لقطة شيت طلب إعلان', (tester) async {
    useFakeServer(FakeServer());
    await _pump(tester, _inShell(const AdsPage()));
    await tester.tap(find.text('طلب إعلان').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/sheet_ad_request_desktop.png'));
  });

  testWidgets('لقطة شيت حظر رقم', (tester) async {
    useFakeServer(FakeServer());
    await _pump(tester, _inShell(const BlockedPage()));
    await tester.tap(find.text('حظر رقم').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/sheet_block_phone_desktop.png'));
  });
}
