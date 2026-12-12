import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/routes.dart';
import '../../store/domain/store_settings_repo.dart';
import '../../../core/platform/route_url.dart';
import 'shell_state.dart';

/// الهيكل: مين الشاشة الحالية، وإزاي بنوصلها (العنوان + التاب)،
/// وتبويب الإعلانات ظاهر ولا لأ حسب بيانات المتجر.
class ShellCubit extends Cubit<ShellState> {
  ShellCubit(this._store) : super(const ShellState()) {
    _store.addListener(_sync);
  }

  final StoreSettingsRepo _store;

  /// أول مرة: المسار اللي في العنوان هو الحكم — معروف بيفتح تابته، ومجهول
  /// بيروح «نظرة عامة». التاب المحفوظ بيتستخدم بس لما العنوان مفيهوش مسار.
  void init() {
    final i = initialScreenIndex(urlPath: urlPath(), storedPath: storedPath());
    writeUrl(appRoutes[i].path);
    storePath(appRoutes[i].path);
    emit(state.copyWith(index: i));
    // بيانات المتجر بتحكم تبويب الإعلانات.
    _store.load(quiet: true);
    _sync();
  }

  void go(int k) {
    if (k == state.index) return;
    emit(state.copyWith(index: k, generation: state.generation + 1));
    writeUrl(appRoutes[k].path);
    storePath(appRoutes[k].path);
  }

  void _sync() {
    if (isClosed) return;
    final info = _store.info;
    final adsEnabled = info?['ads_enabled'] == true;
    // الإعلانات مقفولة للمتجر: التبويب بيتشال، والمسار نفسه كمان مابيفتحش.
    final offAds = info != null && !adsEnabled && appRoutes[state.index].path == 'ads';
    if (offAds) {
      go(0);
    }
    emit(state.copyWith(adsEnabled: adsEnabled));
  }

  @override
  Future<void> close() {
    _store.removeListener(_sync);
    return super.close();
  }
}
