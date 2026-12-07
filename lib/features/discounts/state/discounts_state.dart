import 'package:equatable/equatable.dart';

/// حالة الخصومات: القايمة المحمّلة.
class DiscountsState extends Equatable {
  final List<Map<String, dynamic>> discounts;
  final bool loading;
  final bool error;

  const DiscountsState({this.discounts = const [], this.loading = false, this.error = false});

  @override
  List<Object?> get props => [discounts, loading, error];
}
