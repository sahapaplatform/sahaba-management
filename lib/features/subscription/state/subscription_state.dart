import 'package:equatable/equatable.dart';

/// حالة شاشة الاشتراك: الباقة والمستحق زي ما السيرفر رجّعهم.
class SubscriptionUiState extends Equatable {
  final Map<String, dynamic>? subscription;
  final Map<String, dynamic>? billing;
  final List<Map<String, dynamic>> payments;
  final bool paymentsLoading;
  final bool paymentsError;
  final bool paymentsHidden;
  final bool paymentsHasMore;
  final List<Map<String, dynamic>> invoiceMonths;
  final List<Map<String, dynamic>> invoiceEntries;
  final bool invoicesError;
  /// تفصيل حساب التاجر مع المنصة (عمولة + رسوم بوابة + إعلانات + قيود كل أوردر)
  /// من `merchant/billing`. مفيش أي رقم محسوب في الواجهة.
  final Map<String, dynamic>? billingDetail;
  final bool loading;
  final bool error;

  const SubscriptionUiState({
    this.subscription,
    this.billing,
    this.payments = const [],
    this.paymentsLoading = false,
    this.paymentsError = false,
    this.paymentsHidden = false,
    this.paymentsHasMore = false,
    this.invoiceMonths = const [],
    this.invoiceEntries = const [],
    this.invoicesError = false,
    this.billingDetail,
    this.loading = false,
    this.error = false,
  });

  @override
  List<Object?> get props => [
        subscription,
        billing,
        payments,
        paymentsLoading,
        paymentsError,
        paymentsHidden,
        paymentsHasMore,
        invoiceMonths,
        invoiceEntries,
        invoicesError,
        billingDetail,
        loading,
        error,
      ];
}
