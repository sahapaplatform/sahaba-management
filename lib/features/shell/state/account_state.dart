import 'package:equatable/equatable.dart';

/// حالة حساب المتجر اللي شريط التنبيه بيعرضها.
class AccountState extends Equatable {
  final bool blocked;
  final bool expired;
  final double balance;
  final String? supportPhone;

  /// `can_take_orders` من السيرفر: null = السيرفر ما قالش، فمش بنأكد ولا بننفي.
  final bool? canTakeOrders;
  final bool debtOverLimit;

  const AccountState({
    this.blocked = false,
    this.expired = false,
    this.balance = 0,
    this.supportPhone,
    this.canTakeOrders,
    this.debtOverLimit = false,
  });

  @override
  List<Object?> get props => [blocked, expired, balance, supportPhone, canTakeOrders, debtOverLimit];
}
