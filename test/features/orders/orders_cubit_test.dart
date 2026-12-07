// الطلبات: الـcubit هو اللي بيحمّل ويفلتر ويبحث، والشاشة مابتعملش أي نداء.
import 'package:flutter_test/flutter_test.dart';
import 'package:sahaba_merchant/core/data/store_repo.dart';
import 'package:sahaba_merchant/features/orders/domain/orders_repo.dart';
import 'package:sahaba_merchant/features/orders/state/orders_cubit.dart';

import '../../screens/fake_server.dart';

void main() {
  late FakeServer server;

  setUp(() {
    server = FakeServer();
    useFakeServer(server);
    StoreRepo.i.reset();
  });

  test('التحميل بيملا القايمة والتاب بيفلتر', () async {
    final cubit = OrdersCubit(OrdersRepo())..start();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(cubit.state.orders, isNotEmpty);
    expect(cubit.visible.length, cubit.state.orders.length);

    cubit.selectTab('new');
    expect(cubit.visible.every((o) => '${o['status']}' == 'new'), isTrue);

    await cubit.close();
  });

  test('البحث بيرجّع نتايج السيرفر وبيمسحها لما البحث يفضى', () async {
    final cubit = OrdersCubit(OrdersRepo())..start();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    await cubit.search('محمود');
    expect(cubit.state.remote, isNotNull);

    await cubit.search('');
    expect(cubit.state.remote, isNull);

    await cubit.close();
  });
}
