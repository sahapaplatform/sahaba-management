import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';

/// ريبو المنيو: الشاشة والـcubit بيتكلموا مع ده. النداءات نفسها لسه على
/// `StoreRepo` لحد ما يتقسّم على الفيتشرز.
class MenuRepo {
  MenuRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  List<Map<String, dynamic>> get categories => _store.menu;
  bool get loading => _store.menuLoading;
  bool get error => _store.menuError;

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> load({bool quiet = false}) => _store.loadMenu(quiet: quiet);
  Future<void> moveCategory(String id, int delta) => _store.moveCategory(id, delta);
  Future<void> moveItem(String catId, String itemId, int delta) =>
      _store.moveItem(catId, itemId, delta);
  Future<void> setItemAvailable(Map<String, dynamic> item, bool available) =>
      _store.setItemAvailable(item, available);
}
