import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/overview_repo.dart';
import 'overview_state.dart';
import '../../../core/utils/format.dart';

/// متوسط الفاتورة: مبيعات اليوم مقسومة على عدد الطلبات اللي اتحسبت فعلًا.
/// الطلب الملغي مالوش مبيعات، فمايصحّش يبقى في المقام: كان بيقلل المتوسط
/// (٣٦٩.٧٠ ÷ ٤ = ٩٢.٤٣ بدل ١٢٣.٢٣) والتقارير بتقول الرقم الصح.
num averageInvoice(List<Map<String, dynamic>> today) {
  final counted = today.where((o) => '${o['status']}' != 'cancelled');
  if (counted.isEmpty) return 0;
  final sales =
      counted.fold<num>(0, (a, o) => a + (num.tryParse('${o['total'] ?? 0}') ?? 0));
  return sales / counted.length;
}

/// عدد «طلبات جديدة»: كل الطلبات اللي حالتها new، مهما كان تاريخها.
/// شاشة الاستقبال بتعدّها بنفس الطريقة («جديد ٩»)، وكان الكارت هنا بيعدّ
/// طلبات النهاردة بس — فكان بيقول ٠ وفيه ٩ طلبات مستنية من أيام فاتت.
int newOrdersCount(List<Map<String, dynamic>> orders) =>
    orders.where((o) => '${o['status']}' == 'new').length;

/// النظرة العامة: تحميل الطلبات وحساب أرقام النهاردة.
class OverviewCubit extends Cubit<OverviewState> {
  OverviewCubit(this._repo) : super(const OverviewState()) {
    _repo.addListener(_sync);
  }

  final OverviewRepo _repo;

  void start() {
    _repo.loadOrders();
    _repo.loadAccounts();
    _sync();
  }

  void refresh() => _repo.loadOrders();

  void _sync() {
    if (isClosed) return;
    final orders = _repo.orders;
    final now = clockNow();
    final today = orders.where((o) {
      final d = DateTime.tryParse('${o['created_at']}')?.toLocal();
      return d != null && d.year == now.year && d.month == now.month && d.day == now.day;
    }).toList();
    final counted = today.where((o) => '${o['status']}' != 'cancelled');
    final sales =
        counted.fold<num>(0, (a, o) => a + (num.tryParse('${o['total'] ?? 0}') ?? 0));
    emit(OverviewState(
      orders: orders,
      today: today,
      sales: sales,
      fresh: newOrdersCount(orders),
      average: averageInvoice(today),
      subscription: _repo.subscription,
      loading: _repo.loading,
      error: _repo.error,
      accountsLoading: _repo.accountsLoading,
      accountsError: _repo.accountsError,
    ));
  }

  @override
  Future<void> close() {
    _repo.removeListener(_sync);
    return super.close();
  }
}
