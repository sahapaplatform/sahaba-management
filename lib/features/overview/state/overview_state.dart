import 'package:equatable/equatable.dart';

/// حالة النظرة العامة: طلبات النهاردة وأرقامها + الباقة.
class OverviewState extends Equatable {
  final List<Map<String, dynamic>> orders;
  final List<Map<String, dynamic>> today;
  final num sales;
  final int fresh;
  final num average;

  /// عدد الطلبات المحسوبة من رد السيرفر (merchant/reports) — null لو الرد لسه مجاش.
  final int? reportOrders;
  final Map<String, dynamic>? subscription;
  final bool loading;
  final bool error;

  /// حالة نداء الباقة لوحدها — كارت الباقة بيعرض خطأه هو مش خطأ الطلبات.
  final bool accountsLoading;
  final bool accountsError;

  const OverviewState({
    this.orders = const [],
    this.today = const [],
    this.sales = 0,
    this.fresh = 0,
    this.average = 0,
    this.reportOrders,
    this.subscription,
    this.loading = false,
    this.error = false,
    this.accountsLoading = false,
    this.accountsError = false,
  });

  @override
  List<Object?> get props =>
      [
        orders,
        today,
        sales,
        fresh,
        average,
        reportOrders,
        subscription,
        loading,
        error,
        accountsLoading,
        accountsError,
      ];
}
