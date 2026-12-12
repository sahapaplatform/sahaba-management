import 'package:equatable/equatable.dart';

/// حالة شاشة الإيقاف والإخفاء: الأصناف مقسّمة على أقسامها.
class AvailabilityState extends Equatable {
  final List<Map<String, dynamic>> items;
  final Map<String, List<Map<String, dynamic>>> byCategory;
  final bool loading;
  final bool error;

  const AvailabilityState({
    this.items = const [],
    this.byCategory = const {},
    this.loading = false,
    this.error = false,
  });

  int get total => items.length;
  int get stopped => items.where((i) => i['is_available'] != true).length;

  @override
  List<Object?> get props => [items, byCategory, loading, error];
}
