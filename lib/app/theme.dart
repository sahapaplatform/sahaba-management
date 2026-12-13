import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// خط اللوحة. أي TextStyle في الثيم بيستبدل الستايل الافتراضي (زي chipTheme.labelStyle)
/// لازم ياخده معاه، وإلا Flutter بيرجع لخط المنصة اللي مفيهوش عربي على الويب ⇒ مربعات.
const kFont = 'Cairo';

/// ثيم اللوحة الوحيد: Material 3، خط Cairo، ولون سحابة الأخضر.
ThemeData buildTheme() => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: kBrand).copyWith(primary: kBrand),
      useMaterial3: true,
      fontFamily: 'Cairo',
      fontFamilyFallback: const ['Noto Sans Arabic', 'Segoe UI', 'Roboto', 'sans-serif'],
      textTheme: const TextTheme(
        headlineSmall: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, height: 1.3),
        titleLarge: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.35),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.4),
        titleSmall: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.4),
        bodyLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, height: 1.6),
        bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.6),
        bodySmall: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400, height: 1.5),
        labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, height: 1.4),
      ),
      scaffoldBackgroundColor: kBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: kInk,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: kLine,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: kFont, fontSize: 18, fontWeight: FontWeight.w800, color: kInk),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: kLine),
        ),
      ),
      dividerTheme: const DividerThemeData(color: kLine, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: kBrand,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          textStyle: const TextStyle(fontFamily: kFont, fontSize: 14.5, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: kBrand,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          side: const BorderSide(color: kLine),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: kBrand),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(fontFamily: kFont, color: kMuted, fontSize: 13.5),
        labelStyle: const TextStyle(fontFamily: kFont, fontSize: 13.5, color: kMuted),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: kLine)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: kLine)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: kBrand, width: 1.6)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? kBrand : const Color(0xFFCBD5CE)),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: kInk,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        titleTextStyle: const TextStyle(fontFamily: kFont, fontSize: 17, fontWeight: FontWeight.w800, color: kInk),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: kBrand),
      chipTheme: ChipThemeData(
        backgroundColor: kBrandTint,
        labelStyle: const TextStyle(fontFamily: kFont, fontSize: 12, fontWeight: FontWeight.w600, color: kInk),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: kBrand,
        unselectedLabelColor: kMuted,
        labelStyle: TextStyle(fontFamily: kFont, fontWeight: FontWeight.w700, fontSize: 13.5),
        unselectedLabelStyle: TextStyle(fontFamily: kFont, fontWeight: FontWeight.w500, fontSize: 13.5),
        indicatorColor: kBrand,
        dividerColor: kLine,
      ),
    );

/// السحب بالماوس بيسكرول زى الإصبع، وكل قايمة بتفضل قابلة للسحب.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();
  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.unknown,
      };
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics());
}
