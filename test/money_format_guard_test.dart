import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// حارس تنسيق الفلوس: ممنوع أي مبلغ يتنسّق بـtoStringAsFixed خارج format.dart.
/// السبب: كان فيه مكان بيقرّب لجنيه صحيح ومكان بيقطع لخانتين، فنفس الرقم يظهر
/// ١٢٨ في شاشة و١٢٨٫٧٠ في شاشة تانية. التنسيق الوحيد المسموح هو money().
void main() {
  test('مفيش toStringAsFixed على مبلغ في lib/', () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.endsWith('core/utils/format.dart'));
    for (final f in files) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (!line.contains('toStringAsFixed')) continue;
        final looksLikeMoney = line.contains('ج.م') || line.contains('جنيه');
        if (looksLikeMoney) offenders.add('${f.path}:${i + 1}: ${line.trim()}');
      }
    }
    expect(offenders, isEmpty,
        reason: 'استخدم money() من core/utils/format.dart بدل toStringAsFixed على مبالغ:\n${offenders.join('\n')}');
  });
}
