import 'package:equatable/equatable.dart';

/// حالة المواعيد: الأسبوع المسودة، فيه تغييرات مش محفوظة، وبيحفظ دلوقتي.
class HoursState extends Equatable {
  final List<Map<String, dynamic>> draft;
  final bool dirty;
  final bool saving;
  final bool loading;
  final bool error;

  /// عدد أيام المواعيد اللي وصلت من السيرفر (مش المسودة).
  final int loadedCount;

  const HoursState({
    this.draft = const [],
    this.dirty = false,
    this.saving = false,
    this.loading = false,
    this.error = false,
    this.loadedCount = 0,
  });

  HoursState copyWith({
    List<Map<String, dynamic>>? draft,
    bool? dirty,
    bool? saving,
    bool? loading,
    bool? error,
    int? loadedCount,
  }) =>
      HoursState(
        draft: draft ?? this.draft,
        dirty: dirty ?? this.dirty,
        saving: saving ?? this.saving,
        loading: loading ?? this.loading,
        error: error ?? this.error,
        loadedCount: loadedCount ?? this.loadedCount,
      );

  @override
  List<Object?> get props => [draft, dirty, saving, loading, error, loadedCount];
}
