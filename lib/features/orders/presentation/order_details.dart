import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import 'order_actions.dart';

/// تفاصيل الطلب كاملة: العميل، العنوان، الأصناف والإضافات، الفلوس، والإجراءات.
Future<void> showOrderDetails(BuildContext context, Map<String, dynamic> o) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    builder: (ctx) => _OrderDetails(o: o),
  );
}

class _OrderDetails extends StatelessWidget {
  final Map<String, dynamic> o;
  const _OrderDetails({required this.o});

  @override
  Widget build(BuildContext context) {
    final st = '${o['status']}';
    final items = (o['items'] as List?) ?? const [];
    final isDelivery = '${o['order_type']}' == 'delivery';
    final steps = nextSteps(o);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.86,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          Row(children: [
            Text('#${o['order_number'] ?? ''}',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: kInk)),
            const SizedBox(width: 8),
            Pill(S.status(st), statusColor(st)),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
          ]),
          Text('${dateTimeOf('${o['created_at']}')} • ${isDelivery ? 'توصيل' : 'استلام من المتجر'}',
              style: const TextStyle(fontSize: 12.5, color: kMuted)),
          const SizedBox(height: 14),
          if (steps.isNotEmpty || canCancel(o))
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in steps)
                  FilledButton(
                    onPressed: () async {
                      await applyStatus(context, o, s.status);
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: Text(s.label),
                  ),
                if (canCancel(o))
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: kDanger),
                    onPressed: () async {
                      await applyStatus(context, o, 'cancelled');
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('إلغاء الطلب'),
                  ),
              ],
            ),
          const SizedBox(height: 14),
          _block('العميل', [
            _row('الاسم', '${o['customer_name'] ?? '—'}'),
            _row('الموبايل', '${o['customer_phone'] ?? '—'}'),
            if (isDelivery) ...[
              _row('العنوان', [
                '${o['delivery_address'] ?? ''}',
                if ('${o['address_landmark'] ?? ''}'.isNotEmpty) '• ${o['address_landmark']}',
                if ('${o['building_number'] ?? ''}'.isNotEmpty) '• عمارة ${o['building_number']}',
                if ('${o['floor_number'] ?? ''}'.isNotEmpty) '• دور ${o['floor_number']}',
                if ('${o['apartment_number'] ?? ''}'.isNotEmpty) '• شقة ${o['apartment_number']}',
              ].join(' ')),
              if (o['delivery_distance_km'] != null)
                _row('المسافة', '${o['delivery_distance_km']} كم'),
            ],
            if ('${o['customer_notes'] ?? ''}'.isNotEmpty) _row('ملاحظات', '${o['customer_notes']}'),
          ]),
          const SizedBox(height: 10),
          _block('الأصناف', [
            for (final it in items) _item(it),
          ]),
          const SizedBox(height: 10),
          _block('الفلوس', [
            _moneyRow('الأصناف', o['subtotal']),
            if ((num.tryParse('${o['coupon_discount'] ?? 0}') ?? 0) > 0)
              _moneyRow('خصم', -(num.tryParse('${o['coupon_discount']}') ?? 0)),
            if ((num.tryParse('${o['delivery_fee'] ?? 0}') ?? 0) > 0)
              // لما سحابة اللي بتوصّل، الرسوم دي مش فلوس التاجر — بنسمّيها باسمها.
              _moneyRow('${o['delivery_by']}' == 'sahaba' ? 'التوصيل على سحابة' : 'التوصيل',
                  o['delivery_fee']),
            if ((num.tryParse('${o['service_fee'] ?? 0}') ?? 0) > 0)
              _moneyRow('رسوم الخدمة', o['service_fee']),
            const Divider(height: 18),
            _moneyRow('الإجمالي', o['total'], bold: true),
            _row('الدفع', S.paymentMethod('${o['payment_method']}', '${o['order_type']}')),
            _row('حالة الدفع', '${o['payment_status']}' == 'paid' ? 'مدفوع' : 'لسه'),
          ]),
          if ('${o['delivery_by']}' == 'sahaba' && isDelivery) ...[
            const SizedBox(height: 10),
            _block('التوصيل', [
              _row('المندوب', '${o['courier_name'] ?? 'لسه متسندش'}'),
              if ('${o['courier_phone'] ?? ''}'.isNotEmpty) _row('تليفون المندوب', '${o['courier_phone']}'),
              if ('${o['pickup_code'] ?? ''}'.isNotEmpty) _row('كود الاستلام', '${o['pickup_code']}'),
              if ('${o['return_code'] ?? ''}'.isNotEmpty) _row('كود الإرجاع', '${o['return_code']}'),
            ]),
          ],
          if ('${o['cancellation_reason'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 10),
            _block('سبب الإلغاء', [Text('${o['cancellation_reason']}')]),
          ],
        ],
      ),
    );
  }

  Widget _block(String title, List<Widget> rows) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAF9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: kInk)),
            const SizedBox(height: 8),
            ...rows,
          ],
        ),
      );

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 96,
              child: Text(k, style: const TextStyle(fontSize: 12.5, color: kMuted)),
            ),
            Expanded(
              child: Text(v,
                  style: const TextStyle(fontSize: 13, color: kInk, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );

  Widget _moneyRow(String k, dynamic v, {bool bold = false}) {
    final n = num.tryParse('$v') ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Expanded(
            child: Text(k,
                style: TextStyle(
                    fontSize: bold ? 14 : 12.5,
                    color: bold ? kInk : kMuted,
                    fontWeight: bold ? FontWeight.w800 : FontWeight.w500))),
        Text(money(n),
            style: TextStyle(
                fontSize: bold ? 15 : 13,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: kInk)),
      ]),
    );
  }

  Widget _item(dynamic raw) {
    final it = Map<String, dynamic>.from(raw as Map);
    final mods = (it['modifiers'] as List?) ?? const [];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('${it['quantity']}×',
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w800, color: kBrand)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                  '${it['name']}${'${it['variant'] ?? ''}'.isEmpty ? '' : ' (${it['variant']})'}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kInk)),
            ),
            Text(money(num.tryParse('${it['total_price'] ?? 0}')),
                style: const TextStyle(fontSize: 12.5, color: kInk)),
          ]),
          for (final m in mods)
            Padding(
              padding: const EdgeInsets.only(right: 22, top: 2),
              child: Text('+ ${(m as Map)['name']}',
                  style: const TextStyle(fontSize: 11.5, color: kMuted)),
            ),
          if ('${it['notes'] ?? ''}'.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 22, top: 2),
              child: Text('📝 ${it['notes']}',
                  style: const TextStyle(fontSize: 11.5, color: kWarn)),
            ),
        ],
      ),
    );
  }
}
