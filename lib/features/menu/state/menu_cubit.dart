import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/menu_repo.dart';
import 'menu_state.dart';

/// المنيو: التحميل، البحث، ترتيب الأقسام والأصناف، وإتاحة الصنف.
class MenuCubit extends Cubit<MenuState> {
  MenuCubit(this._repo) : super(MenuState(categories: _repo.categories)) {
    _repo.addListener(_sync);
  }

  final MenuRepo _repo;

  void start() {
    _repo.load();
    _sync();
  }

  void _sync() {
    if (isClosed) return;
    emit(state.copyWith(
      categories: _repo.categories,
      loading: _repo.loading,
      error: _repo.error,
    ));
  }

  void refresh() => _repo.load();

  void search(String value) => emit(state.copyWith(query: value));

  Future<bool> moveCategory(String id, int delta) =>
      _guard(() => _repo.moveCategory(id, delta));

  Future<bool> moveItem(String catId, String itemId, int delta) =>
      _guard(() => _repo.moveItem(catId, itemId, delta));

  Future<bool> setAvailable(Map<String, dynamic> item, bool available) =>
      _guard(() => _repo.setItemAvailable(item, available));

  /// بيرجع true لو نجح — الشاشة هي اللي بتطلع الرسالة.
  Future<bool> _guard(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> close() {
    _repo.removeListener(_sync);
    return super.close();
  }
}
