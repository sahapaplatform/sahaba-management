import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/feedback.dart';
import '../domain/discounts_repo.dart';
import '../state/discounts_cubit.dart';
import '../state/discounts_state.dart';

/// الخصومات: التاجر بيعمل خصم على منيوه (نسبة أو مبلغ)، وبيسرى على طول من
/// غير موافقة المنصة — والمنصة بتشوفه فى شاشة الخصومات وتقدر توقفه. السجل
/// بيتكتب باسم merchant_dashboard والمصدر بيتسجّل مع المتجر ورقم صاحبه.
class DiscountsPage extends StatelessWidget {
  const DiscountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DiscountsCubit(DiscountsRepo())..start(),
      child: const _DiscountsView(),
    );
  }
}

class _DiscountsView extends StatelessWidget {
  const _DiscountsView();

  /// رقم بصيغة قصيرة: ٢٠ مش ٢٠.٠
  String _n(num v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v';

  String _err(Object e) {
    if (e is ApiError) {
      switch (e.code) {
        case 'PLATFORM_DISCOUNT':
          return 'الخصم ده من المنصة، مابتقدرش تعدله من هنا';
        case 'INVALID_REQUEST':
          return 'البيانات مش مظبوطة، راجع العنوان والقيمة';
        case 'NOT_FOUND':
          return 'الخصم مش موجود، حدّث الشاشة وجرّب تانى';
        case 'UNAUTHENTICATED':
          return 'الجلسة انتهت، ادخل الكود تانى';
      }
      if (e.status >= 500) return 'السيرفر مشغول، جرّب بعد شوية';
    }
    return 'مفيش اتصال بالنت، جرّب تانى';
  }

  /// رأس الخصم من نوعه وقيمته: «خصم ٢٠%» أو «خصم ٥٠ ج.م».
  String _head(Map<String, dynamic> d) {
    final type = '${d['discount_type'] ?? ''}';
    final v = num.tryParse('${d['discount_value']}') ?? 0;
    return type == 'percentage' ? 'خصم ${_n(v)}%' : 'خصم ${money(v)}';
  }

  /// العنوان اللى التاجر كتبه، أو null لو مفيش عنوان.
  String? _ownTitle(Map<String, dynamic> d) {
    final t = '${d['title'] ?? ''}'.trim();
    return (t.isEmpty || t == 'null') ? null : t;
  }

  /// سطر التفاصيل تحت العنوان: الحد الأدنى وأقصى الخصم والمصدر. مابيكررش
  /// رأس الخصم لما العنوان نفسه جاى منه، عشان مايبقاش «خصم ٢٠%» مرتين.
  String _line(Map<String, dynamic> d) {
    final parts = <String>[if (_ownTitle(d) != null) _head(d)];
    if (d['min_order_amount'] != null) parts.add('حد أدنى ${money(num.tryParse('${d['min_order_amount']}'))}');
    if (d['max_discount_amount'] != null) parts.add('أقصى خصم ${money(num.tryParse('${d['max_discount_amount']}'))}');
    if (d['funded_by'] != null && '${d['funded_by']}' != 'restaurant') parts.add('من المنصة');
    return parts.join(' • ');
  }

  /// عنوان مقروء للخصم: العنوان اللى التاجر كتبه، ولو مفيش عنوان (أو جاى
  /// null من السيرفر) بيتكوّن من نوع الخصم وقيمته — «خصم ٢٠%» أو «خصم ٥٠ ج.م».
  /// عمر الشاشة ما بتعرض كلمة null.
  String _title(Map<String, dynamic> d) => _ownTitle(d) ?? _head(d);

  Future<void> _toggle(BuildContext context, Map<String, dynamic> d, bool v) async {
    try {
      await context.read<DiscountsCubit>().setActive('${d['id']}', v);
      if (context.mounted) toast(context, v ? 'الخصم شغال' : 'الخصم وقف');
    } catch (e) {
      if (context.mounted) toast(context, _err(e), error: true);
    }
  }

  Future<void> _delete(BuildContext context, Map<String, dynamic> d) async {
    final cubit = context.read<DiscountsCubit>();
    final ok = await confirm(context, 'مسح خصم «${_title(d)}»؟',
        body: 'الخصم هيختفى من المنيو ومن تطبيق العميل على طول.', ok: 'مسح الخصم', danger: true);
    if (!ok) return;
    try {
      await cubit.delete('${d['id']}');
      if (context.mounted) toast(context, 'اتمسح الخصم');
    } catch (e) {
      if (context.mounted) toast(context, _err(e), error: true);
    }
  }

  /// كل أصناف المتجر من آخر منيو محمّل، ومعاها اسم القسم عشان التاجر يعرف
  /// الصنف من فين.
  List<Map<String, dynamic>> _allItems(BuildContext context) {
    final out = <Map<String, dynamic>>[];
    for (final c in context.read<DiscountsCubit>().menuCategories) {
      for (final i in ((c['items'] as List?) ?? const [])) {
        final m = Map<String, dynamic>.from(i as Map);
        m['_cat'] = '${c['name'] ?? ''}';
        out.add(m);
      }
    }
    return out;
  }

  String _d(DateTime? t) =>
      t == null ? 'مفتوح' : '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  /// نهاية اليوم بتوقيت المتجر: الخصم بيسرى لحد آخر دقيقة فى اليوم المختار.
  String? _isoStart(DateTime? t) => t == null ? null : DateTime(t.year, t.month, t.day).toUtc().toIso8601String();
  String? _isoEnd(DateTime? t) => t == null ? null : DateTime(t.year, t.month, t.day, 23, 59, 59).toUtc().toIso8601String();

  Future<void> _sheet(BuildContext context, [Map<String, dynamic>? d]) async {
    final isNew = d == null;
    context.read<DiscountsCubit>().ensureMenu();
    final title = TextEditingController(text: '${d?['title'] ?? ''}');
    final value = TextEditingController(
        text: d == null ? '' : _n(num.tryParse('${d['discount_value']}') ?? 0));
    final minOrder = TextEditingController(
        text: d?['min_order_amount'] == null ? '' : _n(num.tryParse('${d!['min_order_amount']}') ?? 0));
    final maxDisc = TextEditingController(
        text: d?['max_discount_amount'] == null ? '' : _n(num.tryParse('${d!['max_discount_amount']}') ?? 0));
    final search = TextEditingController();
    var type = '${d?['discount_type'] ?? 'percentage'}';
    var wholeMenu = '${d?['menu_item_ids'] ?? ''}'.trim().isEmpty;
    final chosen = <String>{
      for (final x in '${d?['menu_item_ids'] ?? ''}'.split(',')) if (x.trim().isNotEmpty) x.trim()
    };
    DateTime? starts = d?['starts_at'] == null ? null : DateTime.tryParse('${d!['starts_at']}')?.toLocal();
    DateTime? ends = d?['ends_at'] == null ? null : DateTime.tryParse('${d!['ends_at']}')?.toLocal();
    String? err;
    StateSetter? refresh;

    Future<void> pickDate(bool isStart, StateSetter setSt) async {
      final now = DateTime.now();
      final first = isStart ? DateTime(now.year - 1) : (starts ?? now);
      final picked = await showDatePicker(
        context: context,
        initialDate: (isStart ? starts : ends) ?? now,
        firstDate: first,
        lastDate: DateTime(now.year + 3),
      );
      if (picked == null) return;
      var clearedEnd = false;
      setSt(() {
        if (isStart) {
          starts = picked;
          if (ends != null && ends!.isBefore(picked)) {
            ends = null;
            clearedEnd = true;
          }
        } else {
          ends = picked;
        }
      });
      // لو البداية بعد النهاية القديمة بنشيل النهاية ونقول للتاجر ليه.
      if (clearedEnd && context.mounted) {
        toast(context, 'تاريخ النهاية اتشال لأن البداية بعديه — اختار نهاية جديدة');
      }
    }

    await showFormSheet(
      context,
      title: isNew ? 'خصم جديد' : 'تعديل خصم «${_title(d)}»',
      saveLabel: isNew ? 'تشغيل الخصم' : 'حفظ',
      child: StatefulBuilder(builder: (ctx, setSt) {
        refresh = setSt;
        final items = _allItems(context);
        final q = search.text.trim();
        final shown = q.isEmpty
            ? items
            : items.where((it) => '${it['name']}'.contains(q) || '${it['_cat']}'.contains(q)).toList();
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان الخصم', hintText: 'مثال: خصم ٢٠٪ على البرجر')),
          const SizedBox(height: 12),
          Row(children: [
            ChoiceChip(
              label: const Text('نسبة %'),
              selected: type == 'percentage',
              onSelected: (_) => setSt(() => type = 'percentage'),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('مبلغ ثابت'),
              selected: type == 'fixed_amount',
              onSelected: (_) => setSt(() => type = 'fixed_amount'),
            ),
          ]),
          const SizedBox(height: 10),
          TextField(
            controller: value,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: type == 'percentage' ? 'نسبة الخصم %' : 'قيمة الخصم (جنيه)'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: minOrder,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'حد أدنى للطلب (اختياري)'),
          ),
          if (type == 'percentage') ...[
            const SizedBox(height: 10),
            TextField(
              controller: maxDisc,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'أقصى خصم بالجنيه (اختياري)'),
            ),
          ],
          const SizedBox(height: 14),
          const Text('الخصم على إيه؟',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
          const SizedBox(height: 6),
          Row(children: [
            ChoiceChip(
              label: const Text('المنيو كله'),
              selected: wholeMenu,
              onSelected: (_) => setSt(() => wholeMenu = true),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('أصناف مختارة'),
              selected: !wholeMenu,
              onSelected: (_) => setSt(() => wholeMenu = false),
            ),
          ]),
          if (!wholeMenu) ...[
            const SizedBox(height: 8),
            if (items.isEmpty)
              const Text('مفيش أصناف فى المنيو لسه. ضيف أصناف الأول وبعدين اعمل خصم عليها.',
                  style: TextStyle(fontSize: 12, color: kMuted, height: 1.7))
            else ...[
              TextField(
                controller: search,
                onChanged: (_) => setSt(() {}),
                decoration: const InputDecoration(
                  isDense: true,
                  prefixIcon: Icon(Icons.search, size: 18),
                  labelText: 'دوّر على صنف',
                ),
              ),
              Row(children: [
                Expanded(
                  child: Text('مختار ${chosen.length} من ${items.length}',
                      style: const TextStyle(fontSize: 12, color: kMuted)),
                ),
                TextButton(
                  onPressed: () => setSt(() => chosen.addAll(items.map((it) => '${it['id']}'))),
                  child: const Text('اختار الكل', style: TextStyle(fontSize: 12)),
                ),
                TextButton(
                  onPressed: () => setSt(() => chosen.clear()),
                  child: const Text('مسح', style: TextStyle(fontSize: 12)),
                ),
              ]),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: SingleChildScrollView(
                  child: Column(children: [
                    for (final it in shown)
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: chosen.contains('${it['id']}'),
                        onChanged: (v) => setSt(() {
                          if (v == true) {
                            chosen.add('${it['id']}');
                          } else {
                            chosen.remove('${it['id']}');
                          }
                        }),
                        title: Text('${it['name']}', style: const TextStyle(fontSize: 13)),
                        subtitle: Text('${it['_cat']}',
                            style: const TextStyle(fontSize: 11, color: kMuted)),
                      ),
                  ]),
                ),
              ),
            ],
          ],
          const SizedBox(height: 14),
          const Text('مدة الخصم',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => pickDate(true, setSt),
                icon: const Icon(Icons.event, size: 16),
                label: Text('من ${_d(starts)}', style: const TextStyle(fontSize: 12)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => pickDate(false, setSt),
                icon: const Icon(Icons.event_available, size: 16),
                label: Text('لحد ${_d(ends)}', style: const TextStyle(fontSize: 12)),
              ),
            ),
          ]),
          if (ends != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => setSt(() => ends = null),
                child: const Text('مسح تاريخ النهاية', style: TextStyle(fontSize: 12)),
              ),
            ),
          const SizedBox(height: 8),
          const Text(
            'الخصم بيسرى على طول من غير موافقة، والمنصة بتشوفه وتقدر توقفه.',
            style: TextStyle(fontSize: 11.5, color: kMuted, height: 1.7),
          ),
          if (err != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(err!, style: const TextStyle(fontSize: 12, color: kDanger)),
            ),
        ]);
      }),
      onSave: () async {
        final v = num.tryParse(value.text.trim());
        if (title.text.trim().length < 2) {
          err = 'اكتب عنوان واضح للخصم';
          refresh?.call(() {});
          return false;
        }
        if (v == null || v <= 0) {
          err = 'اكتب قيمة صحيحة أكبر من صفر';
          refresh?.call(() {});
          return false;
        }
        if (type == 'percentage' && v > 99) {
          err = 'النسبة لازم تكون أقل من ١٠٠';
          refresh?.call(() {});
          return false;
        }
        if (!wholeMenu && chosen.isEmpty) {
          err = 'اختار صنف واحد على الأقل، أو خلّى الخصم على المنيو كله';
          refresh?.call(() {});
          return false;
        }
        if (starts != null && ends != null && !ends!.isAfter(starts!)) {
          err = 'تاريخ النهاية لازم يكون بعد البداية';
          refresh?.call(() {});
          return false;
        }
        final body = <String, dynamic>{
          'title': title.text.trim(),
          'discount_type': type,
          'discount_value': v,
          'min_order_amount': minOrder.text.trim().isEmpty ? null : num.tryParse(minOrder.text.trim()),
          'max_discount_amount': type == 'percentage' && maxDisc.text.trim().isNotEmpty
              ? num.tryParse(maxDisc.text.trim())
              : null,
          'menu_item_ids': wholeMenu || chosen.isEmpty ? null : chosen.join(','),
          'starts_at': _isoStart(starts),
          'ends_at': _isoEnd(ends),
        };
        try {
          final cubit = context.read<DiscountsCubit>();
          if (isNew) {
            await cubit.create(body);
          } else {
            await cubit.update('${d['id']}', body);
          }
          if (context.mounted) toast(context, isNew ? 'الخصم شغال على المنيو' : 'اتحفظ الخصم');
          return true;
        } catch (e) {
          err = _err(e);
          refresh?.call(() {});
          return false;
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DiscountsCubit>();
    return BlocBuilder<DiscountsCubit, DiscountsState>(
      builder: (context, state) {
        final list = state.discounts;
        return RefreshIndicator(
          onRefresh: () async => cubit.refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
            children: [
              Row(children: [
                const Expanded(
                  child: Text('الخصومات',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kInk)),
                ),
                FilledButton.icon(
                  onPressed: () => _sheet(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('خصم جديد'),
                ),
              ]),
              const SizedBox(height: 10),
              if (state.error)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(children: [
                    const Text('مقدرناش نحمّل الخصومات', style: TextStyle(color: kDanger)),
                    TextButton(onPressed: cubit.refresh, child: const Text('حاول تانى')),
                  ]),
                )
              else if (state.loading && list.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'مفيش خصومات. اعمل خصم على المنيو كله أو على صنف معيّن، والعميل هيشوف السعر القديم مشطوب والجديد جنبه.',
                    style: TextStyle(fontSize: 12.5, color: kMuted, height: 1.8),
                  ),
                )
              else
                for (final d in list)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(_title(d),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      subtitle: _line(d).isEmpty
                          ? null
                          : Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(_line(d),
                                  style: const TextStyle(fontSize: 12, color: kMuted)),
                            ),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        Switch(
                          value: d['is_active'] == true,
                          onChanged: (v) => _toggle(context, d, v),
                        ),
                        IconButton(
                          tooltip: 'مسح الخصم',
                          onPressed: () => _delete(context, d),
                          icon: const Icon(Icons.delete_outline, size: 18),
                        ),
                      ]),
                      onTap: () => _sheet(context, d),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}
