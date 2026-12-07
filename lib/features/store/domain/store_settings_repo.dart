import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';

/// ريبو إعدادات المتجر: بيانات المتجر وتعبئة الخانات الناقصة.
class StoreSettingsRepo {
  StoreSettingsRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  Map<String, dynamic>? get info => _store.storeInfo;
  bool get loading => _store.storeLoading;
  bool get error => _store.storeError;
  String? get supportPhone => _store.supportWhatsApp;

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> load() => _store.loadStore();
  Future<void> loadAccount() => _store.loadAccount(quiet: true);
  Future<void> fillFields(Map<String, String> patch) => _store.fillStoreFields(patch);
}
