import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/api_errors.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';
import '../domain/addons_repo.dart';
import '../state/addons_cubit.dart';
import '../state/addons_state.dart';

/// الإضافات: التاجر بيعمل مجموعات (الحجم، الصوص، الإضافات) وبيحط جواها
/// خيارات بأسعارها، وبعد كده بيربطها بالأصناف من شاشة المنيو.
class AddonsPage extends StatelessWidget {
  const AddonsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AddonsCubit(AddonsRepo())..start(),
      child: const _AddonsView(),
    );
  }
}

class _AddonsView extends StatelessWidget {
  const _AddonsView();

  String _err(Object e) => saveErrorText(e);

  Future<void> _groupSheet(BuildContext context, AddonsCubit cubit,
      [Map<String, dynamic>? g]) async {
    final name = TextEditingController(text: '${g?['name'] ?? ''}');
    // أقل عدد اختيارات مطلوب من المجموعة: 0 = اختيارى. الرقم مينفعش يزيد عن الخيارات المفعّلة.
    final minSel = TextEditingController(
        text: '${(num.tryParse('${g?['min_select'] ?? 0}') ?? 0).toInt()}');
    final activeOptions = g == null
        ? 0
        : (((g['options'] as List?) ?? const [])
            .where((o) => (o as Map)['is_active'] != false)
            .length);
    String? err;
    StateSetter? refresh;
    await showFormSheet(
      context,
      title: g == null ? 'مجموعة إضافات جديدة' : 'تعديل مجموعة «${g['name']}»',
      saveLabel: g == null ? 'إضافة المجموعة' : 'حفظ',
      child: StatefulBuilder(builder: (ctx, setSt) {
        refresh = setSt;
        return Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: name,
            autofocus: true,
            decoration: const InputDecoration(
                labelText: 'اسم المجموعة', hintText: 'مثال: الحجم، الصوص، إضافات'),
          ),
          const SizedBox(height: 8),
          const Text('بعد الحفظ ضيف الخيارات وأسعارها جوه المجموعة، وبعدها اربطها بالأصناف من المنيو.',
              style: TextStyle(fontSize: 11.5, color: kMuted, height: 1.7)),
          if (g != null) ...[
            const SizedBox(height: 12),
            TextField(
              controller: minSel,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'أقل عدد اختيارات مطلوب',
                hintText: '0 = اختيارى',
                helperText: activeOptions == 0
                    ? 'ضيف خيارات للمجموعة الأول، وبعدها تقدر تطلب اختيار منها.'
                    : 'العميل لازم يختار من المجموعة دى $activeOptions خيار كأقصى حد.',
                helperMaxLines: 2,
              ),
            ),
          ],
          if (err != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(err!, style: const TextStyle(fontSize: 12, color: kDanger)),
            ),
        ]);
      }),
      onSave: () async {
        if (name.text.trim().length < 2) {
          err = 'اكتب اسم المجموعة (حرفين على الأقل)';
          refresh?.call(() {});
          return false;
        }
        final min = int.tryParse(minSel.text.trim());
        if (g != null && (min == null || min < 0)) {
          err = 'اكتب عدد صحيح (0 يعنى اختيارى)';
          refresh?.call(() {});
          return false;
        }
        if (g != null && min! > activeOptions) {
          err = activeOptions == 0
              ? 'المجموعة ملهاش خيارات مفعّلة، فمينفعش تطلب اختيار منها.'
              : 'الرقم أكبر من عدد الخيارات المفعّلة ($activeOptions).';
          refresh?.call(() {});
          return false;
        }
        try {
          if (g == null) {
            await cubit.createGroup(name.text.trim());
          } else {
            await cubit.updateGroup('${g['id']}',
                {'name': name.text.trim(), 'min_select': min});
          }
          if (context.mounted) toast(context, g == null ? 'اتضافت المجموعة' : 'اتعدلت المجموعة');
          return true;
        } catch (e) {
          err = _err(e);
          refresh?.call(() {});
          return false;
        }
      },
    );
  }

  Future<void> _optionSheet(BuildContext context, AddonsCubit cubit,
      Map<String, dynamic> g, [Map<String, dynamic>? o]) async {
    final name = TextEditingController(text: '${o?['name'] ?? ''}');
    final price = TextEditingController(
        text: o == null ? '0' : '${num.tryParse('${o['price'] ?? 0}') ?? 0}');
    String? err;
    StateSetter? refresh;
    await showFormSheet(
      context,
      title: o == null ? 'خيار جديد في «${g['name']}»' : 'تعديل خيار «${o['name']}»',
      saveLabel: o == null ? 'إضافة الخيار' : 'حفظ',
      child: StatefulBuilder(builder: (ctx, setSt) {
        refresh = setSt;
        return Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: name,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'اسم الخيار', hintText: 'مثال: كبير، جبنة زيادة'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
                labelText: 'السعر الإضافي (جنيه)', hintText: '0 لو مجانى'),
          ),
          if (err != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(err!, style: const TextStyle(fontSize: 12, color: kDanger)),
            ),
        ]);
      }),
      onSave: () async {
        final p = num.tryParse(price.text.trim());
        if (name.text.trim().isEmpty) {
          err = 'اكتب اسم الخيار';
          refresh?.call(() {});
          return false;
        }
        if (p == null || p < 0) {
          err = 'اكتب سعر صحيح (0 أو أكتر)';
          refresh?.call(() {});
          return false;
        }
        try {
          if (o == null) {
            await cubit.createOption('${g['id']}', name.text.trim(), p);
          } else {
            await cubit.updateOption('${o['id']}', {'name': name.text.trim(), 'price': p});
          }
          if (context.mounted) toast(context, o == null ? 'اتضاف الخيار' : 'اتعدل الخيار');
          return true;
        } catch (e) {
          err = _err(e);
          refresh?.call(() {});
          return false;
        }
      },
    );
  }

  Future<void> _deleteGroup(BuildContext context, AddonsCubit cubit, Map<String, dynamic> g) async {
    final n = ((g['options'] as List?) ?? const []).length;
    final ok = await confirm(
      context,
      'حذف مجموعة «${g['name']}»؟',
      body: n == 0
          ? 'المجموعة هتتشال من كل الأصناف المرتبطة بيها.'
          : 'المجموعة فيها $n خيار، وهتتشال من كل الأصناف المرتبطة بيها.',
      ok: 'حذف المجموعة',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await cubit.deleteGroup('${g['id']}');
      if (context.mounted) toast(context, 'اتحذفت المجموعة');
    } catch (e) {
      if (context.mounted) toast(context, _err(e), error: true);
    }
  }

  Future<void> _deleteOption(BuildContext context, AddonsCubit cubit, Map<String, dynamic> o) async {
    final ok = await confirm(context, 'حذف خيار «${o['name']}»؟', ok: 'حذف', danger: true);
    if (!ok || !context.mounted) return;
    try {
      await cubit.deleteOption('${o['id']}');
      if (context.mounted) toast(context, 'اتحذف الخيار');
    } catch (e) {
      if (context.mounted) toast(context, _err(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AddonsCubit>();
    return BlocBuilder<AddonsCubit, AddonsState>(
      builder: (context, state) {
        final groups = state.groups;
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'الإضافات',
              sub: groups.isEmpty
                  ? 'مجموعات الخيارات اللى بتتربط بالأصناف'
                  : '${groups.length} مجموعة • بتتربط بالأصناف من شاشة المنيو',
              actions: [
                FilledButton.icon(
                  onPressed: () => _groupSheet(context, cubit),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('مجموعة جديدة'),
                ),
              ],
            ),
            if (state.loading && groups.isEmpty)
              const Loader()
            else if (state.error && groups.isEmpty)
              ErrorBox(onRetry: cubit.refresh)
            else if (groups.isEmpty)
              const EmptyState(
                icon: Icons.tune,
                text: 'مفيش مجموعات إضافات لسه',
                sub: 'اعمل مجموعة (مثال: الحجم) وضيف جواها الخيارات وأسعارها، وبعدها اربطها بالأصناف.',
              )
            else
              for (final g in groups)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _GroupCard(
                    g: g,
                    onEdit: () => _groupSheet(context, cubit, g),
                    onDelete: () => _deleteGroup(context, cubit, g),
                    onAddOption: () => _optionSheet(context, cubit, g),
                    onEditOption: (o) => _optionSheet(context, cubit, g, o),
                    onDeleteOption: (o) => _deleteOption(context, cubit, o),
                    onToggleGroup: (v) async {
                      try {
                        await cubit.updateGroup('${g['id']}', {'is_active': v});
                      } catch (e) {
                        if (context.mounted) toast(context, _err(e), error: true);
                      }
                    },
                    onToggleOption: (o, v) async {
                      try {
                        await cubit.updateOption('${o['id']}', {'is_active': v});
                      } catch (e) {
                        if (context.mounted) toast(context, _err(e), error: true);
                      }
                    },
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _GroupCard extends StatelessWidget {
  final Map<String, dynamic> g;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAddOption;
  final ValueChanged<Map<String, dynamic>> onEditOption;
  final ValueChanged<Map<String, dynamic>> onDeleteOption;
  final ValueChanged<bool> onToggleGroup;
  final void Function(Map<String, dynamic>, bool) onToggleOption;
  const _GroupCard({
    required this.g,
    required this.onEdit,
    required this.onDelete,
    required this.onAddOption,
    required this.onEditOption,
    required this.onDeleteOption,
    required this.onToggleGroup,
    required this.onToggleOption,
  });

  @override
  Widget build(BuildContext context) {
    final options = ((g['options'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final items = ((g['item_ids'] as List?) ?? const []).length;
    final active = g['is_active'] != false;
    final minRequired = (num.tryParse('${g['min_select'] ?? 0}') ?? 0).toInt();
    return SectionCard(
      title: '${g['name']}',
      icon: Icons.tune,
      actions: [
        if (minRequired > 0) Pill('إجبارى • $minRequired اختيار', kDanger),
        Pill(active ? 'شغالة' : 'مقفولة', active ? kBrand : kMuted),
        Switch(
          value: active,
          onChanged: onToggleGroup,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${options.length} خيار • مربوطة بـ ${items == 0 ? 'مفيش أصناف' : '$items صنف'}',
            style: const TextStyle(fontSize: 11.5, color: kMuted),
          ),
          const SizedBox(height: 6),
          for (final o in options)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAF9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kLine),
              ),
              child: Row(children: [
                Switch(
                  value: o['is_active'] != false,
                  onChanged: (v) => onToggleOption(o, v),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text('${o['name']}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kInk)),
                ),
                Text(
                    (num.tryParse('${o['price'] ?? 0}') ?? 0) == 0
                        ? 'مجانًا'
                        : '+${money(num.tryParse('${o['price']}'))}',
                    style: const TextStyle(fontSize: 12, color: kMuted)),
                TextButton(
                  onPressed: () => onEditOption(o),
                  child: const Text('تعديل', style: TextStyle(fontSize: 12.5)),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: kDanger),
                  onPressed: () => onDeleteOption(o),
                  child: const Text('حذف', style: TextStyle(fontSize: 12.5)),
                ),
              ]),
            ),
          const SizedBox(height: 4),
          Wrap(spacing: 8, runSpacing: 4, children: [
            OutlinedButton.icon(
              onPressed: onAddOption,
              icon: const Icon(Icons.add, size: 17),
              label: const Text('خيار جديد'),
            ),
            TextButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('تعديل المجموعة'),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: kDanger),
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: 17),
              label: const Text('حذف المجموعة'),
            ),
          ]),
        ],
      ),
    );
  }
}
