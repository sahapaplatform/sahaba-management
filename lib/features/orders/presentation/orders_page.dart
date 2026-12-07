import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/data/store_repo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import 'order_actions.dart';
import 'order_details.dart';

/// الطلبات: تابات بالحالة، بحث برقم الطلب/العميل/التليفون، وتاريخ كامل
/// (بنحمّل الأقدم لما تنزل لآخر القايمة).
class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});
  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  final repo = StoreRepo.i;
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Timer? _poll;

  String _tab = 'all';
  String _q = '';
  List<Map<String, dynamic>>? _remote;
  bool _searching = false;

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
    repo.loadOrders();
    _scroll.addListener(_maybeLoadOlder);
    // تحديث هادىء كل ٢٠ ثانية: الطلب الجديد يبان من غير ما الشاشة تتحرك.
    _poll = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) repo.loadOrders(quiet: true);
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _maybeLoadOlder() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 240) {
      repo.loadOlderOrders();
    }
  }

  bool _inTab(String st) => switch (_tab) {
        'all' => true,
        'new' => st == 'new',
        'active' => st == 'confirmed' || st == 'preparing' || st == 'out_for_delivery',
        'ready' => st == 'ready',
        'done' => st == 'delivered',
        'cancelled' => st == 'cancelled',
        _ => true,
      };

  List<Map<String, dynamic>> get _list {
    final base = _remote ?? repo.orders;
    final q = _q.trim();
    return base.where((o) {
      if (!_inTab('${o['status']}')) return false;
      if (q.isEmpty) return true;
      final hay = '${o['order_number']} ${o['customer_name']} ${o['customer_phone']}'.toLowerCase();
      return hay.contains(q.toLowerCase());
    }).toList();
  }

  Future<void> _onSearch(String v) async {
    setState(() => _q = v);
    if (v.trim().isEmpty) {
      setState(() => _remote = null);
      return;
    }
    // البحث بيدور فى كل تاريخ المتجر لو الدالة الإضافية متاحة، وإلا بيدور
    // فى الطلبات المحمّلة (آخر ٢٠٠) — والواجهة بتقول المستخدم النطاق.
    if (!repo.merchantAvailable) return;
    setState(() => _searching = true);
    try {
      final r = await repo.searchOrders(v);
      if (mounted) setState(() => _remote = r);
    } catch (_) {
      if (mounted) setState(() => _remote = null);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: repo,
      builder: (context, _) {
        final list = _list;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
              child: PageHeader(
                title: 'الطلبات',
                sub: repo.ordersAt == null
                    ? 'آخر تحديث…'
                    : 'آخر تحديث ${timeOf(repo.ordersAt!.toIso8601String())}',
                actions: [
                  OutlinedButton.icon(
                    onPressed: () => repo.loadOrders(),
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
                      onChanged: _onSearch,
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
                        selected: _tab == t.$1,
                        onSelected: (_) => setState(() {
                          _tab = t.$1;
                          _remote = null;
                        }),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _searching
                  ? const Loader()
                  : repo.ordersLoading && repo.orders.isEmpty
                      ? const Loader()
                      : repo.ordersError && repo.orders.isEmpty
                          ? ErrorBox(onRetry: repo.loadOrders)
                          : list.isEmpty
                              ? const EmptyState(
                                  icon: Icons.receipt_long_outlined,
                                  text: 'مفيش طلبات هنا',
                                  sub: 'جرّب تاب تانى أو غيّر البحث',
                                )
                              : ListView.separated(
                                  controller: _scroll,
                                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                                  itemCount: list.length + (repo.loadingOlder ? 1 : 0),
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
