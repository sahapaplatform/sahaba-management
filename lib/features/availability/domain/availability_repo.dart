import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';

/// ريبو الإيقاف والإخفاء: الأصناف وإتاحتها، ومجموعات الإضافات وخياراتها.
class AvailabilityRepo {
  AvailabilityRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  List<Map<String, dynamic>> get items => _store.items;
  bool get loading => _store.itemsLoading;
  bool get error => _store.itemsError;

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> load() => _store.loadItems();
  Future<void> setItemAvailable(Map<String, dynamic> item, bool available) =>
      _store.setItemAvailable(item, available);
  Future<void> setGroupActive(Map<String, dynamic> group, bool active) =>
      _store.setGroupActive(group, active);
  Future<void> setOptionActive(Map<String, dynamic> option, bool active) =>
      _store.setOptionActive(option, active);
}
