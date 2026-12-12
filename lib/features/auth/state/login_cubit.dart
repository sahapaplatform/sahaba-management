import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/app_repo.dart';
import 'login_state.dart';

/// الدخول بكود المتجر: النداء والخطأ والحالة، والشاشة بتعرض بس.
class LoginCubit extends Cubit<LoginState> {
  /// الجلسة ممكن تكون وقعت قبل ما الشاشة تفتح (كود اتغيّر / توكن قديم)،
  /// فالرسالة بتتقرا من `Session` مرة واحدة وبتظهر فوق الحقل.
  LoginCubit(this._repo) : super(LoginState(notice: _repo.session.notice));

  final AppRepo _repo;

  /// أقصر طول ممكن لكود متجر. أقل من كده بيتبعت للمستخدم رد على طول من غير
  /// نداء سيرفر: قبل كده النداء كان بيتبعت فاضى واللوحة بتفضل ساكتة تمامًا
  /// (شكوى 2026-12-07: «الحقل بيتمسح واللوحة مابتدخلش ومابترجّعش رسالة»).
  static const minCodeLength = 8;
  static const emptyCodeText = 'اكتب كود لوحة التاجر الأول';
  static const shortCodeText = 'الكود ناقص، اتأكد إنك كتبته كامل';
  static const unknownErrorText = 'مقدرناش ندخّلك، جرّب تاني';

  void toggleObscure() => emit(state.copyWith(obscure: !state.obscure));

  void clearError() {
    if (state.error != null) emit(state.copyWith(clearError: true));
  }

  /// بيرجع true لو الدخول نجح. تغيير الحالة نفسه جاي من `Session`
  /// عن طريق `AppCubit`، فالشاشة مش بتحوّل لوحدها.
  ///
  /// كل خروج من هنا لازم يسيب رسالة واضحة تحت الحقل: كود فاضى، كود ناقص،
  /// كود مرفوض من السيرفر، وشبكة واقعة — أربع رسائل مختلفة مش صمت.
  Future<bool> submit(String code) async {
    final trimmed = code.trim();
    if (state.busy) return false;
    if (trimmed.isEmpty) {
      _fail(emptyCodeText);
      return false;
    }
    if (trimmed.length < minCodeLength) {
      _fail(shortCodeText);
      return false;
    }
    emit(state.copyWith(busy: true, clearError: true, clearNotice: true));
    final ok = await _repo.login(trimmed);
    if (isClosed) return ok;
    emit(
      LoginState(
        busy: false,
        error: ok ? null : (_repo.session.error ?? unknownErrorText),
        obscure: state.obscure,
      ),
    );
    return ok;
  }

  void _fail(String message) =>
      emit(LoginState(busy: false, error: message, obscure: state.obscure));
}
