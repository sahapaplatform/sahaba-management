import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/reports_repo.dart';
import 'reports_state.dart';

/// التقارير: اختيار الفترة وتحميل تقريرها. كل الأرقام من السيرفر.
class ReportsCubit extends Cubit<ReportsState> {
  ReportsCubit(this._repo) : super(ReportsState(range: _repo.range)) {
    _repo.addListener(_sync);
  }

  final ReportsRepo _repo;

  void start() {
    _repo.load(state.range);
    _sync();
  }

  void _sync() {
    if (isClosed) return;
    emit(ReportsState(
      range: _repo.range,
      report: _repo.report,
      loading: _repo.loading,
      error: _repo.error,
    ));
  }

  void selectRange(String range) => _repo.load(range);

  void refresh() => _repo.load(state.range);

  @override
  Future<void> close() {
    _repo.removeListener(_sync);
    return super.close();
  }
}
