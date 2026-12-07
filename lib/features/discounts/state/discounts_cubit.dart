import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/discounts_repo.dart';
import 'discounts_state.dart';

/// الخصومات: التحميل، تشغيل/وقف خصم، مسحه، وحفظ خصم جديد أو تعديله.
class DiscountsCubit extends Cubit<DiscountsState> {
  DiscountsCubit(this._repo) : super(DiscountsState(discounts: _repo.discounts)) {
    _repo.addListener(_sync);
  }

  final DiscountsRepo _repo;

  /// أول تحميل: الشاشة كانت بتحمّل بعد أول رسمة لو القايمة فاضية.
  void start() {
    if (_repo.discounts.isEmpty && !_repo.loading) _repo.load();
    _sync();
  }

  void _sync() {
    if (isClosed) return;
    emit(DiscountsState(
      discounts: _repo.discounts,
      loading: _repo.loading,
      error: _repo.error,
    ));
  }

  void refresh() => _repo.load();

  List<Map<String, dynamic>> get menuCategories => _repo.menuCategories;

  void ensureMenu() {
    if (_repo.menuCategories.isEmpty && !_repo.menuLoading) _repo.loadMenu();
  }

  Future<void> setActive(String id, bool active) => _repo.update(id, {'is_active': active});
  Future<void> create(Map<String, dynamic> body) => _repo.create(body);
  Future<void> update(String id, Map<String, dynamic> body) => _repo.update(id, body);
  Future<void> delete(String id) => _repo.delete(id);

  @override
  Future<void> close() {
    _repo.removeListener(_sync);
    return super.close();
  }
}
