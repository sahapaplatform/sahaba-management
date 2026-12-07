import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';

/// ريبو الخصومات: القايمة، الإنشاء/التعديل/المسح، وأصناف المنيو اللي الخصم
/// بيتحدد عليها.
class DiscountsRepo {
  DiscountsRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  List<Map<String, dynamic>> get discounts => _store.discounts;
  bool get loading => _store.discountsLoading;
  bool get error => _store.discountsError;
  List<Map<String, dynamic>> get menuCategories => _store.menu;
  bool get menuLoading => _store.menuLoading;

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> load() => _store.loadDiscounts();
  Future<void> loadMenu() => _store.loadMenu(quiet: true);
  Future<void> create(Map<String, dynamic> body) => _store.createDiscount(body);
  Future<void> update(String id, Map<String, dynamic> body) => _store.updateDiscount(id, body);
  Future<void> delete(String id) => _store.deleteDiscount(id);
}
