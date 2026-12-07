import 'package:material_ui/material_ui.dart';

import '../../../core/data/store_repo.dart';
import '../../../core/network/api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/image_field.dart';

/// شيتات إضافة وتعديل المنيو: قسم، صنف، تعديل وحذف.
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
  final img = TextEditingController();
  var visible = true;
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
          ImageField(controller: img, kind: 'categories', label: 'صورة القسم (اختياري)'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('ظاهر للعميل', style: TextStyle(fontSize: 13)),
            subtitle: const Text('اقفله لو مش عايز القسم يظهر دلوقتى',
                style: TextStyle(fontSize: 11.5, color: kMuted)),
            value: visible,
            onChanged: (v) => setSt(() => visible = v),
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
        await StoreRepo.i.createCategory(name.text.trim(),
            description: desc.text, imageUrl: img.text, isActive: visible);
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
  final img = TextEditingController(text: '${cat['image_url'] ?? ''}');
  var visible = cat['is_active'] != false;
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
          ImageField(controller: img, kind: 'categories', label: 'صورة القسم'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('ظاهر للعميل', style: TextStyle(fontSize: 13)),
            value: visible,
            onChanged: (v) => setSt(() => visible = v),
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
          'image_url': img.text.trim(),
          'is_active': visible,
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

/// قايمة اختيار الإضافات اللى بتتربط بالصنف (من مجموعات المتجر).
Widget _addonsPicker(
  List<Map<String, dynamic>> groups,
  Set<String> selected,
  void Function(void Function()) setSt,
) {
  if (groups.isEmpty) {
    return const Padding(
      padding: EdgeInsets.only(top: 6),
      child: Text(
        'مفيش مجموعات إضافات. اعملها من صفحة «الإضافات» وارجع اربطها بالصنف.',
        style: TextStyle(fontSize: 11.5, color: kMuted, height: 1.7),
      ),
    );
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Padding(
        padding: EdgeInsets.only(top: 4, bottom: 2),
        child: Text('الإضافات المرتبطة بالصنف',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
      ),
      for (final g in groups)
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text('${g['name']}', style: const TextStyle(fontSize: 13)),
          subtitle: Text('${((g['options'] as List?) ?? const []).length} خيار',
              style: const TextStyle(fontSize: 11, color: kMuted)),
          value: selected.contains('${g['id']}'),
          onChanged: (v) => setSt(() {
            if (v == true) {
              selected.add('${g['id']}');
            } else {
              selected.remove('${g['id']}');
            }
          }),
        ),
    ],
  );
}

Future<void> addItemSheet(BuildContext context, String categoryId) async {
  final name = TextEditingController();
  final price = TextEditingController();
  final desc = TextEditingController();
  final img = TextEditingController();
  var available = true;
  final selected = <String>{};
  final groups = StoreRepo.i.addons;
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
          ImageField(controller: img, kind: 'items'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('متاح للطلب', style: TextStyle(fontSize: 13)),
            value: available,
            onChanged: (v) => setSt(() => available = v),
          ),
          _addonsPicker(groups, selected, setSt),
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
          imageUrl: img.text,
          isAvailable: available,
          groupIds: selected.toList(),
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
  final img = TextEditingController(text: '${it['image_url'] ?? ''}');
  var available = it['is_available'] != false;
  final groups = StoreRepo.i.addons;
  final before = <String>{
    for (final g in ((it['modifier_groups'] as List?) ?? const [])) '${(g as Map)['id']}'
  };
  final selected = <String>{...before};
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
          ImageField(controller: img, kind: 'items'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('متاح للطلب', style: TextStyle(fontSize: 13)),
            subtitle: const Text('اقفله لو الصنف خلص من غير ما تحذفه',
                style: TextStyle(fontSize: 11.5, color: kMuted)),
            value: available,
            onChanged: (v) => setSt(() => available = v),
          ),
          _addonsPicker(groups, selected, setSt),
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
          'image_url': img.text.trim(),
          'is_available': available,
        },
            // مابنبعتش الربط غير لو اتغيّر فعلاً
            groupIds: (selected.length == before.length && selected.containsAll(before))
                ? null
                : selected.toList());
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

/// تغيير صورة صنف من بره الفورم (من صف الصنف نفسه).
Future<void> changeItemImage(BuildContext context, Map<String, dynamic> it) async {
  final img = TextEditingController(text: '${it['image_url'] ?? ''}');
  String? err;
  StateSetter? refresh;
  await showFormSheet(
    context,
    title: 'صورة «${it['name']}»',
    saveLabel: 'حفظ الصورة',
    child: StatefulBuilder(builder: (ctx, setSt) {
      refresh = setSt;
      return Column(mainAxisSize: MainAxisSize.min, children: [
        ImageField(controller: img, kind: 'items', label: 'صورة الصنف'),
        _errLine(err),
      ]);
    }),
    onSave: () async {
      try {
        await StoreRepo.i.updateItem('${it['id']}', {'image_url': img.text.trim()});
        if (context.mounted) toast(context, 'اتحفظت الصورة');
        return true;
      } catch (e) {
        err = _errText(e);
        refresh?.call(() {});
        return false;
      }
    },
  );
}
