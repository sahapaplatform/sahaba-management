import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';

/// ريبو التقارير: الفترة المختارة وتقريرها من دالة اللوحة.
class ReportsRepo {
  ReportsRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  Map<String, dynamic>? get report => _store.report;
  String get range => _store.reportFrom;
  bool get loading => _store.reportLoading;
  bool get error => _store.reportError;

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> load(String range) => _store.loadReport(range);
}
