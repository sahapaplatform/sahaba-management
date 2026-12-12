import 'package:flutter_test/flutter_test.dart';
import 'package:sahaba_merchant/features/overview/state/overview_cubit.dart';

Map<String, dynamic> _o(String status, num total) => {'status': status, 'total': total};

void main() {
  test('أرقام السيرفر بتتقرا نص من JSON وبتغلب الحساب المحلي', () {
    final r = todayNumbers(
      {'orders': 12, 'sales': '1480.50', 'avg': '123.38', 'cancelled': 2},
      [_o('delivered', 100), _o('delivered', 200), _o('cancelled', 50)],
    );
    expect(r.orders, 12);
    expect(r.sales, 1480.50);
    expect(r.average, 123.38);
  });

  test('من غير رد السيرفر بيرجع للحساب المحلي (الملغي بره المقام)', () {
    final r = todayNumbers(
      null,
      [_o('delivered', 100), _o('new', 200), _o('cancelled', 900)],
    );
    expect(r.orders, isNull);
    expect(r.sales, 300);
    expect(r.average, 150);
  });

  test('رد السيرفر بصفر طلبات = صفر مش رجوع للحساب المحلي', () {
    final r = todayNumbers({'orders': 0, 'sales': '0', 'avg': '0'}, [_o('delivered', 90)]);
    expect(r.orders, 0);
    expect(r.sales, 0);
    expect(r.average, 0);
  });
}
