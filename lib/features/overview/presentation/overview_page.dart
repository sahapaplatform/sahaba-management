import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/utils/subscription_state.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/overview_repo.dart';
import '../state/overview_cubit.dart';
import '../state/overview_state.dart';

/// نظرة عامة: أرقام النهاردة، حالة الباقة، وآخر الطلبات.
class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OverviewCubit(OverviewRepo())..start(),
      child: const _OverviewView(),
    );
  }
}

class _OverviewView extends StatelessWidget {
  const _OverviewView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OverviewCubit>();
    return BlocBuilder<OverviewCubit, OverviewState>(
      builder: (context, state) {
        final today = state.today;
        final sales = state.sales;
        final fresh = state.fresh;
        final avg = state.average;
        // المقام اللي متوسط الفاتورة بيتقسم عليه: الطلبات المحسوبة بس
        // (الملغي مالوش مبيعات). بنكتبه على الكارت نفسه عشان الرقم ما يبانش
        // متناقض مع كارت التقارير اللي بفترة تانية.
        final completed = state.reportOrders ??
            today.where((o) => '${o['status']}' != 'cancelled').length;

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'أهلًا، ${Session.i.store?['name'] ?? ''}',
              sub: 'ملخص شغل النهاردة',
              actions: [
                OutlinedButton.icon(
                  onPressed: cubit.refresh,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('تحديث'),
                ),
              ],
            ),
            if (state.loading && state.orders.isEmpty)
              const Loader()
            else if (state.error && state.orders.isEmpty)
              ErrorBox(onRetry: cubit.refresh)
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
                        // «عدد الطلبات» = كل اللي دخل النهاردة، بما فيه الملغي؛ والمحسوب بيتكتب جنبه.
                        // من غير كده التاجر بيشوف ٢ هنا و١٠ في الطلبات ومش عارف مين الصح.
                        // «محسوب» مش «مكتمل»: المحسوب = كل غير الملغي (مؤكد/قيد التحضير/في الطريق/مسلَّم)،
                        // و«مكتمل» في شاشة الطلبات معناها مسلَّم بس — فالكلمة القديمة كانت بتضلّل.
                        tip: 'المحسوب في المبيعات = الطلبات اللي ماتلغتش: المؤكد وقيد التحضير وفي الطريق والمسلَّم.',
                        sub: today.isEmpty
                            ? 'النهاردة · مفيش طلبات'
                            : 'النهاردة · ${today.length} طلب · $completed محسوب (من غير الملغي)',
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: StatCard(
                        label: 'طلبات جديدة',
                        value: intNum(fresh),
                        icon: Icons.notifications_active_outlined,
                        color: fresh > 0 ? kWarn : kMuted,
                        // الرقم ده كل الطلبات المستنية، مش طلبات النهاردة،
                        // فالنص مابيقولش «النهاردة» عشان مايكدبش على التاجر.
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
                        // الفترة والمقام على الكارت: ١٨٩.٩١ ÷ ٢ = ٩٤.٩٥ النهاردة،
                        // وفي التقارير رقم تاني لفترة تانية — كل واحد مكتوب جنبه فترته.
                        sub: completed == 0
                            ? 'النهاردة · مفيش طلبات محسوبة'
                            : 'النهاردة · من $completed طلب محسوب',
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: _PlanCard(
                        sub: state.subscription,
                        error: state.accountsError,
                        loading: state.accountsLoading,
                      ),
                    ),
                  ],
                );
              }),
              const SizedBox(height: 16),
              SectionCard(
                title: 'آخر الطلبات',
                icon: Icons.receipt_long_outlined,
                child: state.orders.isEmpty
                    ? const EmptyState(
                        icon: Icons.receipt_long_outlined,
                        text: 'مفيش طلبات لسه',
                        sub: 'أول ما يجيلك طلب هيظهر هنا',
                      )
                    : Column(
                        children: [
                          for (final o in state.orders.take(6)) _OrderLine(o),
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
      // اسم الباقة بيوصل ٣٥ حرف — سطر واحد كان بيقصه بـ«…».
      valueMaxLines: 2,
      valueFontSize: 16,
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
