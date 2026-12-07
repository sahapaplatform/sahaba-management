import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/store_repo.dart';
import 'account_state.dart';

/// حساب المتجر: مستحقات/اشتراك خلص. النداء لسه على `StoreRepo` في المرحلة دي،
/// والـcubit هو اللي بيعرض الحالة للشريط.
class AccountCubit extends Cubit<AccountState> {
  AccountCubit(this._repo) : super(const AccountState()) {
    _repo.addListener(_sync);
  }

  final StoreRepo _repo;

  void load() {
    _repo.loadAccount();
    _sync();
  }

  void _sync() {
    if (isClosed) return;
    emit(AccountState(
      blocked: _repo.accountBlocked,
      expired: _repo.accountExpired,
      balance: num.tryParse('${_repo.account?['balance'] ?? 0}')?.toDouble() ?? 0,
      supportPhone: _repo.supportWhatsApp,
    ));
  }

  @override
  Future<void> close() {
    _repo.removeListener(_sync);
    return super.close();
  }
}
