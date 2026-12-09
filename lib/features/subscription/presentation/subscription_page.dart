import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/subscription_state.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/subscription_repo.dart';
import '../state/subscription_cubit.dart';
import '../state/subscription_state.dart';

/// اسم نوع حركة الدفتر بالعربي في شاشة الاشتراك والفواتير.
///
/// السيرفر بيرجّع النوع كمفتاح إنجليزي (`coupon_discount`، `cancel_penalty`...)،
/// والتعريب بيحصل هنا في الواجهة لكل الصفوف — القديمة والجديدة — ومفيش أي
/// تغيير على الـAPI أو الداتابيز.
/// القائمة دي نسخة الـCHECK constraint على `restaurant_billing_entries.kind`
/// في sahaba-db (آخر نسخة: migration 20261208150000_ads_pause_credits_account
/// = ١٦ نوع). نوع جديد هناك لازم يتضاف هنا، والتست بيمسك اللي ناقص.
const billingKinds = <String>[
  'commission',
  'fixed_fee',
  'over_cap_fee',
  'subscription_fee',
  'min_topup',
  'adjustment',
  'settlement',
  'platform_discount',
  'delivery_fee',
  'food_credit',
  'payment_fee',
  'cancel_trip',
  'refund_food',
  'cancel_penalty',
  'coupon_discount',
  'ads_credit',
];

/// النوع اللي مش في القائمة بيطلع «نوع غير معروف» — مش المفتاح الإنجليزي
/// الخام. القاعدة: مفيش نص إنجليزي على شاشة التاجر.
String billingKindAr(String kind) => switch (kind) {
  'commission' => 'عمولة',
  'fixed_fee' => 'رسم ثابت',
  'over_cap_fee' => 'رسم تجاوز السقف',
  'min_topup' => 'فرق الحد الأدنى',
  'subscription_fee' => 'رسوم اشتراك',
  'payment_fee' => 'رسوم الدفع الإلكتروني',
  'delivery_fee' => 'رسوم توصيل',
  'food_credit' => 'أكل مدفوع أونلاين لسحابة',
  'platform_discount' => 'خصم ممول من سحابة',
  'adjustment' => 'تعديل',
  'settlement' => 'دفعة اتسددت',
  'cancel_trip' => 'إلغاء توصيل',
  'refund_food' => 'مرتجع أكل',
  'cancel_penalty' => 'غرامة إلغاء',
  'coupon_discount' => 'خصم كوبون',
  'ads_credit' => 'رصيد إعلانات',
  _ => 'نوع غير معروف',
};

