import 'package:material_ui/material_ui.dart';

import '../../../core/data/store_repo.dart';
import '../../../core/network/api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/feedback.dart';

/// الخصومات: التاجر بيعمل خصم على منيوه (نسبة أو مبلغ)، وبيسرى على طول من
/// غير موافقة المنصة — والمنصة بتشوفه فى شاشة الخصومات وتقدر توقفه. السجل
/// بيتكتب باسم merchant_dashboard والمصدر بيتسجّل مع المتجر ورقم صاحبه.
class DiscountsPage extends StatefulWidget {
  const DiscountsPage({super.key});
  @override
  State<DiscountsPage> createState() => _DiscountsPageState();
}

class _DiscountsPageState extends State<DiscountsPage> {
  @override
  void initState() {
    super.initState();
    final r = StoreRepo.i;
    if (r.discounts.isEmpty && !r.discountsLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) => r.loadDiscounts());
    }
  }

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

  String _line(Map<String, dynamic> d) {
    final type = '${d['discount_type'] ?? ''}';
    final v = num.tryParse('${d['discount_value']}') ?? 0;
    final head = type == 'percentage' ? 'خصم ${_n(v)}%' : 'خصم ${money(v)}';
    final parts = <String>[head];
    if (d['min_order_amount'] != null) parts.add('حد أدنى ${money(num.tryParse('${d['min_order_amount']}'))}');
    if (d['max_discount_amount'] != null) parts.add('أقصى خصم ${money(num.tryParse('${d['max_discount_amount']}'))}');
    if (d['funded_by'] != null && '${d['funded_by']}' != 'restaurant') parts.add('من المنصة');
    return parts.join(' • ');
  }

  Future<void> _toggle(Map<String, dynamic> d, bool v) async {
    try {
      await StoreRepo.i.updateDiscount('${d['id']}', {'is_active': v});
      if (mounted) toast(context, v ? 'الخصم شغال' : 'الخصم وقف');
    } catch (e) {
      if (mounted) toast(context, _err(e), error: true);
    }
  }

  Future<void> _delete(Map<String, dynamic> d) async {
    final ok = await confirm(context, 'مسح خصم «${d['title']}»؟',
        body: 'الخصم هيختفى من المنيو ومن تطبيق العميل على طول.', ok: 'مسح الخصم', danger: true);
    if (!ok) return;
    try {
      await StoreRepo.i.deleteDiscount('${d['id']}');
      if (mounted) toast(context, 'اتمسح الخصم');
    } catch (e) {
      if (mounted) toast(context, _err(e), error: true);
    }
  }

  Future<void> _sheet([Map<String, dynamic>? d]) async {
    final isNew = d == null;
    final title = TextEditingController(text: '${d?['title'] ?? ''}');
    final value = TextEditingController(
        text: d == null ? '' : '${_n(num.tryParse('${d['discount_value']}') ?? 0)}');
    final minOrder = TextEditingController(
        text: d?['min_order_amount'] == null ? '' : '${_n(num.tryParse('${d!['min_order_amount']}') ?? 0)}');
    final maxDisc = TextEditingController(
        text: d?['max_discount_amount'] == null ? '' : '${_n(num.tryParse('${d!['max_discount_amount']}') ?? 0)}');
    var type = '${d?['discount_type'] ?? 'percentage'}';
    String? err;
    StateSetter? refresh;

    await showFormSheet(
      context,
      title: isNew ? 'خصم جديد' : 'تعديل خصم «${d['title']}»',
      saveLabel: isNew ? 'تشغيل الخصم' : 'حفظ',
      child: StatefulBuilder(builder: (ctx, setSt) {
        refresh = setSt;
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
          const SizedBox(height: 10),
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
        final body = <String, dynamic>{
          'title': title.text.trim(),
          'discount_type': type,
          'discount_value': v,
          'min_order_amount': minOrder.text.trim().isEmpty ? null : num.tryParse(minOrder.text.trim()),
          'max_discount_amount': type == 'percentage' && maxDisc.text.trim().isNotEmpty
              ? num.tryParse(maxDisc.text.trim())
              : null,
        };
        try {
          if (isNew) {
            await StoreRepo.i.createDiscount(body);
          } else {
            await StoreRepo.i.updateDiscount('${d['id']}', body);
          }
          if (mounted) toast(context, isNew ? 'الخصم شغال على المنيو' : 'اتحفظ الخصم');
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
    final repo = StoreRepo.i;
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final list = repo.discounts;
        return RefreshIndicator(
          onRefresh: () => repo.loadDiscounts(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
            children: [
              Row(children: [
                const Expanded(
                  child: Text('الخصومات',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kInk)),
                ),
                FilledButton.icon(
                  onPressed: () => _sheet(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('خصم جديد'),
                ),
              ]),
              const SizedBox(height: 10),
              if (repo.discountsError)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(children: [
                    const Text('مقدرناش نحمّل الخصومات', style: TextStyle(color: kDanger)),
                    TextButton(onPressed: () => repo.loadDiscounts(), child: const Text('حاول تانى')),
                  ]),
                )
              else if (repo.discountsLoading && list.isEmpty)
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
                      title: Text('${d['title']}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(_line(d),
                            style: const TextStyle(fontSize: 12, color: kMuted)),
                      ),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        Switch(
                          value: d['is_active'] == true,
                          onChanged: (v) => _toggle(d, v),
                        ),
                        IconButton(
                          tooltip: 'مسح الخصم',
                          onPressed: () => _delete(d),
                          icon: const Icon(Icons.delete_outline, size: 18),
                        ),
                      ]),
                      onTap: () => _sheet(d),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}
