import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/app_repo.dart';
import 'login_state.dart';

/// الدخول بكود المتجر: النداء والخطأ والحالة، والشاشة بتعرض بس.
class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._repo) : super(const LoginState());

  final AppRepo _repo;

  void toggleObscure() => emit(state.copyWith(obscure: !state.obscure));

  void clearError() {
    if (state.error != null) emit(state.copyWith(clearError: true));
  }

  /// بيرجع true لو الدخول نجح. تغيير الحالة نفسه جاي من `Session`
  /// عن طريق `AppCubit`، فالشاشة مش بتحوّل لوحدها.
  Future<bool> submit(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty || state.busy) return false;
    emit(state.copyWith(busy: true, clearError: true));
    final ok = await _repo.login(trimmed);
    if (isClosed) return ok;
    emit(LoginState(
      busy: false,
      error: ok ? null : _repo.session.error,
      obscure: state.obscure,
    ));
    return ok;
  }
}
