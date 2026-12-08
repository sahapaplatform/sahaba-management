// حارس: نصوص شاشة التحميل في الويب بيترسمها المتصفح قبل ما Flutter يشتغل،
// فلو اتسابت على خط الجهاز بتطلع مربعات على أي جهاز مفيهوش خط عربي (لينكس/CI،
// أو ويندوز نضيف). لازم @font-face على خط مقصوص مضمّن مع التطبيق على نفس
// الدومين، وشاشة التحميل تستخدمه.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _font = 'web/fonts/splash-arabic.ttf';

/// كل الـcodepoints في جدول cmap (فورمات 4 و12).
Set<int> _cmapOf(String path) {
  final b = File(path).readAsBytesSync();
  int u16(int o) => (b[o] << 8) | b[o + 1];
  int u32(int o) => (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

  final numTables = u16(4);
  var cmapOff = -1;
  for (var i = 0; i < numTables; i++) {
    final rec = 12 + i * 16;
    if (String.fromCharCodes(b.sublist(rec, rec + 4)) == 'cmap') {
      cmapOff = u32(rec + 8);
      break;
    }
  }
  if (cmapOff < 0) throw StateError('مفيش cmap في $path');

  final out = <int>{};
  final n = u16(cmapOff + 2);
  for (var i = 0; i < n; i++) {
    final rec = cmapOff + 4 + i * 8;
    final off = cmapOff + u32(rec + 4);
    final format = u16(off);
    if (format == 4) {
      final segX2 = u16(off + 6);
      final segs = segX2 ~/ 2;
      final endOff = off + 14;
      final startOff = endOff + segX2 + 2;
      final deltaOff = startOff + segX2;
      final rangeOff = deltaOff + segX2;
      for (var s = 0; s < segs; s++) {
        final end = u16(endOff + s * 2);
        final start = u16(startOff + s * 2);
        final delta = u16(deltaOff + s * 2);
        final ro = u16(rangeOff + s * 2);
        for (var c = start; c <= end && c != 0xFFFF; c++) {
          int g;
          if (ro == 0) {
            g = (c + delta) & 0xFFFF;
          } else {
            final gi = rangeOff + s * 2 + ro + (c - start) * 2;
            if (gi + 1 >= b.length) continue;
            g = u16(gi);
            if (g != 0) g = (g + delta) & 0xFFFF;
          }
          if (g != 0) out.add(c);
        }
      }
    } else if (format == 12) {
      final groups = u32(off + 12);
      for (var g = 0; g < groups; g++) {
        final o = off + 16 + g * 12;
        final start = u32(o);
        final end = u32(o + 4);
        for (var c = start; c <= end; c++) {
          out.add(c);
        }
      }
    }
  }
  return out;
}

void main() {
  final html = File('web/index.html').readAsStringSync();

  test('@font-face للعربي موجود وبيشاور على خط من نفس الدومين', () {
    expect(html.contains('@font-face'), isTrue,
        reason: 'مفيش @font-face — نصوص الشاشة هتعتمد على خط الجهاز وتطلع مربعات');
    expect(html.contains("font-family: 'SahabaSplash'"), isTrue,
        reason: 'اسم عيلة الخط في @font-face مش SahabaSplash');
    expect(html.contains("url('fonts/splash-arabic.ttf')"), isTrue,
        reason: 'الخط لازم يتحمّل من ملف مع التطبيق على نفس الدومين');
    final face = html.substring(
        html.indexOf('@font-face'), html.indexOf('}', html.indexOf('@font-face')));
    expect(face.contains('http'), isFalse,
        reason: 'الخط لازم يكون من نفس الدومين، مش CDN خارجي زي gstatic');
    expect(File(_font).existsSync(), isTrue,
        reason: '$_font مش موجود — الشاشة هتقع على خط الجهاز');
  });

  test('شاشة التحميل بتستخدم الخط المقصوص', () {
    expect(html.contains('id="splash"'), isTrue, reason: 'مفيش شاشة تحميل');
    expect(html.contains("'SahabaSplash'"), isTrue,
        reason: 'الشاشة مش بتستخدم SahabaSplash');
    final rule = html.substring(html.indexOf('#splash {'), html.indexOf('}', html.indexOf('#splash {')));
    expect(rule.contains("'SahabaSplash'"), isTrue,
        reason: 'قاعدة #splash مش بتحدد الخط المقصوص — النصوص جواها هتقع على خط الجهاز');
  });

  test('الخط المقصوص بيغطي كل حرف في index.html', () {
    // كل حرف غير ASCII في الصفحة (نص الشاشة ورسايل الحالة كلها) لازم يكون
    // في الخط المقصوص، وإلا الحرف ده هيطلع مربع على جهاز مفيهوش عربي.
    final needed = html.runes.where((r) => r > 0x7F).toSet();
    expect(needed, isNotEmpty, reason: 'مفيش نص عربي؟');

    final covered = _cmapOf(_font);
    final missing = needed.where((r) => !covered.contains(r)).toList();
    expect(missing, isEmpty,
        reason: 'الحروف دي مش في الخط المقصوص: ${missing.map(String.fromCharCode).join()}'
            ' — أعد توليد $_font بالحروف الجديدة');
  });
}
