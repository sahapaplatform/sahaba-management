import 'package:equatable/equatable.dart';

/// حالة شاشة الدخول: بيحاول يدخل، فيه خطأ، والكود ظاهر ولا مخفي.
class LoginState extends Equatable {
  final bool busy;
  final String? error;
  final bool obscure;

  /// رسالة الجلسة اللي جاية من برة الشاشة (كود الدخول اتغيّر / الجلسة انتهت)،
  /// مش خطأ كتابة في الحقل.
  final String? notice;

  const LoginState({
    this.busy = false,
    this.error,
    this.obscure = true,
    this.notice,
  });

  LoginState copyWith({
    bool? busy,
    String? error,
    bool clearError = false,
    bool? obscure,
    String? notice,
    bool clearNotice = false,
  }) => LoginState(
    busy: busy ?? this.busy,
    error: clearError ? null : (error ?? this.error),
    obscure: obscure ?? this.obscure,
    notice: clearNotice ? null : (notice ?? this.notice),
  );

  @override
  List<Object?> get props => [busy, error, obscure, notice];
}
