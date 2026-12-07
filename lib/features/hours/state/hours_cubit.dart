import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/hours_repo.dart';
import 'hours_state.dart';

/// المواعيد: المسودة، تعديلها، وحفظ الأسبوع مرة واحدة.
class HoursCubit extends Cubit<HoursState> {
  HoursCubit(this._repo) : super(HoursState(draft: emptyWeek())) {
    _repo.addListener(_sync);
  }

  final HoursRepo _repo;

  static List<Map<String, dynamic>> emptyWeek() => [
        for (var d = 0; d < 7; d++)
          {'day_of_week': d, 'is_closed': false, 'opens_at': '10:00', 'closes_at': '23:00'},
      ];

  /// أول تحميل: بنقرا المواعيد من السيرفر ونبني المسودة منها.
  Future<void> start() async {
    _sync();
    await _repo.load();
    if (isClosed) return;
    emit(state.copyWith(
        draft: _fromRepo(),
        loading: _repo.loading,
        error: _repo.error,
        loadedCount: _repo.hours.length));
  }

  List<Map<String, dynamic>> _fromRepo() {
    final byDay = {for (final h in _repo.hours) h['day_of_week']: h};
    return [
      for (var d = 0; d < 7; d++)
        {
          'day_of_week': d,
          'is_closed': byDay[d]?['is_closed'] == true,
          'opens_at': _hhmm(byDay[d]?['opens_at']) ?? '10:00',
          'closes_at': _hhmm(byDay[d]?['closes_at']) ?? '23:00',
        },
    ];
  }

  static String? _hhmm(dynamic v) {
    final s = '${v ?? ''}';
    if (s.length < 5) return null;
    return s.substring(0, 5);
  }

  void _sync() {
    if (isClosed) return;
    emit(state.copyWith(
        loading: _repo.loading, error: _repo.error, loadedCount: _repo.hours.length));
  }

  void refresh() => start();

  void setClosed(int day, bool closed) {
    final draft = [
      for (final d in state.draft) Map<String, dynamic>.from(d),
    ];
    draft[day]['is_closed'] = closed;
    emit(state.copyWith(draft: draft, dirty: true));
  }

  void setTime(int day, {required bool open, required String hhmm}) {
    final draft = [
      for (final d in state.draft) Map<String, dynamic>.from(d),
    ];
    draft[day][open ? 'opens_at' : 'closes_at'] = hhmm;
    emit(state.copyWith(draft: draft, dirty: true));
  }

  /// بيرجع true لو اتحفظ — الشاشة هي اللي بتطلع الرسالة.
  Future<bool> save() async {
    if (state.saving) return false;
    emit(state.copyWith(saving: true));
    try {
      await _repo.save(state.draft);
      if (isClosed) return true;
      emit(state.copyWith(saving: false, dirty: false));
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
