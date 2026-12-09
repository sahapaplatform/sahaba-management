import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';

/// ريبو النظرة العامة: طلبات النهاردة وحالة الباقة.
class OverviewRepo {
  OverviewRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  List<Map<String, dynamic>> get orders => _store.orders;
  bool get loading => _store.ordersLoading;
  bool get error => _store.ordersError;
  Map<String, dynamic>? get subscription => _store.subscription;
  bool get accountsLoading => _store.accountsLoading;
  bool get accountsError => _store.accountsError;

  /// رد السيرفر لـmerchant/reports (المصدر الصح لأرقام النهاردة).
  Map<String, dynamic>? get report => _store.report;

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> loadOrders() => _store.loadOrders();
  Future<void> loadAccounts() => _store.loadAccounts();
  Future<void> loadReport(String range) => _store.loadReport(range);
}
