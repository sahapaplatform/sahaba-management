import 'package:equatable/equatable.dart';

/// حالة شاشة المنيو: الأقسام المحمّلة + كلمة البحث.
class MenuState extends Equatable {
  final String query;
  final List<Map<String, dynamic>> categories;
  final bool loading;
  final bool error;

  const MenuState({
    this.query = '',
    this.categories = const [],
    this.loading = false,
    this.error = false,
  });

  MenuState copyWith({
    String? query,
    List<Map<String, dynamic>>? categories,
    bool? loading,
    bool? error,
  }) =>
      MenuState(
        query: query ?? this.query,
        categories: categories ?? this.categories,
        loading: loading ?? this.loading,
        error: error ?? this.error,
      );

  @override
  List<Object?> get props => [query, categories, loading, error];
}
