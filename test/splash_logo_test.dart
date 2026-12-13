// حارس: شعار شاشة التحميل في الويب بيتحمّل من ملف ثابت تحت web/ (اسم من غير هاش).
// السبب (2026-12-13): البناء بيستخدم --web-content-hash، فأصول Flutter بتتسمى
// assets/.../logo.<hash>.png — وأي مسار مكتوب بالإيد في index.html بيتكسر (404 ⇒ شعار
// مكسور على شاشة التحميل). الملف اللي تحت web/ بيتنسخ زي ما هو من غير هاش.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _index = 'web/index.html';
const _logo = 'assets/images/logo.png';

void main() {
  test('شعار شاشة التحميل ملف ثابت تحت web/ ومطابق للأصل', () {
    final html = File(_index).readAsStringSync();
    final m = RegExp(r'<img[^>]*\ssrc="([^"]+)"').firstMatch(html);
    expect(m, isNotNull, reason: 'مفيش <img> لشعار شاشة التحميل في $_index');
    final src = m!.group(1)!;

    expect(src.contains('assets/'), isFalse,
        reason: 'المسار "$src" جوه assets/ — البناء بيهشّ الأصول فالمسار ده بيتكسر (404).');
    expect(src.startsWith('/') || src.startsWith('http'), isFalse,
        reason: 'المسار "$src" لازم يبقى نسبي عشان <base href> يشتغل صح.');
    expect(src.contains('?') || src.contains('#'), isFalse,
        reason: 'المسار "$src" فيه كويري/فراجمنت — مش مسار ملف ثابت.');

    final splash = File('web/$src');
    expect(splash.existsSync(), isTrue, reason: 'الملف web/$src مش موجود.');
    expect(splash.readAsBytesSync(), equals(File(_logo).readAsBytesSync()),
        reason: 'web/$src لازم يكون نفس ملف $_logo بالظبط — انسخه من جديد لو الأصل اتغيّر.');
  });
}
