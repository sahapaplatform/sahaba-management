import 'package:material_ui/material_ui.dart';

import '../../../core/data/store_repo.dart';
import '../../../core/network/api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/feedback.dart';

/// شيتات إضافة وتعديل المنيو: قسم جديد، صنف جديد، تعديل وحذف.
/// كل نداء بيرجع كود من السيرفر، وهنا بنترجمه لعربى واضح للمستخدم.

String _errText(Object e) {
  if (e is ApiError) {
    switch (e.code) {
      case 'INVALID_REQUEST':
        return 'البيانات مش مظبوطة، راجع الاسم والسعر';
      case 'NOT_FOUND':
        return 'الحاجة دى مش موجودة، حدّث الشاشة وجرّب تانى';
      case 'UNAUTHENTICATED':
        return 'الجلسة انتهت، سجّل دخول تانى';
      case 'MERCHANT_API_MISSING':
        return 'خدمة اللوحة مش متاحة دلوقتى';
    }
    if (e.status >= 500) return 'السيرفر مشغول، جرّب بعد شوية';
  }
  return 'مقدرناش نحفظ، جرّب تانى';
}

Widget _errLine(String? err) => err == null
    ? const SizedBox.shrink()
    : Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(children: [
          const Icon(Icons.error_outline, size: 16, color: kDanger),
          const SizedBox(width: 6),
          Expanded(
            child: Text(err, style: const TextStyle(fontSize: 12, color: kDanger)),
          ),
        ]),
      );

InputDecoration _dec(String label, {String? hint, String? help}) =>
    InputDecoration(labelText: label, hintText: hint, helperText: help);

// ===================== الأقسام =====================

Future<void> addCategorySheet(BuildContext context) async {
  final name = TextEditingController();
  final desc = TextEditingController();
  String? err;
  StateSetter? refresh;

  await showFormSheet(
    context,
    title: 'قسم جديد',
    saveLabel: 'إضافة القسم',
    child: StatefulBuilder(builder: (ctx, setSt) {
      refresh = setSt;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: name,
            autofocus: true,
            textInputAction: TextInputAction.next,
            decoration: _dec('اسم القسم', hint: 'مثال: المشويات'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: desc,
            maxLines: 2,
            decoration: _dec('وصف قصير (اختياري)', hint: 'يظهر للعميل تحت اسم القسم'),
          ),
          _errLine(err),
        ],
      );
    }),
    onSave: () async {
      if (name.text.trim().isEmpty) {
        err = 'اكتب اسم القسم';
        refresh?.call(() {});
        return false;
      }
      try {
        await StoreRepo.i.createCategory(name.text.trim(), description: desc.text);
        if (context.mounted) toast(context, 'اتضاف القسم');
        return true;
      } catch (e) {
        err = _errText(e);
        refresh?.call(() {});
        return false;
      }
    },
  );
}

Future<void> editCategorySheet(BuildContext context, Map<String, dynamic> cat) async {
  final name = TextEditingController(text: '${cat['name'] ?? ''}');
  final desc = TextEditingController(text: '${cat['description'] ?? ''}');
  String? err;
  StateSetter? refresh;

  await showFormSheet(
    context,
    title: 'تعديل القسم',
    child: StatefulBuilder(builder: (ctx, setSt) {
      refresh = setSt;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: name,
            autofocus: true,
            decoration: _dec('اسم القسم'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: desc,
            maxLines: 2,
            decoration: _dec('وصف قصير (اختياري)'),
          ),
          _errLine(err),
        ],
      );
    }),
    onSave: () async {
      if (name.text.trim().isEmpty) {
        err = 'اكتب اسم القسم';
        refresh?.call(() {});
        return false;
      }
      try {
        await StoreRepo.i.updateCategory('${cat['id']}', {
          'name': name.text.trim(),
          'description': desc.text.trim(),
        });
        if (context.mounted) toast(context, 'اتعدل القسم');
        return true;
      } catch (e) {
        err = _errText(e);
        refresh?.call(() {});
        return false;
      }
    },
  );
}

Future<void> deleteCategoryFlow(BuildContext context, Map<String, dynamic> cat) async {
  final items = ((cat['items'] as List?) ?? const []).length;
  final ok = await confirm(
    context,
    'حذف قسم «${cat['name']}»؟',
    body: items == 0
        ? 'القسم هيختفى من المنيو، وتقدر ترجّعه من الدعم لو حصل بالغلط.'
        : 'القسم فيه $items صنف. هيتشال من المنيو، والأصناف بتاعته مش هتظهر للعميل.',
    ok: 'حذف القسم',
    danger: true,
  );
  if (!ok || !context.mounted) return;
  try {
    await StoreRepo.i.deleteCategory('${cat['id']}');
    if (context.mounted) toast(context, 'اتحذف القسم');
  } catch (e) {
    if (context.mounted) toast(context, _errText(e), error: true);
  }
}

