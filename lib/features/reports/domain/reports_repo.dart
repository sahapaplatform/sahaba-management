import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';

/// ريبو التقارير: الفترة المختارة وتقريرها من دالة اللوحة.
///
/// 2026-12-10: الفترة هنا بقت خاصة بشاشة التقارير. قبل كده كانت بتتقرا من
/// `StoreRepo` المشترك، فمجرد فتح النظرة العامة (بتحمّل today) كان
/// بيغيّر فترة التقارير وردها. دلوقتي كل شاشة على ردها.
class ReportsRepo {
  ReportsRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  String _range = 'week';

  Map<String, dynamic>? get report => _store.reportFor(_range);
  String get range => _range;
  bool get loading => _store.reportLoadingFor(_range);
  bool get error => _store.reportErrorFor(_range);

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> load(String range) {
    _range = range;
    return _store.loadReport(range);
  }
}
