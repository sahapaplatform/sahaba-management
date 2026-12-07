import 'package:material_ui/material_ui.dart';

import '../../../core/data/session.dart';
import '../../../core/data/store_repo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/subscription_state.dart';
import '../../../core/widgets/common_widgets.dart';

/// نظرة عامة: أرقام النهاردة، حالة الباقة، وآخر الطلبات.
/// متوسط الفاتورة: مبيعات اليوم مقسومة على عدد الطلبات اللي اتحسبت فعلًا.
/// الطلب الملغي مالوش مبيعات، فمايصحّش يبقى في المقام: كان بيقلل المتوسط
/// (٣٦٩.٧٠ ÷ ٤ = ٩٢.٤٣ بدل ١٢٣.٢٣) والتقارير بتقول الرقم الصح.
num averageInvoice(List<Map<String, dynamic>> today) {
  final counted = today.where((o) => '${o['status']}' != 'cancelled');
  if (counted.isEmpty) return 0;
  final sales =
      counted.fold<num>(0, (a, o) => a + (num.tryParse('${o['total'] ?? 0}') ?? 0));
  return sales / counted.length;
}

class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key});
  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  final repo = StoreRepo.i;

  @override
  void initState() {
    super.initState();
    repo.loadOrders();
    repo.loadAccounts();
  }

  List<Map<String, dynamic>> get _today {
    final now = DateTime.now();
    return repo.orders.where((o) {
      final d = DateTime.tryParse('${o['created_at']}')?.toLocal();
      return d != null && d.year == now.year && d.month == now.month && d.day == now.day;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: repo,
      builder: (context, _) {
        final today = _today;
        final sales = today
            .where((o) => '${o['status']}' != 'cancelled')
            .fold<num>(0, (a, o) => a + (num.tryParse('${o['total'] ?? 0}') ?? 0));
        final fresh = today.where((o) => '${o['status']}' == 'new').length;
        final avg = averageInvoice(today);

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'أهلًا، ${Session.i.store?['name'] ?? ''}',
              sub: 'ملخص شغل النهاردة',
              actions: [
                OutlinedButton.icon(
                  onPressed: () => repo.loadOrders(),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('تحديث'),
                ),
              ],
            ),
            if (repo.ordersLoading && repo.orders.isEmpty)
              const Loader()
            else if (repo.ordersError && repo.orders.isEmpty)
              ErrorBox(onRetry: repo.loadOrders)
            else ...[
              LayoutBuilder(builder: (context, c) {
                final cols = c.maxWidth > 900 ? 4 : (c.maxWidth > 560 ? 2 : 1);
                final w = (c.maxWidth - (cols - 1) * 12) / cols;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: w,
                      child: StatCard(
                        label: 'مبيعات النهاردة',
                        value: money(sales),
                        icon: Icons.payments_outlined,
                        sub: '${today.where((o) => '${o['status']}' != 'cancelled').length} طلب',
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: StatCard(
                        label: 'طلبات جديدة',
                        value: intNum(fresh),
                        icon: Icons.notifications_active_outlined,
                        color: fresh > 0 ? kWarn : kMuted,
                        sub: fresh > 0 ? 'مستنية تأكيدك' : 'مفيش جديد',
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: StatCard(
                        label: 'متوسط الفاتورة',
                        value: money(avg),
                        icon: Icons.receipt_outlined,
                        color: kInfo,
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: _PlanCard(
                        sub: repo.subscription,
                        error: repo.accountsError,
                        loading: repo.accountsLoading,
                      ),
                    ),
                  ],
                );
              }),
              const SizedBox(height: 16),
              SectionCard(
                title: 'آخر الطلبات',
                icon: Icons.receipt_long_outlined,
                child: repo.orders.isEmpty
                    ? const EmptyState(
                        icon: Icons.receipt_long_outlined,
                        text: 'مفيش طلبات لسه',
                        sub: 'أول ما يجيلك طلب هيظهر هنا',
                      )
                    : Column(
                        children: [
                          for (final o in repo.orders.take(6)) _OrderLine(o),
                        ],
                      ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PlanCard extends StatelessWidget {
  final Map<String, dynamic>? sub;
  final bool error;
  final bool loading;
  const _PlanCard({required this.sub, required this.error, required this.loading});

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const SizedBox(
        height: 96,
        child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
      );
    }
    if (error) {
      return const StatCard(
        label: 'الباقة',
        value: '—',
        icon: Icons.workspace_premium_outlined,
        color: kMuted,
        sub: 'مقدرناش نجيب الباقة، جرّب تحديث',
      );
    }
    final s = sub;
    if (s == null) {
      return const StatCard(
        label: 'الباقة',
        value: 'مفيش اشتراك',
        icon: Icons.workspace_premium_outlined,
        color: kMuted,
      );
    }
    final st = subStateOf(s);
    final c = st.phase == SubPhase.expired || st.phase == SubPhase.cancelled
        ? kDanger
        : st.phase == SubPhase.scheduled
            ? kMuted
            : (st.live && st.daysLeft != null && st.daysLeft! <= 3 ? kWarn : kBrand);
    return StatCard(
      label: 'الباقة',
      value: st.planName.isEmpty ? '—' : st.planName,
      icon: Icons.workspace_premium_outlined,
      color: c,
      sub: st.shortLine,
    );
  }
}

class _OrderLine extends StatelessWidget {
  final Map<String, dynamic> o;
  const _OrderLine(this.o);

  @override
  Widget build(BuildContext context) {
    final st = '${o['status']}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(children: [
        Text('#${o['order_number'] ?? ''}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kInk)),
        const SizedBox(width: 8),
        Expanded(
          child: Text('${o['customer_name'] ?? ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: kMuted)),
        ),
        Text(money(num.tryParse('${o['total'] ?? 0}')),
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
        const SizedBox(width: 8),
        Pill(
          switch (st) {
            'new' => 'جديد',
            'confirmed' => 'مؤكد',
            'preparing' => 'قيد التحضير',
            'ready' => 'جاهز',
            'out_for_delivery' => 'في الطريق',
            'delivered' => 'اتسلم',
            'cancelled' => 'ملغي',
            _ => st,
          },
          statusColor(st),
        ),
      ]),
    );
  }
}
