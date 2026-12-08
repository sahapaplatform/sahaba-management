// حارس: شاشة التحميل قعدت على ٩٢٪ ومبتفتحش (شكوى ٢٠٢٦-١٢-٠٨). السبب إن قفل
// الشاشة كان معتمد على حدث `flutter-first-frame` بس، واللي بيتسجّل بعد ما
// flutter_bootstrap.js يبدأ — فلو الإطار جه بسرعة (كاش/سيرفس وركر) الحدث
// بيتفوّت والشاشة تفضل واقفة للأبد. وكمان مفيش أي حاجة بتظهر للمستخدم لو
// التحميل وقف عند ٩٢٪: شرط الفشل كان `shown < 10` بس.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final html = File('web/index.html').readAsStringSync();

  test('مستمع أول إطار متسجّل قبل تحميل flutter_bootstrap.js', () {
    final listener = html.indexOf("addEventListener('flutter-first-frame'");
    final bootstrap = html.indexOf('flutter_bootstrap.js" async');
    expect(listener, greaterThan(0), reason: 'مفيش مستمع لأول إطار');
    expect(bootstrap, greaterThan(0), reason: 'مفيش سكربت bootstrap');
    expect(
      listener,
      lessThan(bootstrap),
      reason:
          'المستمع لازم يكون في الـhead قبل الـbootstrap، وإلا الحدث بيتفوّت',
    );
  });

  test('في فحص احتياطي للحدث اللي فات قبل تشغيل السكربت', () {
    expect(
      html.contains('if (window.__firstFrame) dismiss();'),
      isTrue,
      reason: 'مفيش فحص لعلم الإطار اللي اتسجّل قبل السكربت',
    );
    expect(
      html.contains("document.querySelector('flutter-view, flt-glass-pane')"),
      isTrue,
      reason: 'مفيش فحص لظهور شجرة Flutter كطريق تاني للقفل',
    );
  });

  test('الوقفة عند ٩٢٪ بتظهر للمستخدم مع زرار تحديث', () {
    expect(html.contains('stallTimer'), isTrue, reason: 'مفيش مؤقت وقفة');
    expect(
      html.contains('45000'),
      isTrue,
      reason: 'الوقفة لازم تظهر بعد ٤٥ ثانية من غير أول إطار',
    );
    expect(
      html.contains("id=\"splash-error-t\""),
      isTrue,
      reason: 'عنوان لوحة الوقفة لازم يكون متغيّر عشان يقول السبب الصح',
    );
  });
}
