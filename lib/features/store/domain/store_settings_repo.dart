import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';
import '../../account/domain/account_repo.dart';

/// ريبو إعدادات المتجر: بيانات المتجر وتعبئة الخانات الناقصة.
/// رقم الدعم جوه `AccountRepo`، فبنسمع للاتنين.
class StoreSettingsRepo {
  StoreSettingsRepo([StoreRepo? store, AccountRepo? account])
      : _store = store ?? StoreRepo.i,
        _account = account ?? AccountRepo.i;

  final StoreRepo _store;
  final AccountRepo _account;

  Map<String, dynamic>? get info => _store.storeInfo;
  bool get loading => _store.storeLoading;
  bool get error => _store.storeError;
  String? get supportPhone => _account.supportWhatsApp;

  void addListener(VoidCallback listener) {
    _store.addListener(listener);
    _account.addListener(listener);
  }

  void removeListener(VoidCallback listener) {
    _store.removeListener(listener);
    _account.removeListener(listener);
  }

  Future<void> load() => _store.loadStore();
  Future<void> loadAccount() => _account.load(quiet: true);
  Future<void> fillFields(Map<String, String> patch) => _store.fillStoreFields(patch);
}
