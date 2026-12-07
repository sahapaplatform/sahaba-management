import 'package:equatable/equatable.dart';

/// حالة شاشة الاشتراك: الباقة والمستحق زي ما السيرفر رجّعهم.
class SubscriptionUiState extends Equatable {
  final Map<String, dynamic>? subscription;
  final Map<String, dynamic>? billing;
  final bool loading;
  final bool error;

  const SubscriptionUiState({
    this.subscription,
    this.billing,
    this.loading = false,
    this.error = false,
  });

  @override
  List<Object?> get props => [subscription, billing, loading, error];
}
