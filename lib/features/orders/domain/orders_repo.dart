import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';

/// ريبو الطلبات: الشاشة والـcubit بيتكلموا مع ده، مش مع `StoreRepo` على طول.
/// النداءات نفسها لسه على `StoreRepo` في المرحلة دي، لأن `StoreRepo` هو اللي
/// بيغذّي النظرة العامة كمان؛ لما يتقسّم على الفيتشرز، النداء بينتقل هنا
/// من غير ما الشاشة تتغيّر.
class OrdersRepo {
  OrdersRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  List<Map<String, dynamic>> get orders => _store.orders;
  bool get loading => _store.ordersLoading;
  bool get error => _store.ordersError;
  DateTime? get lastLoadedAt => _store.ordersAt;
  bool get loadingOlder => _store.loadingOlder;
  bool get searchAvailable => _store.merchantAvailable;

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> load({bool quiet = false}) => _store.loadOrders(quiet: quiet);
  Future<void> loadOlder() => _store.loadOlderOrders();
  Future<List<Map<String, dynamic>>> search(String q) => _store.searchOrders(q);
}
