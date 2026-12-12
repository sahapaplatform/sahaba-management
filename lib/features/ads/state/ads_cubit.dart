import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/ads_repo.dart';
import 'ads_state.dart';

/// الإعلانات: تحميل الحملات والطلبات، وطلب إعلان جديد.
class AdsCubit extends Cubit<AdsState> {
  AdsCubit(this._repo)
      : super(AdsState(ads: _repo.ads, canRequest: _repo.canRequest)) {
    _repo.addListener(_sync);
  }

  final AdsRepo _repo;

  void start() {
    _repo.load();
    _sync();
  }

  void refresh() => _repo.load();

  void _sync() {
    if (isClosed) return;
    emit(AdsState(
      ads: _repo.ads,
      loading: _repo.loading,
      error: _repo.error,
      canRequest: _repo.canRequest,
    ));
  }

  Future<void> request(Map<String, dynamic> body) => _repo.request(body);

  @override
  Future<void> close() {
    _repo.removeListener(_sync);
    return super.close();
  }
}
