import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/store_settings_repo.dart';
import 'store_state.dart';

/// إعدادات المتجر: تحميل البيانات وتعبئة الخانات الناقصة.
class StoreSettingsCubit extends Cubit<StoreSettingsState> {
  StoreSettingsCubit(this._repo) : super(const StoreSettingsState()) {
    _repo.addListener(_sync);
  }

  final StoreSettingsRepo _repo;

  void start() {
    _repo.load();
    // رقم الدعم جوه شاشة الحساب؛ بنجيبه هنا كمان عشان زرار الواتساب.
    _repo.loadAccount();
    _sync();
  }

  void refresh() => _repo.load();

  void _sync() {
    if (isClosed) return;
    // بنبني الحالة من الأول عشان supportPhone يقدر يرجع null تانى.
    emit(StoreSettingsState(
      info: _repo.info,
      supportPhone: _repo.supportPhone,
      loading: _repo.loading,
      error: _repo.error,
      saving: state.saving,
    ));
  }

  /// بيرجع true لو اتحفظ — الشاشة هي اللي بتطلع الرسالة.
  Future<bool> fill(Map<String, String> patch) async {
    emit(state.copyWith(saving: true));
    try {
      await _repo.fillFields(patch);
      if (isClosed) return true;
      emit(state.copyWith(saving: false));
      return true;
    } catch (_) {
      if (isClosed) return false;
      emit(state.copyWith(saving: false));
      return false;
    }
  }

  @override
  Future<void> close() {
    _repo.removeListener(_sync);
    return super.close();
  }
}
