import 'package:equatable/equatable.dart';

/// حالة المحظورين: الأرقام المحمّلة.
class BlockedState extends Equatable {
  final List<Map<String, dynamic>> numbers;
  final bool loading;
  final bool error;

  const BlockedState({this.numbers = const [], this.loading = false, this.error = false});

  @override
  List<Object?> get props => [numbers, loading, error];
}
