import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';

/// ريبو الإضافات (مجموعات الخيارات): الشاشة والـcubit بيتكلموا مع ده.
class AddonsRepo {
  AddonsRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  List<Map<String, dynamic>> get groups => _store.addons;
  bool get loading => _store.addonsLoading;
  bool get error => _store.addonsError;

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> load() => _store.loadAddons();
  Future<void> createGroup(String name) => _store.createGroup(name);
  Future<void> updateGroup(String id, Map<String, dynamic> body) => _store.updateGroup(id, body);
  Future<void> deleteGroup(String id) => _store.deleteGroup(id);
  Future<void> createOption(String groupId, String name, num price) =>
      _store.createOption(groupId, name, price);
  Future<void> updateOption(String id, Map<String, dynamic> body) => _store.updateOption(id, body);
  Future<void> deleteOption(String id) => _store.deleteOption(id);
}
