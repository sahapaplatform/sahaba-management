import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/merchant_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/reports_repo.dart';
import '../state/reports_cubit.dart';
import '../state/reports_state.dart';

/// التقارير: مبيعات الفترة، متوسط الفاتورة، أكثر الأصناف، والتوزيع بالساعة واليوم.
/// كل الأرقام من السيرفر (دالة اللوحة) — مفيش حساب فى الواجهة.
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ReportsCubit(ReportsRepo())..start(),
      child: const _ReportsView(),
    );
  }
}

class _ReportsView extends StatelessWidget {
  const _ReportsView();

  static const _ranges = [('today', 'النهاردة'), ('week', 'آخر ٧ أيام'), ('month', 'الشهر ده')];

  /// اسم الفترة اللي الكروت بتعرضها — كل رقم في الشاشة لازم يبقى مكتوب جنبه
  /// فترته، وإلا التاجر بيقارن رقم النهاردة برقم الأسبوع ويفتكر إن فيه غلط.
  static String _period(String range) =>
      _ranges.firstWhere((x) => x.$1 == range, orElse: () => _ranges[1]).$2;

  /// فلوس من السيرفر: «مش متاح» لو المفتاح ناقص، مش 0 ج.م.
  static String _moneyOrNA(dynamic v) {
    final n = num.tryParse('$v');
    return n == null ? 'مش متاح' : money(n);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReportsCubit>();
    return BlocBuilder<ReportsCubit, ReportsState>(
      builder: (context, state) {
        final r = state.report;
        final period = _period(state.range);
        // `orders` من السيرفر = المحسوبة بس (الملغي مالوش مبيعات ومش داخل
        // في المتوسط)، و`cancelled` لوحدها في نفس الفترة. اللي مش راجع = null
        // (مش صفر) عشان الكارت يقول «مش متاح».
        final ordersN = num.tryParse('${r?['orders']}');
        final cancelledN = num.tryParse('${r?['cancelled']}');
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'التقارير',
              sub: r == null ? '' : '${dateOf('${r['from']}')} → ${dateOf('${r['to']}')}',
              actions: [
                OutlinedButton.icon(
                  onPressed: cubit.refresh,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('تحديث'),
                ),
              ],
            ),
            Row(
              children: [
                for (final x in _ranges)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(x.$2),
                      selected: state.range == x.$1,
                      onSelected: (_) => cubit.selectRange(x.$1),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (!MerchantApi.available)
              const SectionCard(
                title: 'التقارير',
                icon: Icons.query_stats_outlined,
                child: EmptyState(
                  icon: Icons.construction_outlined,
                  text: 'القسم ده بيتفتح مع تحديث اللوحة',
                  sub: 'التقارير محتاجة خدمة اللوحة الجديدة، ولسه مش متنشرة',
                ),
              )
            else if (state.loading && r == null)
              const Loader()
            else if (state.error && r == null)
              ErrorBox(onRetry: cubit.refresh)
            else if (r != null) ...[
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
                        label: 'المبيعات',
                        value: _moneyOrNA(r['sales']),
                        icon: Icons.payments_outlined,
                        sub: '$period · من غير الملغي',
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: StatCard(
                        // «طلبات محسوبة» مش «مكتملة»: المحسوب = كل غير الملغي (مؤكد/قيد التحضير/في الطريق/مسلَّم)،
                        // و«مكتمل» في شاشة الطلبات معناها مسلَّم بس — فالكلمة القديمة كانت بتضلّل المراجع والتاجر.
                        label: 'طلبات محسوبة',
                        tip: 'المحسوب = كل الطلبات اللي ماتلغتش. الملغي مش داخل في العدد ولا في المتوسط.',
                        // العدد هنا هو نفس المقام اللي المتوسط بيتقسم عليه.
                        // الملغي مكتوب في السطر التحتاني بلقطة لوحده — مش مدموج
                        // في العدد، عشان المتوسط ما يبانش مناقض للكارت اللي جنبه.
                        value: ordersN == null ? 'مش متاح' : intNum(ordersN),
                        icon: Icons.receipt_long_outlined,
                        color: kInfo,
                        sub: cancelledN == null
                            ? period
                            : '${intNum(cancelledN)} ملغي · $period',
                      ),
                    ),
                    SizedBox(
                      width: w,
                      child: StatCard(
                        label: 'متوسط الفاتورة',
                        value: _moneyOrNA(r['avg']),
                        icon: Icons.trending_up,
                        color: kWarn,
                        // المقام مكتوب صراحة: نفس عدد الطلبات المحسوبة اللي في
                        // الكارت اللي جنبه، والفترة كمان.
                        sub: ordersN == null
                            ? period
                            : ordersN == 0
                                ? 'مفيش طلبات محسوبة · $period'
                                : 'من ${intNum(ordersN)} طلب محسوب · $period',
                      ),
                    ),
                  ],
                );
              }),
              const SizedBox(height: 14),
              // رسوم التوصيل لما سحابة هي اللي بتوصّل مش جزء من إيراد التاجر،
              // فبتتقري في بلوك لوحدها مش مع أرقام المبيعات.
              SectionCard(
                title: 'رسوم التوصيل على سحابة',
                icon: Icons.delivery_dining_outlined,
                child: Row(children: [
                  Text(_moneyOrNA(r['delivery_fees']),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800, color: kMuted)),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'الطلبات اللي سحابة بتوصّلها — الرقم ده مش جزء من إيراداتك.',
                      style: TextStyle(fontSize: 12.5, color: kMuted),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'أكثر الأصناف مبيعًا',
                icon: Icons.local_fire_department_outlined,
                child: _TopItems(items: (r['top_items'] as List?) ?? const []),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'المبيعات بالساعة',
                icon: Icons.schedule_outlined,
                tip: 'كل عمود ساعة من ساعات اليوم: طوله نسبة المبيعات فيها.',
                child: _Bars(
                  data: ((r['by_hour'] as List?) ?? const [])
                      .map((e) => (
                            label: '${(e as Map)['hour']}',
                            value: num.tryParse('${e['sales'] ?? e['orders'] ?? 0}') ?? 0
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'المبيعات بالأيام',
                icon: Icons.calendar_month_outlined,
                child: _Bars(
                  data: ((r['by_day'] as List?) ?? const [])
                      .map((e) => (
                            label: '${(e as Map)['date']}'.split('-').length == 3
                                ? '${(e)['date']}'.substring(5)
                                : '${e['date']}',
                            value: num.tryParse('${e['sales'] ?? e['orders'] ?? 0}') ?? 0
                          ))
                      .toList(),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _TopItems extends StatelessWidget {
  final List items;
  const _TopItems({required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const EmptyState(icon: Icons.inbox_outlined, text: 'مفيش مبيعات فى الفترة دى');
    }
    final maxQty = items.fold<num>(1, (a, e) {
      final q = num.tryParse('${(e as Map)['qty'] ?? 0}') ?? 0;
      return q > a ? q : a;
    });
    return Column(
      children: [
        for (final raw in items) Builder(builder: (context) {
          final e = raw as Map;
          final qty = num.tryParse('${e['qty'] ?? 0}') ?? 0;
          // 2026-12-09: sales = إجمالي مبيعات الصنف مش سعر الوحدة. عرض «الكمية × الإجمالي»
          // كان بيوحي بسعر وحدة غلط (7 × 140 بدل 7 × 20)، فبنقسم على الكمية.
          final sales = num.tryParse('${e['sales'] ?? 0}') ?? 0;
          final unit = qty > 0 ? sales / qty : sales;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text('${e['name']}',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600, color: kInk)),
                  ),
                  Text('${intNum(qty)} × ${money(unit)}',
                      style: const TextStyle(fontSize: 12, color: kMuted)),
                ]),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: maxQty == 0 ? 0 : (qty / maxQty).toDouble().clamp(0, 1),
                    minHeight: 5,
                    backgroundColor: kLine,
                    valueColor: const AlwaysStoppedAnimation(kBrand),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _Bars extends StatelessWidget {
  final List<({String label, num value})> data;
  const _Bars({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const EmptyState(icon: Icons.bar_chart_outlined, text: 'مفيش بيانات فى الفترة دى');
    }
    final max = data.fold<num>(1, (a, e) => e.value > a ? e.value : a);
    return SizedBox(
      height: 130,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final d in data)
            Expanded(
              child: Tooltip(
                message: '${d.label}: ${money(d.value)}',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: (d.value / max).toDouble().clamp(0.02, 1),
                            child: Container(
                              decoration: BoxDecoration(
                                color: kBrand.withValues(alpha: 0.75),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(d.label,
                          maxLines: 1,
                          style: const TextStyle(fontSize: 9, color: kMuted)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
