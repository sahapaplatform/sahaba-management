import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';

/// ريبو الاشتراك والفواتير: الباقة والمستحق الشهري من `merchant/account`.
/// كل الأرقام جاية من السيرفر زي ما هي.
class SubscriptionRepo {
  SubscriptionRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  Map<String, dynamic>? get subscription => _store.subscription;
  Map<String, dynamic>? get billing => _store.billing;
  /// تفصيل حساب التاجر مع المنصة من `merchant/billing` (الشهر الحالي).
  Map<String, dynamic>? get billingDetail => _store.billingDetail;
  List<Map<String, dynamic>> get payments => _store.payments;
  bool get paymentsLoading => _store.paymentsLoading;
  bool get paymentsError => _store.paymentsError;
  bool get paymentsHidden => _store.paymentsHidden;
  bool get paymentsHasMore => _store.paymentsHasMore;
  List<Map<String, dynamic>> get invoiceMonths => _store.invoiceMonths;
  List<Map<String, dynamic>> get invoiceEntries => _store.invoiceEntries;
  bool get invoicesError => _store.invoicesError;

  Future<void> loadMorePayments() => _store.loadPayments(more: true);
  bool get loading => _store.accountsLoading;
  bool get error => _store.accountsError;

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> load() => _store.loadAccounts();
}
