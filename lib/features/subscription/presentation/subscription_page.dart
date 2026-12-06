import 'package:material_ui/material_ui.dart';

import '../../../core/data/store_repo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';

/// الاشتراك والفواتير: الباقة الحالية، استهلاك سقف الطلبات، والمستحق الشهرى
/// بحركاته. لو الأدمن قافل كارت الحسابات، القسم كله بيختفى زى تطبيق الاستقبال.
class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key});
  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  final repo = StoreRepo.i;

  @override
  void initState() {
    super.initState();
    repo.loadAccounts();
  }

  Color _subColor(Map<String, dynamic>? s) {
    if (s == null) return kMuted;
    final status = '${s['status']}';
    if (status == 'cancelled') return kMuted;
    final left = (s['days_left'] as num?) ?? 0;
    final dur = ((s['duration_days'] as num?) ?? 30).clamp(1, 100000);
    final warn = (dur * 0.15).ceil().clamp(2, 14);
    if (status == 'expired' || left <= 0) return kDanger;
    if (left <= warn) return kWarn;
    return kBrand;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: repo,
      builder: (context, _) {
        final s = repo.subscription;
        final b = repo.billing;
        final c = _subColor(s);

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'الاشتراك والفواتير',
              sub: 'الباقة والمستحق الشهرى',
              actions: [
                OutlinedButton.icon(
                  onPressed: () => repo.loadAccounts(),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('تحديث'),
                ),
              ],
            ),
            if (repo.accountsLoading && s == null && b == null)
              const Loader()
            else if (repo.accountsHidden)
              const SectionCard(
                title: 'الحسابات',
                icon: Icons.receipt_long_outlined,
                child: EmptyState(
                  icon: Icons.visibility_off_outlined,
                  text: 'كارت الحسابات مش ظاهر لمتجرك',
                  sub: 'المنصة مخفية عنك الحسابات. لو محتاج تعرف المستحق، كلّم الدعم.',
                ),
              )
            else if (repo.accountsError && s == null)
              ErrorBox(onRetry: repo.loadAccounts)
            else ...[
              SectionCard(
                title: 'الباقة الحالية',
                icon: Icons.workspace_premium_outlined,
                child: s == null
                    ? const EmptyState(
                        icon: Icons.workspace_premium_outlined,
                        text: 'مفيش اشتراك مسجل',
                        sub: 'كلّم الدعم لتفعيل باقة',
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Text('${s['plan_name'] ?? '—'}',
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w800, color: kInk)),
                            const SizedBox(width: 8),
                            Pill(
                                '${s['status']}' == 'active'
                                    ? 'ساري'
                                    : '${s['status']}' == 'expired'
                                        ? 'منتهي'
                                        : 'ملغي',
                                c),
                          ]),
                          const SizedBox(height: 10),
                          _kv('بداية الاشتراك', dateOf('${s['starts_at']}')),
                          _kv('تاريخ الانتهاء', dateOf('${s['ends_at']}')),
                          _kv('مدة الاشتراك', '${s['duration_days'] ?? '—'} يوم'),
                          _kv('الأيام المتبقية', '${s['days_left'] ?? 0} يوم', strong: true, color: c),
                          if (s['monthly_order_cap'] != null)
                            _kv('استهلاك سقف الطلبات',
                                '${s['orders_used'] ?? 0} / ${s['monthly_order_cap']}'),
                          if (s['cap_reached'] == true)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'الباقة وصلت حد الطلبات الشهر ده. الطلبات شغالة عادي، بس لازم تنقل لباقة مدفوعة.',
                                style: TextStyle(fontSize: 12, color: const Color(0xFF8A5A00), height: 1.6),
                              ),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              if (b != null) _billingCard(b, s),
            ],
          ],
        );
      },
    );
  }

  Widget _kv(String k, String v, {bool strong = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(k, style: const TextStyle(fontSize: 12.5, color: kMuted))),
          Text(v,
              style: TextStyle(
                  fontSize: strong ? 14 : 13,
                  fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                  color: color ?? kInk)),
        ]),
      );

  Widget _billingCard(Map<String, dynamic> b, Map<String, dynamic>? s) {
    num n(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;
    final balance = n(b['balance']);
    final monthTotal = n(b['month_total']);
    final totals = (b['month_totals'] is Map)
        ? Map<String, dynamic>.from(b['month_totals'] as Map)
        : <String, dynamic>{};
    num sum(List<String> keys) => keys.fold<num>(0, (a, k) => a + n(totals[k]));

    final rows = <MapEntry<String, num>>[
      MapEntry('رسوم سحابة',
          sum(['commission', 'fixed_fee', 'over_cap_fee', 'subscription_fee', 'min_topup'])),
      MapEntry('رسوم الدفع الإلكتروني', sum(['payment_fee'])),
      MapEntry('أكل مدفوع أونلاين لسحابة', sum(['food_credit'])),
      MapEntry('خصم ممول من سحابة', sum(['platform_discount'])),
      MapEntry('تعديلات', sum(['adjustment'])),
      MapEntry('تسويات', sum(['settlement'])),
    ].where((e) => e.value != 0).toList();

    String dir(num v) => v > 0 ? 'عليك لسحابة' : v < 0 ? 'ليك عند سحابة' : 'الحساب متصفي';
    Color dirColor(num v) => v > 0 ? kDanger : v < 0 ? kBrand : kMuted;

    return SectionCard(
      title: 'الحسابات',
      icon: Icons.receipt_long_outlined,
      tip: 'الأرقام دى من دفتر سحابة: موجب = مستحق عليك، سالب = ليك عند سحابة.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: dirColor(balance).withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(dir(balance),
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: dirColor(balance))),
              if (balance != 0)
                Text(money(balance.abs()),
                    style: TextStyle(
                        fontSize: 23, fontWeight: FontWeight.w800, color: dirColor(balance))),
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            const Expanded(
              child: Text('صافي الشهر ده',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk)),
            ),
            Text(monthTotal == 0 ? money(0) : '${dir(monthTotal)}: ${money(monthTotal.abs())}',
                style: TextStyle(
                    fontSize: 13.5, fontWeight: FontWeight.w800, color: dirColor(monthTotal))),
          ]),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [
                Expanded(
                    child: Text(r.key,
                        style: const TextStyle(fontSize: 12.5, color: kMuted))),
                Text('${r.value < 0 ? '+' : '-'}${money(r.value.abs())}',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: r.value < 0 ? kBrand : kDanger)),
              ]),
            ),
          const Divider(height: 20),
          Text('طلبات اتسلمت الشهر ده: ${b['delivered_orders'] ?? 0}',
              style: const TextStyle(fontSize: 12.5, color: kMuted)),
          if (s?['monthly_order_cap'] != null)
            Text('استهلاك السقف: ${s?['orders_used'] ?? 0} / ${s?['monthly_order_cap']}',
                style: const TextStyle(fontSize: 12.5, color: kMuted)),
        ],
      ),
    );
  }
}
