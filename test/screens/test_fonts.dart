// تحميل الخطوط في الاختبارات: Cairo تحت أسماء الثيم، وأيقونات Material من الـSDK.
// من غيرها العربي والأيقونات بيطلعوا مربعات فاضية في اللقطات.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/app/theme.dart';
import 'package:sahaba_merchant/core/theme/app_colors.dart';

Future<void> loadTestFonts() async {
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

ThemeData testTheme() {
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

/// الشاشة جوه هيكل اللوحة: على الديسكتوب قايمة جانبية + المحتوى (زي shell)،
/// وعلى الموبايل الشاشة لوحدها (زي الـdrawer في التطبيق الحقيقي).
