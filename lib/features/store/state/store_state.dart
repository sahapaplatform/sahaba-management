import 'package:equatable/equatable.dart';

/// حالة إعدادات المتجر: البيانات، الحفظ، ورقم الدعم.
class StoreSettingsState extends Equatable {
  final Map<String, dynamic>? info;
  final String? supportPhone;
  final bool loading;
  final bool error;
  final bool saving;

  const StoreSettingsState({
    this.info,
    this.supportPhone,
    this.loading = false,
    this.error = false,
    this.saving = false,
  });

  StoreSettingsState copyWith({
    Map<String, dynamic>? info,
    String? supportPhone,
    bool? loading,
    bool? error,
    bool? saving,
  }) =>
      StoreSettingsState(
        info: info ?? this.info,
        supportPhone: supportPhone ?? this.supportPhone,
        loading: loading ?? this.loading,
        error: error ?? this.error,
        saving: saving ?? this.saving,
      );

  @override
  List<Object?> get props => [info, supportPhone, loading, error, saving];
}
