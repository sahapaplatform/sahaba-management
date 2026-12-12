import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/addons_repo.dart';
import 'addons_state.dart';

/// الإضافات: التحميل وإنشاء/تعديل/حذف المجموعات والخيارات.
class AddonsCubit extends Cubit<AddonsState> {
  AddonsCubit(this._repo) : super(AddonsState(groups: _repo.groups)) {
    _repo.addListener(_sync);
  }

  final AddonsRepo _repo;

  void start() {
    _repo.load();
    _sync();
  }

  void _sync() {
    if (isClosed) return;
    emit(AddonsState(groups: _repo.groups, loading: _repo.loading, error: _repo.error));
  }

  void refresh() => _repo.load();

  Future<void> createGroup(String name) => _repo.createGroup(name);
  Future<void> updateGroup(String id, Map<String, dynamic> body) => _repo.updateGroup(id, body);
  Future<void> deleteGroup(String id) => _repo.deleteGroup(id);
  Future<void> createOption(String groupId, String name, num price) =>
      _repo.createOption(groupId, name, price);
  Future<void> updateOption(String id, Map<String, dynamic> body) => _repo.updateOption(id, body);
  Future<void> deleteOption(String id) => _repo.deleteOption(id);

  @override
  Future<void> close() {
    _repo.removeListener(_sync);
    return super.close();
  }
}
