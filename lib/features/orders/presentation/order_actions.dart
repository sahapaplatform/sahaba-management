import 'package:material_ui/material_ui.dart';

import '../../../core/data/store_repo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/feedback.dart';

/// الخطوة اللى بعدها فى دورة الطلب. دورة المتجر: جديد → مؤكد → قيد التحضير
/// → جاهز → (خرج للتوصيل) → اتسلم. الإلغاء متاح لحد التسليم.
// لوحة التاجر للعرض والتقارير: تغيير حالة الطلب شغل تطبيق الاستقبال، فمفيش أزرار حالة هنا.
List<({String status, String label, bool primary})> nextSteps(Map<String, dynamic> o) => const [];

bool canCancel(Map<String, dynamic> o) => false;
    !['delivered', 'cancelled'].contains('${o['status']}');

/// تنفيذ تغيير حالة مع تأكيد عند الإلغاء ورسالة واضحة عند الفشل.
Future<void> applyStatus(BuildContext context, Map<String, dynamic> o, String status) async {
  final repo = StoreRepo.i;
  if (status == 'cancelled') {
    final reason = await _askCancelReason(context);
    if (reason == null) return;
    try {
      await repo.setOrderStatus('${o['id']}', 'cancelled', reason: reason);
      if (context.mounted) toast(context, 'الطلب اتلغى');
    } catch (_) {
      if (context.mounted) toast(context, 'مقدرناش نلغي الطلب، جرّب تاني', error: true);
    }
    return;
  }
  try {
    await repo.setOrderStatus('${o['id']}', status);
    if (context.mounted) toast(context, 'اتحدثت حالة الطلب');
  } catch (_) {
    if (context.mounted) toast(context, 'مقدرناش نحدّث الطلب، جرّب تاني', error: true);
  }
}

Future<String?> _askCancelReason(BuildContext context) async {
  final ctrl = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('إلغاء الطلب'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        maxLines: 2,
        decoration: const InputDecoration(labelText: 'سبب الإلغاء', hintText: 'مثال: خلصت المكونات'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('رجوع')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kDanger),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('إلغاء الطلب'),
        ),
      ],
    ),
  );
  return ok == true ? ctrl.text.trim() : null;
}
