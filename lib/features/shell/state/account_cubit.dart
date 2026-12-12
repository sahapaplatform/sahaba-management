import 'package:flutter_bloc/flutter_bloc.dart';

import '../../account/domain/account_repo.dart';
import 'account_state.dart';

/// حساب المتجر: مستحقات/اشتراك خلص. النداء على `AccountRepo`،
/// والـcubit هو اللي بيعرض الحالة للشريط.
class AccountCubit extends Cubit<AccountState> {
  AccountCubit(this._repo) : super(const AccountState()) {
    _repo.addListener(_sync);
  }

  final AccountRepo _repo;

  void load() {
    _repo.load();
    _sync();
  }

  void _sync() {
    if (isClosed) return;
    emit(AccountState(
      blocked: _repo.blocked,
      expired: _repo.expired,
      balance: num.tryParse('${_repo.account?['balance'] ?? 0}')?.toDouble() ?? 0,
      supportPhone: _repo.supportWhatsApp,
      canTakeOrders: _repo.canTakeOrders,
      debtOverLimit: _repo.debtOverLimit,
    ));
  }

  @override
  Future<void> close() {
    _repo.removeListener(_sync);
    return super.close();
  }
}
