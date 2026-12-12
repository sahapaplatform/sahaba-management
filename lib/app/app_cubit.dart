import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_repo.dart';

enum AppStatus { signedOut, signedIn }

/// حالة التطبيق ككل: داخل ولا لأ، والمتجر اللي شغال عليه.
class AppState extends Equatable {
  final AppStatus status;
  final String storeName;

  const AppState({this.status = AppStatus.signedOut, this.storeName = ''});

  @override
  List<Object?> get props => [status, storeName];
}

/// بيسمع الجلسة ويحوّلها لحالة: أي تغيير في `Session` (دخول، خروج،
/// انتهاء الجلسة من أي نداء API) بيوصل هنا من غير ما الشاشات تعرف حاجة عنه.
class AppCubit extends Cubit<AppState> {
  AppCubit(this._repo) : super(_stateOf(_repo)) {
    _repo.session.addListener(_sync);
  }

  final AppRepo _repo;
  static AppState _stateOf(AppRepo repo) => AppState(
        status: repo.signedIn ? AppStatus.signedIn : AppStatus.signedOut,
        storeName: repo.storeName,
      );

  void _sync() {
    if (!isClosed) emit(_stateOf(_repo));
  }

  Future<void> logout() async {
    await _repo.logout();
    _sync();
  }

  @override
  Future<void> close() {
    _repo.session.removeListener(_sync);
    return super.close();
  }
}
