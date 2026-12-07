import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/subscription_repo.dart';
import 'subscription_state.dart';

/// الاشتراك والفواتير: تحميل الباقة والمستحق. مفيش أي حساب في التطبيق.
class SubscriptionCubit extends Cubit<SubscriptionUiState> {
  SubscriptionCubit(this._repo)
      : super(SubscriptionUiState(
          subscription: _repo.subscription,
          billing: _repo.billing,
        )) {
    _repo.addListener(_sync);
  }

  final SubscriptionRepo _repo;

  void start() {
    _repo.load();
    _sync();
  }

  void refresh() => _repo.load();

  void _sync() {
    if (isClosed) return;
    emit(SubscriptionUiState(
      subscription: _repo.subscription,
      billing: _repo.billing,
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
