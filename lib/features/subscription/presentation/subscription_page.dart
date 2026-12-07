import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/subscription_state.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/subscription_repo.dart';
import '../state/subscription_cubit.dart';
import '../state/subscription_state.dart';

/// الاشتراك والفواتير: الباقة الحالية، استهلاك سقف الطلبات، والمستحق الشهرى
/// بحركاته. الكروت دى ثابتة فى لوحة التاجر مهما كانت إعدادات الإخفاء — الإخفاء
/// بيخص تطبيق العميل/الاستقبال بس (قرار أحمد 2026-12-07).
class SubscriptionPage extends StatelessWidget {
  const SubscriptionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubscriptionCubit(SubscriptionRepo())..start(),
      child: const _SubscriptionView(),
    );
  }
}

class _SubscriptionView extends StatelessWidget {
  const _SubscriptionView();

  Color _subColor(SubState st) {
    switch (st.phase) {
      case SubPhase.none:
      case SubPhase.cancelled:
        return kMuted;
      case SubPhase.expired:
        return kDanger;
      case SubPhase.scheduled:
        return kWarn;
      case SubPhase.active:
        final left = st.daysLeft;
        if (left == null) return kBrand;
        final dur = st.durationDays ?? 30;
        final warn = (dur * 0.15).ceil().clamp(2, 14);
        return left <= warn ? kWarn : kBrand;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SubscriptionCubit>();
    return BlocBuilder<SubscriptionCubit, SubscriptionUiState>(
      builder: (context, state) {
        final s = state.subscription;
        final b = state.billing;
        final st = subStateOf(s);
        final c = _subColor(st);

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'الاشتراك والفواتير',
              sub: 'الباقة والمستحق الشهرى',
              actions: [
                OutlinedButton.icon(
                  onPressed: cubit.refresh,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('تحديث'),
                ),
              ],
            ),
            if (state.loading && s == null && b == null)
              const Loader()
            else if (state.error && s == null)
              ErrorBox(onRetry: cubit.refresh)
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
                            Pill(st.pill, c),
                          ]),
                          const SizedBox(height: 10),
                          _kv('بداية الاشتراك', dateOf('${s['starts_at']}')),
                          _kv('تاريخ الانتهاء', dateOf('${s['ends_at']}')),
                          _kv('مدة الاشتراك', st.durationLabel),
                          _kv('الأيام المتبقية', st.daysLabel, strong: true, color: c),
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
              if (b != null) _billingCard(context, state, b, s),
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

  Widget _billingCard(BuildContext context, SubscriptionUiState state,
      Map<String, dynamic> b, Map<String, dynamic>? s) {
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

    // الدفعات والترحيل: بيظهروا بس لو السيرفر رجّعهم فعلاً. قراءة بس —
    // تسجيل الدفع شغل لوحة الأدمن، مش شغل التاجر (قرار أحمد ٧ ديسمبر ٢٠٢٦).
    final hasDue = b['payments_total'] != null ||
        b['carried_total'] != null ||
        b['net_after_payments'] != null;

    // المديونية وفترة السماح: أرقام السيرفر زي ما هي، مفيش أي حساب هنا.
    final overLimit = b['debt_over_limit'] == true;
    final debt = n(b['debt']);
    final debtLimit = n(b['debt_limit']);
    final graceDays = n(b['grace_days_left']);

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
          if (overLimit) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kDanger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.warning_amber_rounded, size: 17, color: kDanger),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text('الطلبات الجديدة بتترفض لحد ما تسدد.',
                        style: TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w800, color: kDanger)),
                  ),
                ]),
                const SizedBox(height: 6),
                // الحد ممكن يرجع null من السيرفر — بنعرض الدين لوحده بدل «من null».
                Text(
                    b['debt_limit'] == null
                        ? 'المديونية ${money(debt)}'
                        : 'المديونية ${money(debt)} من ${money(debtLimit)}',
                    style: const TextStyle(fontSize: 12.5, color: kInk, height: 1.6)),
              ]),
            ),
          ],
          if (graceDays > 0) ...[
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.schedule, size: 16, color: kWarn),
              const SizedBox(width: 6),
              Text('فاضل ${formatDaysAr(graceDays.toInt())} في فترة السماح',
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w700, color: kWarn)),
            ]),
          ],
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
          if (hasDue) ...[
            const Divider(height: 20),
            const Text('الدفعات والترحيل',
                style: TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w800, color: kInk)),
            const SizedBox(height: 6),
            if (b['payments_total'] != null)
              _kv('دفعات اتسجلت', money(n(b['payments_total']))),
            if (b['carried_total'] != null)
              _kv('مرحّل لشهر جاي', money(n(b['carried_total']))),
            if (b['net_after_payments'] != null) ...[
              const SizedBox(height: 4),
              Row(children: [
                const Expanded(
                    child: Text('الصافي بعد الدفعات',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: kInk))),
                Text(
                    '${dir(n(b['net_after_payments']))}: ${money(n(b['net_after_payments']).abs())}',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: dirColor(n(b['net_after_payments'])))),
              ]),
            ],
          ],
          // الدفعات المسجّلة: قراءة بس، من `app/payments`. مفيش أي زرار دفع
          // هنا — تسجيل الدفع شغل لوحة الأدمن.
          if (!state.paymentsHidden &&
              (state.payments.isNotEmpty || state.paymentsError)) ...[
            const Divider(height: 20),
            const Text('الدفعات المسجّلة',
                style: TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w800, color: kInk)),
            const SizedBox(height: 6),
            if (state.paymentsError)
              const Text('مقدرناش نجيب الدفعات',
                  style: TextStyle(fontSize: 12.5, color: kMuted))
            else ...[
              for (final p in state.payments) _paymentRow(p),
              if (state.paymentsHasMore)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: state.paymentsLoading
                        ? null
                        : () =>
                            context.read<SubscriptionCubit>().loadMorePayments(),
                    child: Text(
                        state.paymentsLoading ? 'بيحمّل…' : 'حمّل أكتر',
                        style: const TextStyle(fontSize: 12.5)),
                  ),
                ),
            ],
          ],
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

  /// صف دفعة: سطر أول (التاريخ · الاتجاه · الطريقة) وسطر تاني للمرجع،
  /// والمبلغ في عمود ثابت. **المرجع مش بيتقص أبدًا** — ده اللي بيتطابق
  /// مع كشف البنك، فبيلف لسطر جديد لو طال. المبلغ بييجي نص عشري ("250.50").
  Widget _paymentRow(Map<String, dynamic> p) {
    final amount = num.tryParse('${p['amount'] ?? ''}') ?? 0;
    final dirLabel = '${p['direction']}' == 'sahaba_to_merchant'
        ? 'دفع للتاجر'
        : 'دفع لسحابة';
    final method = switch ('${p['method']}') {
      'bank_transfer' => 'تحويل بنكي',
      'vodafone_cash' => 'فودافون كاش',
      'cash_office' => 'كاش من المكتب',
      'other' => 'وسيلة تانية',
      _ => '',
    };
    final ref = '${p['reference'] ?? ''}'.trim();
    final head = '${dateOf('${p['paid_at']}')} · $dirLabel';
    // سطر تاني: الطريقة والمرجع. بيلف لسطر جديد ومابيتقصّش — المرجع هو اللي
    // بيتطابق مع كشف البنك.
    final sub = [
      if (method.isNotEmpty) method,
      if (ref.isNotEmpty) 'المرجع: $ref',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(head,
                    style: const TextStyle(fontSize: 12.5, color: kMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                if (sub.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(sub,
                        style: const TextStyle(fontSize: 12, color: kMuted)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 96,
            child: Text(money(amount),
                textAlign: TextAlign.end,
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: kInk)),
          ),
        ],
      ),
    );
  }
}