// ===================== الأصناف =====================

Future<void> addItemSheet(BuildContext context, String categoryId) async {
  final name = TextEditingController();
  final price = TextEditingController();
  final desc = TextEditingController();
  String? err;
  StateSetter? refresh;

  await showFormSheet(
    context,
    title: 'صنف جديد',
    saveLabel: 'إضافة الصنف',
    child: StatefulBuilder(builder: (ctx, setSt) {
      refresh = setSt;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: name,
            autofocus: true,
            textInputAction: TextInputAction.next,
            decoration: _dec('اسم الصنف', hint: 'مثال: كفتة مشوية'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: _dec('السعر (جنيه)', hint: 'مثال: 120'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: desc,
            maxLines: 2,
            decoration: _dec('وصف قصير (اختياري)', hint: 'المكونات أو حجم الطبق'),
          ),
          _errLine(err),
        ],
      );
    }),
    onSave: () async {
      final p = num.tryParse(price.text.trim());
      if (name.text.trim().isEmpty) {
        err = 'اكتب اسم الصنف';
        refresh?.call(() {});
        return false;
      }
      if (p == null || p <= 0) {
        err = 'اكتب سعر صحيح أكبر من صفر';
        refresh?.call(() {});
        return false;
      }
      try {
        await StoreRepo.i.createItem(
          categoryId: categoryId,
          name: name.text.trim(),
          price: p,
          description: desc.text,
        );
        if (context.mounted) toast(context, 'اتضاف الصنف');
        return true;
      } catch (e) {
        err = _errText(e);
        refresh?.call(() {});
        return false;
      }
    },
  );
}

Future<void> editItemSheet(BuildContext context, Map<String, dynamic> it) async {
  final name = TextEditingController(text: '${it['name'] ?? ''}');
  final price = TextEditingController(
      text: (num.tryParse('${it['price'] ?? 0}') ?? 0).toStringAsFixed(0));
  final desc = TextEditingController(text: '${it['description'] ?? ''}');
  var available = it['is_available'] != false;
  String? err;
  StateSetter? refresh;

  await showFormSheet(
    context,
    title: 'تعديل الصنف',
    child: StatefulBuilder(builder: (ctx, setSt) {
      refresh = setSt;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: name,
            autofocus: true,
            decoration: _dec('اسم الصنف'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: _dec('السعر (جنيه)'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: desc,
            maxLines: 2,
            decoration: _dec('وصف قصير (اختياري)'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('متاح للطلب', style: TextStyle(fontSize: 13)),
            subtitle: const Text('اقفله لو الصنف خلص من غير ما تحذفه',
                style: TextStyle(fontSize: 11.5, color: kMuted)),
            value: available,
            onChanged: (v) => setSt(() => available = v),
          ),
          _errLine(err),
        ],
      );
    }),
    onSave: () async {
      final p = num.tryParse(price.text.trim());
      if (name.text.trim().isEmpty) {
        err = 'اكتب اسم الصنف';
        refresh?.call(() {});
        return false;
      }
      if (p == null || p <= 0) {
        err = 'اكتب سعر صحيح أكبر من صفر';
        refresh?.call(() {});
        return false;
      }
      try {
        await StoreRepo.i.updateItem('${it['id']}', {
          'name': name.text.trim(),
          'price': p,
          'description': desc.text.trim(),
          'is_available': available,
        });
        if (context.mounted) toast(context, 'اتعدل الصنف');
        return true;
      } catch (e) {
        err = _errText(e);
        refresh?.call(() {});
        return false;
      }
    },
  );
}

Future<void> deleteItemFlow(BuildContext context, Map<String, dynamic> it) async {
  final ok = await confirm(
    context,
    'حذف صنف «${it['name']}»؟',
    body: 'الصنف هيختفى من المنيو ومن تطبيق العميل.',
    ok: 'حذف الصنف',
    danger: true,
  );
  if (!ok || !context.mounted) return;
  try {
    await StoreRepo.i.deleteItem('${it['id']}');
    if (context.mounted) toast(context, 'اتحذف الصنف');
  } catch (e) {
    if (context.mounted) toast(context, _errText(e), error: true);
  }
}
