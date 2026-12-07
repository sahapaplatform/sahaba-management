import 'package:equatable/equatable.dart';

/// حالة شاشة الطلبات: التاب والبحث (حالة الواجهة) + البيانات المحمّلة.
class OrdersState extends Equatable {
  final String tab;
  final String query;
  final bool searching;
  final List<Map<String, dynamic>>? remote;
  final List<Map<String, dynamic>> orders;
  final bool loading;
  final bool error;
  final DateTime? lastLoadedAt;
  final bool loadingOlder;

  const OrdersState({
    this.tab = 'all',
    this.query = '',
    this.searching = false,
    this.remote,
    this.orders = const [],
    this.loading = false,
    this.error = false,
    this.lastLoadedAt,
    this.loadingOlder = false,
  });

  OrdersState copyWith({
    String? tab,
    String? query,
    bool? searching,
    List<Map<String, dynamic>>? remote,
    bool clearRemote = false,
    List<Map<String, dynamic>>? orders,
    bool? loading,
    bool? error,
    DateTime? lastLoadedAt,
    bool? loadingOlder,
  }) =>
      OrdersState(
        tab: tab ?? this.tab,
        query: query ?? this.query,
        searching: searching ?? this.searching,
        remote: clearRemote ? null : (remote ?? this.remote),
        orders: orders ?? this.orders,
        loading: loading ?? this.loading,
        error: error ?? this.error,
        lastLoadedAt: lastLoadedAt ?? this.lastLoadedAt,
        loadingOlder: loadingOlder ?? this.loadingOlder,
      );

  @override
  List<Object?> get props =>
      [tab, query, searching, remote, orders, loading, error, lastLoadedAt, loadingOlder];
}
