import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/subscription_repo.dart';
import 'subscription_state.dart';

/// الاشتراك والفواتير: تحميل الباقة والمستحق. مفيش أي حساب في التطبيق.
class SubscriptionCubit extends Cubit<SubscriptionUiState> {
  SubscriptionCubit(this._repo)
      : super(SubscriptionUiState(
          subscription: _repo.subscription,
          billing: _repo.billing,
          payments: _repo.payments,
          paymentsLoading: _repo.paymentsLoading,
          paymentsError: _repo.paymentsError,
          paymentsHidden: _repo.paymentsHidden,
          paymentsHasMore: _repo.paymentsHasMore,
          invoiceMonths: _repo.invoiceMonths,
          invoiceEntries: _repo.invoiceEntries,
          invoicesError: _repo.invoicesError,
          billingDetail: _repo.billingDetail,
        )) {
    _repo.addListener(_sync);
  }

  final SubscriptionRepo _repo;

  void start() {
    _repo.load();
    _sync();
  }

  void refresh() => _repo.load();

  /// «حمّل أكتر»: مفيش has_more من السيرفر — بنرفع الـoffset لحد ما الصفحة
  /// تيجي أقل من الـlimit (الريبو بيقرر من طول الصفحة).
  void loadMorePayments() => _repo.loadMorePayments();

  void _sync() {
    if (isClosed) return;
    emit(SubscriptionUiState(
      subscription: _repo.subscription,
      billing: _repo.billing,
      payments: _repo.payments,
      paymentsLoading: _repo.paymentsLoading,
      paymentsError: _repo.paymentsError,
      paymentsHidden: _repo.paymentsHidden,
      paymentsHasMore: _repo.paymentsHasMore,
      invoiceMonths: _repo.invoiceMonths,
      invoiceEntries: _repo.invoiceEntries,
      invoicesError: _repo.invoicesError,
      billingDetail: _repo.billingDetail,
      loading: _repo.loading,
      error: _repo.error,
    ));
  }

  @override
  Future<void> close() {
    _repo.removeListener(_sync);
    return super.close();
  }
}
