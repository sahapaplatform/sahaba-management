import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/orders_repo.dart';
import 'orders_state.dart';

/// الطلبات: التحميل والتحديث الهادئ والبحث والتابات — الشاشة بتعرض بس.
class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit(this._repo) : super(OrdersState(orders: _repo.orders)) {
    _repo.addListener(_sync);
  }

  final OrdersRepo _repo;
  Timer? _poll;

  /// أول تحميل + تحديث هادىء كل ٢٠ ثانية: الطلب الجديد يبان من غير ما
  /// الشاشة تتحرك.
  void start() {
    _repo.load();
    _sync();
    _poll ??= Timer.periodic(const Duration(seconds: 20), (_) {
      if (!isClosed) _repo.load(quiet: true);
    });
  }

  void _sync() {
    if (isClosed) return;
    emit(state.copyWith(
      orders: _repo.orders,
      loading: _repo.loading,
      error: _repo.error,
      lastLoadedAt: _repo.lastLoadedAt,
      loadingOlder: _repo.loadingOlder,
    ));
  }

  void refresh() => _repo.load();

  void loadOlder() => _repo.loadOlder();

  void selectTab(String tab) {
    if (tab == state.tab) return;
    emit(state.copyWith(tab: tab, clearRemote: true));
  }

  /// البحث بيدور فى كل تاريخ المتجر لو الدالة الإضافية متاحة، وإلا بيدور
  /// فى الطلبات المحمّلة (آخر ٢٠٠) — والواجهة بتقول المستخدم النطاق.
  Future<void> search(String value) async {
    emit(state.copyWith(query: value));
    if (value.trim().isEmpty) {
      emit(state.copyWith(clearRemote: true));
      return;
    }
    if (!_repo.searchAvailable) return;
    emit(state.copyWith(searching: true));
    try {
      final r = await _repo.search(value);
      if (isClosed) return;
      emit(state.copyWith(remote: r, searching: false));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(clearRemote: true, searching: false));
    }
  }

  /// القايمة المعروضة: البحث لو موجود، وإلا المحمّل، مفلترة بالتاب.
  List<Map<String, dynamic>> get visible {
    final base = state.remote ?? state.orders;
    final q = state.query.trim().toLowerCase();
    return base.where((o) {
      if (!_inTab('${o['status']}')) return false;
      if (q.isEmpty) return true;
      final hay = '${o['order_number']} ${o['customer_name']} ${o['customer_phone']}'.toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  bool _inTab(String st) => switch (state.tab) {
        'all' => true,
        'new' => st == 'new',
        'active' => st == 'confirmed' || st == 'preparing' || st == 'out_for_delivery',
        'ready' => st == 'ready',
        'done' => st == 'delivered',
        'cancelled' => st == 'cancelled',
        _ => true,
      };

  @override
  Future<void> close() {
    _poll?.cancel();
    _repo.removeListener(_sync);
    return super.close();
  }
}
