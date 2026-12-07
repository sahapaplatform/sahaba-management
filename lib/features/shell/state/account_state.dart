import 'package:equatable/equatable.dart';

/// حالة حساب المتجر اللي شريط التنبيه بيعرضها.
class AccountState extends Equatable {
  final bool blocked;
  final bool expired;
  final double balance;
  final String? supportPhone;

  const AccountState({
    this.blocked = false,
    this.expired = false,
    this.balance = 0,
    this.supportPhone,
  });

  @override
  List<Object?> get props => [blocked, expired, balance, supportPhone];
}
