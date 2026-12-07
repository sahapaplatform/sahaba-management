import 'package:equatable/equatable.dart';

/// حالة شاشة الدخول: بيحاول يدخل، فيه خطأ، والكود ظاهر ولا مخفي.
class LoginState extends Equatable {
  final bool busy;
  final String? error;
  final bool obscure;

  const LoginState({this.busy = false, this.error, this.obscure = true});

  LoginState copyWith({bool? busy, String? error, bool clearError = false, bool? obscure}) =>
      LoginState(
        busy: busy ?? this.busy,
        error: clearError ? null : (error ?? this.error),
        obscure: obscure ?? this.obscure,
      );

  @override
  List<Object?> get props => [busy, error, obscure];
}