/// مكوّنات كشف الحساب اللي بتتعرض تحت الرصيد، من `month_totals` اللي السيرفر بيرجّعه.
///
/// 2026-12-09: الشاشة كانت بتعرض ٦ أنواع بس، وأي نوع تاني (مرتجع أكل، رصيد إعلانات،
/// غرامة إلغاء، إلغاء توصيل، رسم توصيل، خصم كوبون) كان بيتحسب في الرصيد ومايتعرضش —
/// فمجموع المكوّنات ماكانش بيطابق الإجمالي. المتجر #11 على اللايف: المعروض 251.69
/// مقابل رصيد 241.57، والفرق 10.12 = refund_food 90.12 + ads_credit −80.
/// القاعدة دلوقتي: كل نوع في month_totals ليه سطر، وأي نوع جديد مش في billingKinds
/// بيتجمع في سطر «أنواع تانية» بدل ما يختفي من المجموع.
List<MapEntry<String, num>> billingComponentRows(Map<String, dynamic> totals) {
  num n(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;
  num sum(List<String> keys) => keys.fold<num>(0, (a, k) => a + n(totals[k]));

  final grouped = <String>[
    'commission',
    'fixed_fee',
    'over_cap_fee',
    'subscription_fee',
    'min_topup',
  ];
  final shown = <String>{
    ...grouped,
    'payment_fee',
    'food_credit',
    'platform_discount',
    'adjustment',
    'settlement',
  };

  return <MapEntry<String, num>>[
    MapEntry('رسوم سحابة', sum(grouped)),
    MapEntry('رسوم الدفع الإلكتروني', sum(['payment_fee'])),
    MapEntry('أكل مدفوع أونلاين لسحابة', sum(['food_credit'])),
    MapEntry('خصم ممول من سحابة', sum(['platform_discount'])),
    MapEntry('تعديلات', sum(['adjustment'])),
    MapEntry('تسويات', sum(['settlement'])),
    for (final k in billingKinds)
      if (!shown.contains(k)) MapEntry(billingKindAr(k), sum([k])),
    MapEntry(
      'أنواع تانية',
      sum(totals.keys.where((k) => !billingKinds.contains(k)).toList()),
    ),
  ].where((e) => e.value != 0).toList();
}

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
                          Row(
                            children: [
                              Text(
                                '${s['plan_name'] ?? '—'}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: kInk,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Pill(st.pill, c),
                            ],
                          ),
                          const SizedBox(height: 10),
                          // 2026-12-09 (طلب أحمد): الباقة بتظهر بنسبتها ورسمها الثابت، مش الاسم بس.
                          // الرقمين من نفس بلوك subscription اللي السيرفر بيرجّعه — مفيش حساب هنا.
                          _kv(
                            'نسبة العمولة',
                            s['commission_percent'] == null
                                ? 'مش متاح'
                                : '${_pct(s['commission_percent'])}%',
                          ),
                          _kv(
                            'رسم ثابت لكل أوردر',
                            s['fixed_fee_per_order'] == null
                                ? 'مش متاح'
                                : money(num.tryParse('${s['fixed_fee_per_order']}')),
                          ),
                          _kv('بداية الاشتراك', dateOf('${s['starts_at']}')),
                          _kv('تاريخ الانتهاء', dateOf('${s['ends_at']}')),
                          _kv('مدة الاشتراك', st.durationLabel),
                          _kv(
                            'الأيام المتبقية',
                            st.daysLabel,
                            strong: true,
                            color: c,
                          ),
                          if (s['monthly_order_cap'] != null)
                            _kv(
                              'استهلاك سقف الطلبات',
                              '${s['orders_used'] ?? 'مش متاح'} / ${s['monthly_order_cap']}',
                            ),
                          if (s['cap_reached'] == true)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'الباقة وصلت حد الطلبات الشهر ده. الطلبات شغالة عادي، بس لازم تنقل لباقة مدفوعة.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: const Color(0xFF8A5A00),
                                  height: 1.6,
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 12),
              if (b != null) _billingCard(context, state, b, s),
              if (state.billingDetail?['order_charges'] != null) ...[
                const SizedBox(height: 12),
                _platformAccountCard(state),
              ],
              if (state.invoicesError ||
                  state.invoiceMonths.isNotEmpty ||
                  state.invoiceEntries.isNotEmpty) ...[
                const SizedBox(height: 12),
                _invoicesCard(state),
              ],
            ],
          ],
        );
      },
    );
  }

  Widget _kv(String k, String v, {bool strong = false, Color? color}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(
              child: Text(
                k,
                style: const TextStyle(fontSize: 12.5, color: kMuted),
              ),
            ),
            Text(
              v,
              style: TextStyle(
                fontSize: strong ? 14 : 13,
                fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                color: color ?? kInk,
              ),
            ),
          ],
        ),
      );

  Widget _billingCard(
    BuildContext context,
    SubscriptionUiState state,
    Map<String, dynamic> b,
    Map<String, dynamic>? s,
  ) {
    num n(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;
    final balance = n(b['balance']);

    // الدفعات والترحيل: بيظهروا بس لو السيرفر رجّعهم فعلاً. قراءة بس —
    // تسجيل الدفع شغل لوحة الأدمن، مش شغل التاجر (قرار أحمد ٧ ديسمبر ٢٠٢٦).
    final hasDue =
        b['payments_total'] != null ||
        b['carried_total'] != null ||
        b['net_after_payments'] != null;

    // المديونية وفترة السماح: أرقام السيرفر زي ما هي، مفيش أي حساب هنا.
    final overLimit = b['debt_over_limit'] == true;
    final debt = n(b['debt']);
    final debtLimit = n(b['debt_limit']);
    final graceDays = n(b['grace_days_left']);

    // السطر الرئيسي بمنطق مختلف: موجب (سحابة مدينة لك) = خبر كويس = أخضر،
    // سالب (عليك) = أحمر، صفر = رمادي.
    Color heroColor(num v) => v > 0
        ? kBrand
        : v < 0
        ? kDanger
        : kMuted;
    // السطر الرئيسي = الصافي بعد الدفعات (قرار ٧ ديسمبر ٢٠٢٦): ده الرقم اللي
    // بيفتح عليه النقاش مع سحابة. رصيد الدفتر بينزل تحت كسطر، مش عنوان.
    final net = b['net_after_payments'] == null
        ? null
        : n(b['net_after_payments']);
    final hero = net ?? balance;
    final heroLabel = hero > 0
        ? 'سحابة مدينة لك بـ'
        : hero < 0
        ? 'عليك لسحابة'
        : 'الحساب متصفي';

    return SectionCard(
      title: 'الحسابات',
      icon: Icons.receipt_long_outlined,
      // السطر الكبير بيقرا net_after_payments (صافي بعد الدفعات)، وأرقام الدفتر
      // تحته بتقرا القيود. الاتنين بإشارتين متعاكستين، فالتلميح بيقول
      // كل واحد فيهم معناه إيه بدل ما يخلطهم في قاعدة واحدة.
      tip: 'السطر الكبير = صافي الحساب بعد كل الدفعات المسجّلة: موجب = سحابة مدينة لك، سالب = عليك لسحابة. الأرقام اللي تحته من دفتر الشهر: موجب = عليك، سالب = ليك عند سحابة.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: heroColor(hero).withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  heroLabel,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: heroColor(hero),
                  ),
                ),
                if (hero != 0)
                  Text(
                    money(hero.abs()),
                    style: TextStyle(
                        fontSize: 23, fontWeight: FontWeight.w800, color: heroColor(hero))),
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Text('صافي كل الحركات والدفعات — مش إجمالي فاتورة الشهر',
                    style: TextStyle(fontSize: 11.5, color: kMuted)),
              ),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 17,
                        color: kDanger,
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'الطلبات الجديدة بتترفض لحد ما تسدد.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: kDanger,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // الحد ممكن يرجع null من السيرفر — بنعرض الدين لوحده بدل «من null».
                  Text(
                    b['debt_limit'] == null
                        ? 'المديونية ${money(debt)}'
                        : 'المديونية ${money(debt)} من أقصى ${money(debtLimit)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: kInk,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (graceDays > 0) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.schedule, size: 16, color: kWarn),
                const SizedBox(width: 6),
                Text(
                  'فاضل ${formatDaysAr(graceDays.toInt())} في فترة السماح',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: kWarn,
                  ),
                ),
              ],
            ),
          ],
          if (hasDue) ...[
            const Divider(height: 20),
            const Text(
              'الدفعات والترحيل',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: kInk,
              ),
            ),
            const SizedBox(height: 6),
            if (b['payments_total'] != null)
              _kv('إجمالي الدفعات المسجّلة', money(n(b['payments_total']))),
            if (b['carried_total'] != null)
              // الترحيل مش سداد: سطر لوحده، ومش داخل في حساب الصافي.
              _kv('اترحّل للشهر الجاي', money(n(b['carried_total']))),
          ],
          // الدفعات المسجّلة: قراءة بس، من `app/payments`. مفيش أي زرار دفع
          // هنا — تسجيل الدفع شغل لوحة الأدمن.
          if (!state.paymentsHidden &&
              (state.payments.isNotEmpty || state.paymentsError)) ...[
            const Divider(height: 20),
            const Text(
              'الدفعات المسجّلة',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: kInk,
              ),
            ),
            const SizedBox(height: 6),
            if (state.paymentsError)
              const Text(
                'مقدرناش نجيب الدفعات',
                style: TextStyle(fontSize: 12.5, color: kMuted),
              )
            else ...[
              for (final p in state.payments) _paymentRow(p),
              if (state.paymentsHasMore)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: state.paymentsLoading
                        ? null
                        : () => context
                              .read<SubscriptionCubit>()
                              .loadMorePayments(),
                    child: Text(
                      state.paymentsLoading ? 'بيحمّل…' : 'حمّل أكتر',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ),
            ],
          ],
          const Divider(height: 20),
          // العدد من `merchant/account` زي ما هو. لو المفتاح مش موجود خالص
          // (سيرفر أقدم) بنقول «مش متاح» — الصفر الكذّاب أسوأ من رسالة الفشل.
          Text(
            b['delivered_orders'] == null
                ? 'طلبات اتسلمت الشهر ده: مش متاح'
                : 'طلبات اتسلمت الشهر ده: ${intNum(num.tryParse('${b['delivered_orders']}'))}',
            style: const TextStyle(fontSize: 12.5, color: kMuted),
          ),
          if (s?['monthly_order_cap'] != null)
            Text(
              'استهلاك السقف: ${s?['orders_used'] ?? 'مش متاح'} / ${s?['monthly_order_cap']}',
              style: const TextStyle(fontSize: 12.5, color: kMuted),
            ),
        ],
      ),
    );
  }

  /// صف دفعة: سطر أول (التاريخ · الاتجاه · الطريقة) وسطر تاني للمرجع،
  /// والمبلغ في عمود ثابت. **المرجع مش بيتقص أبدًا** — ده اللي بيتطابق
  /// مع كشف البنك، فبيلف لسطر جديد لو طال. المبلغ بييجي نص عشري ("250.50").
  static String _pct(dynamic v) {
    final d = v is num ? v.toDouble() : double.tryParse('$v');
    if (d == null) return '—';
    return d == d.roundToDouble()
        ? d.toStringAsFixed(0)
        : d.toStringAsFixed(2);
  }

  /// حساب التاجر مع المنصة (طلب أحمد ٩ ديسمبر ٢٠٢٦):
  /// العمولة ورسوم البوابة وعدد الأوردرات المدفوعة إلكتروني، ومصروف الإعلانات
  /// للشهر، وقايمة الأوردرات اللي عليها عمولة أو رسوم بوابة.
  /// كل رقم هنا جاي من `merchant/billing` (billing_summary_v2 + ad_ledger) زي ما
  /// هو — الشاشة مش بتجمع ولا بتطرح حاجة.
  Widget _platformAccountCard(SubscriptionUiState state) {
    final d = state.billingDetail;
    if (d == null) return const SizedBox.shrink();
    num n(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;
    final monthKey = '${d['month'] ?? ''}'.split('T').first;
    final commission = n(d['commission_total']);
    final fixedFee = n(d['fixed_fee_total']);
    final gateway = n(d['gateway_total']);
    final electronic = n(d['electronic_orders']);
    final ads = n(d['ads_spent_month']);
    final charges = (d['order_charges'] as List?)
            ?.whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList() ??
        const <Map<String, dynamic>>[];

    Widget cell(String t, int flex,
            {bool head = false, bool end = false, Color? color}) =>
        Expanded(
          flex: flex,
          child: Text(
            t,
            textAlign: end ? TextAlign.end : TextAlign.start,
            style: TextStyle(
              fontSize: head ? 11.5 : 12.5,
              fontWeight: head ? FontWeight.w800 : FontWeight.w600,
              color: color ?? (head ? kMuted : kInk),
            ),
          ),
        );

    return SectionCard(
      title: 'حسابك مع سحابة',
      icon: Icons.account_balance_wallet_outlined,
      tip: 'أرقام الشهر من دفتر سحابة زي ما هي: العمولة ورسوم البوابة بتتخصم منك، ومصروف الإعلانات اللي اتحسب في الشهر. تحت كل أوردر اتكتب عليه عمولة أو رسوم بوابة.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (monthKey.length >= 7)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'شهر ${monthLabel(monthKey.substring(0, 7))}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: kInk,
                ),
              ),
            ),
          _kv('إجمالي عمولة الشهر', money(commission), strong: true),
          // طلب أحمد ٩ ديسمبر ٢٠٢٦: السطر بيظهر دايمًا حتى لو صفر — التاجر
          // لازم يشوف إن مفيش رسم ثابت، مش إن السطر ناقص.
          _kv('رسوم ثابتة على الأوردرات', money(fixedFee)),
          _kv('رسوم البوابة (2.75% + 3 ج)', money(gateway)),
          _kv(
            'أوردرات مدفوعة إلكتروني',
            electronic == 0 ? 'مفيش أوردر إلكتروني الشهر ده' : intNum(electronic),
          ),
          _kv('مصروف الإعلانات', money(ads)),
          const Divider(height: 22),
          const Text(
            'أوردرات عليها عمولة أو رسوم بوابة',
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w800, color: kInk),
          ),
          const SizedBox(height: 8),
          if (charges.isEmpty)
            const Text(
              'مفيش أوردرات عليها عمولة أو رسوم بوابة الشهر ده.',
              style: TextStyle(fontSize: 12.5, color: kMuted),
            )
          else ...[
            Row(
              children: [
                cell('أوردر', 3, head: true),
                cell('عمولة', 3, head: true, end: true),
                cell('رسوم بوابة', 3, head: true, end: true),
                cell('الإجمالي', 3, head: true, end: true),
              ],
            ),
            const SizedBox(height: 6),
            for (final c in charges)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    cell('#${c['order_number'] ?? '—'}', 3),
                    cell(money(n(c['commission'])), 3, end: true),
                    cell(money(n(c['gateway'])), 3, end: true),
                    cell(money(n(c['total'])), 3,
                        end: true,
                        color: n(c['total']) > 0 ? kDanger : kInk),
                  ],
                ),
              ),
            if (charges.length >= 100)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'معروض آخر 100 أوردر — الباقي في قسم الفواتير تحت.',
                  style: TextStyle(fontSize: 11.5, color: kMuted),
                ),
              ),
          ],
        ],
      ),
    );
  }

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
                Text(
                  head,
                  style: const TextStyle(fontSize: 12.5, color: kMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (sub.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      sub,
                      style: const TextStyle(fontSize: 12, color: kMuted),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 96,
            child: Text(
              money(amount),
              textAlign: TextAlign.end,
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: kInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// الفواتير: صف لكل شهر بإجماليه، ويتفتح على حركاته.
  /// البيانات من نفس نداء `app/billing` — قراءة بس، مفيش أي زرار.
  /// الفواتير: إجمالي كل شهر من دفتر سحابة وحالته. مفيش تفصيل قيود هنا —
  /// العمولة ورسوم البوابة لكل أوردر في «حسابك مع سحابة»، والدفعات في
  /// «الحسابات» — عشان مفيش رقم فلوس بيتكرر في مكانين (طلب أحمد ٩ ديسمبر).
  Widget _invoicesCard(SubscriptionUiState state) {
    num n(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;
    final months = state.invoiceMonths;
    String statusAr(String? st) => switch ((st ?? '').trim().toLowerCase()) {
          'paid' => 'مسدد',
          'partial' => 'مسدد جزئيًا',
          'due' => 'مستحق',
          'clear' => 'متصفي',
          _ => '',
        };

    return SectionCard(
      title: 'الفواتير',
      icon: Icons.description_outlined,
      tip: 'إجمالي حركات كل شهر من دفتر سحابة وحالته. تفصيل العمولة ورسوم البوابة لكل أوردر فوق في «حسابك مع سحابة».',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (state.invoicesError)
            const Text(
              'مقدرناش نجيب فواتير الشهور دلوقتي — جرّب «تحديث».',
              style: TextStyle(fontSize: 12.5, color: kMuted),
            )
          else if (months.isEmpty)
            const Text(
              'مفيش فواتير مسجّلة لسه.',
              style: TextStyle(fontSize: 12.5, color: kMuted),
            )
          else
            for (final m in months)
              Builder(builder: (_) {
                // السيرفر بيرجّع الشهر كامل «2026-12-01»، وmonthLabel بيقرا
                // «YYYY-MM». من غير القص ده الشهر كان بيطلع «2026-12-01» خام
                // على شاشة التاجر (باج اتشاف على اللايف ٩ ديسمبر).
                final raw = '${m['month'] ?? ''}'.split('T').first;
                final key = raw.length >= 7 ? raw.substring(0, 7) : raw;
                final total = n(m['total']);
                return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        monthLabel(key),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: kInk,
                        ),
                      ),
                    ),
                    if (statusAr('${m['status']}').isNotEmpty)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: Text(
                          statusAr('${m['status']}'),
                          style: const TextStyle(fontSize: 11.5, color: kMuted),
                        ),
                      ),
                    // الاتجاه بكلمة مش بإشارة: سالب = ليك، موجب = عليك
                    // (نفس قاعدة كارت الحسابات).
                    Text(
                      total == 0
                          ? money(0)
                          : '${money(total.abs())} · ${total < 0 ? 'ليك' : 'عليك'}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: total < 0 ? kBrand : kInk,
                      ),
                    ),
                  ],
                ),
                );
              }),
        ],
      ),
    );
  }
}

