import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/orders_repo.dart';
import '../state/orders_cubit.dart';
import '../state/orders_state.dart';
import 'order_actions.dart';
import 'order_details.dart';

/// الطلبات: تابات بالحالة، بحث برقم الطلب/العميل/التليفون، وتاريخ كامل
/// (بنحمّل الأقدم لما تنزل لآخر القايمة).
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OrdersCubit(OrdersRepo())..start(),
      child: const _OrdersView(),
    );
  }
}

class _OrdersView extends StatefulWidget {
  const _OrdersView();

  @override
  State<_OrdersView> createState() => _OrdersViewState();
}

class _OrdersViewState extends State<_OrdersView> {
  final _search = TextEditingController();
  final _scroll = ScrollController();

  static const _tabs = [
    ('all', 'الكل'),
    ('new', 'جديد'),
    ('active', 'قيد التنفيذ'),
    ('ready', 'جاهز'),
    ('done', 'منتهي'),
    ('cancelled', 'ملغي'),
  ];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeLoadOlder);
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _maybeLoadOlder() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 240) {
      context.read<OrdersCubit>().loadOlder();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrdersCubit>();
    return BlocBuilder<OrdersCubit, OrdersState>(
      builder: (context, state) {
        final list = cubit.visible;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
              child: PageHeader(
                title: 'الطلبات',
                sub: state.lastLoadedAt == null
                    ? 'آخر تحديث…'
                    : 'آخر تحديث ${timeOf(state.lastLoadedAt!.toIso8601String())}',
                actions: [
                  OutlinedButton.icon(
                    onPressed: cubit.refresh,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('تحديث'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Expanded(
                    child: SearchField(
                      controller: _search,
                      hint: 'ابحث برقم الطلب أو اسم العميل أو التليفون',
                      onChanged: cubit.search,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  for (final t in _tabs)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: Text(t.$2),
                        selected: state.tab == t.$1,
                        onSelected: (_) => cubit.selectTab(t.$1),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: state.searching
                  ? const Loader()
                  : state.loading && state.orders.isEmpty
                      ? const Loader()
                      : state.error && state.orders.isEmpty
                          ? ErrorBox(onRetry: cubit.refresh)
                          : list.isEmpty
                              ? const EmptyState(
                                  icon: Icons.receipt_long_outlined,
                                  text: 'مفيش طلبات هنا',
                                  sub: 'جرّب تاب تانى أو غيّر البحث',
                                )
                              : ListView.separated(
                                  controller: _scroll,
                                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                                  itemCount: list.length + (state.loadingOlder ? 1 : 0),
                                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                                  itemBuilder: (context, i) {
                                    if (i >= list.length) return const Loader();
                                    return _OrderCard(o: list[i]);
                                  },
                                ),
            ),
          ],
        );
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> o;
  const _OrderCard({required this.o});

  @override
  Widget build(BuildContext context) {
    final st = '${o['status']}';
    final c = statusColor(st);
    final items = (o['items'] as List?) ?? const [];
    final count = items.fold<int>(0, (a, e) => a + ((e as Map)['quantity'] as num? ?? 1).toInt());
    ({String status, String label, bool primary})? step;
    for (final s in nextSteps(o)) {
      if (s.primary) {
        step = s;
        break;
      }
    }

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showOrderDetails(context, o),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text('#${o['order_number'] ?? ''}',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
                const SizedBox(width: 8),
                Pill(S.status(st), c),
                if ('${o['order_type']}' == 'pickup') ...[
                  const SizedBox(width: 6),
                  const Pill('استلام', kInfo),
                ],
                const Spacer(),
                Text(money(num.tryParse('${o['total'] ?? 0}')),
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800, color: kInk)),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.person_outline, size: 15, color: kMuted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text('${o['customer_name'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: kMuted)),
                ),
                Text('${itemsCount(count)} • ${ago('${o['created_at']}')}',
                    style: const TextStyle(fontSize: 11.5, color: kMuted)),
              ]),
              if (step != null || canCancel(o)) ...[
                const SizedBox(height: 10),
                Row(children: [
                  if (step != null)
                    FilledButton(
                      onPressed: () async {
                        await applyStatus(context, o, step!.status);
                      },
                      child: Text(step.label),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => showOrderDetails(context, o),
                    child: const Text('التفاصيل'),
                  ),
                ]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
