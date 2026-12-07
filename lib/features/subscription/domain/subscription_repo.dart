import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';

/// ريبو الاشتراك والفواتير: الباقة والمستحق الشهري من `merchant/account`.
/// كل الأرقام جاية من السيرفر زي ما هي.
class SubscriptionRepo {
  SubscriptionRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  Map<String, dynamic>? get subscription => _store.subscription;
  Map<String, dynamic>? get billing => _store.billing;
  bool get loading => _store.accountsLoading;
  bool get error => _store.accountsError;

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> load() => _store.loadAccounts();
}
