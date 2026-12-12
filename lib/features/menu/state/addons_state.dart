import 'package:equatable/equatable.dart';

/// حالة شاشة الإضافات: المجموعات المحمّلة.
class AddonsState extends Equatable {
  final List<Map<String, dynamic>> groups;
  final bool loading;
  final bool error;

  const AddonsState({this.groups = const [], this.loading = false, this.error = false});

  @override
  List<Object?> get props => [groups, loading, error];
}
