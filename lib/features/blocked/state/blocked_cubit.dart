import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/blocked_repo.dart';
import 'blocked_state.dart';

/// المحظورين: التحميل، حظر رقم، ورفع الحظر.
class BlockedCubit extends Cubit<BlockedState> {
  BlockedCubit(this._repo) : super(BlockedState(numbers: _repo.numbers)) {
    _repo.addListener(_sync);
  }

  final BlockedRepo _repo;

  void start() {
    _repo.load();
    _sync();
  }

  void _sync() {
    if (isClosed) return;
    emit(BlockedState(numbers: _repo.numbers, loading: _repo.loading, error: _repo.error));
  }

  void refresh() => _repo.load();

  Future<void> block(String phone, {String? note}) => _repo.block(phone, note: note);

  Future<void> unblock(String id) => _repo.unblock(id);

  @override
  Future<void> close() {
    _repo.removeListener(_sync);
    return super.close();
  }
}
