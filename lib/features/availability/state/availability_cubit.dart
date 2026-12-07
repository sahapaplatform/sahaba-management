import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/availability_repo.dart';
import 'availability_state.dart';

/// الإيقاف والإخفاء: تحميل الأصناف وتقسيمها، وتغيير إتاحة صنف/مجموعة/خيار.
class AvailabilityCubit extends Cubit<AvailabilityState> {
  AvailabilityCubit(this._repo) : super(const AvailabilityState()) {
    _repo.addListener(_sync);
    _sync();
  }

  final AvailabilityRepo _repo;

  void start() {
    _repo.load();
    _sync();
  }

  void refresh() => _repo.load();

  void _sync() {
    if (isClosed) return;
    final items = _repo.items;
    final byCategory = <String, List<Map<String, dynamic>>>{};
    for (final it in items) {
      final c = '${it['category'] ?? 'بدون قسم'}';
      byCategory.putIfAbsent(c, () => []).add(it);
    }
    emit(AvailabilityState(
      items: items,
      byCategory: byCategory,
      loading: _repo.loading,
      error: _repo.error,
    ));
  }

  /// بيرجع true لو نجح — الشاشة هي اللي بتطلع الرسالة.
  Future<bool> setAvailable(Map<String, dynamic> item, bool available) =>
      _guard(() => _repo.setItemAvailable(item, available));

  Future<bool> setGroupActive(Map<String, dynamic> group, bool active) =>
      _guard(() => _repo.setGroupActive(group, active));

  Future<bool> setOptionActive(Map<String, dynamic> option, bool active) =>
      _guard(() => _repo.setOptionActive(option, active));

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
