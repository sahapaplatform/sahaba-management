import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';

/// ريبو المواعيد: قراءة ساعات المتجر وحفظها.
class HoursRepo {
  HoursRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  List<Map<String, dynamic>> get hours => _store.hours;
  bool get loading => _store.hoursLoading;
  bool get error => _store.hoursError;

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> load() => _store.loadHours();
  Future<void> save(List<Map<String, dynamic>> week) => _store.saveHours(week);
}
