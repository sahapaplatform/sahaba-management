import 'package:flutter_test/flutter_test.dart';
import 'package:sahaba_merchant/features/overview/state/overview_cubit.dart';

/// كارت «طلبات جديدة» في اللوحة كان بيعدّ طلبات النهاردة بس، فكان بيعرض ٠
/// وفيه ٩ طلبات حالتها new مستنية من ٥ ديسمبر. الاستقبال بيعرض «جديد ٩»
/// لأنه بيعدّ كل اللي حالتها new مهما كان تاريخها، والكارت بقى بنفس الطريقة.

Map<String, dynamic> _o(String status, String createdAt, {int n = 1}) => {
      'order_number': n,
      'status': status,
      'created_at': createdAt,
      'total': 100,
    };

void main() {
  test('بيعدّ كل الطلبات الجديدة مهما كان تاريخها', () {
    final orders = [
      _o('new', '2026-12-05T10:00:00Z', n: 1),
      _o('new', '2026-12-04T10:00:00Z', n: 2),
      _o('done', '2026-12-08T10:00:00Z', n: 3),
      _o('cancelled', '2026-12-08T09:00:00Z', n: 4),
      _o('new', '2026-12-08T09:30:00Z', n: 5),
    ];
    expect(newOrdersCount(orders), 3);
  });

  test('مفيش طلبات جديدة = صفر', () {
    expect(newOrdersCount([_o('done', '2026-12-08T10:00:00Z')]), 0);
    expect(newOrdersCount(const []), 0);
  });

  test('الطلب الملغي مش «جديد» حتى لو حالته اتكتبت غلط', () {
    final orders = [_o('new', '2026-12-01T10:00:00Z'), _o('cancelled', '2026-12-01T11:00:00Z')];
    expect(newOrdersCount(orders), 1);
  });
}
