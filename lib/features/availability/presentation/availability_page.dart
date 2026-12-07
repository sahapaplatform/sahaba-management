import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';
import '../domain/availability_repo.dart';
import '../state/availability_cubit.dart';
import '../state/availability_state.dart';

/// الإيقاف والإخفاء: سويتش لكل صنف، ولكل مجموعة إضافات، ولكل خيار جواها.
/// التغيير بيظهر للعميل على طول لأن دالة المنيو العامة بتفلتر الموقوف.
class AvailabilityPage extends StatelessWidget {
  const AvailabilityPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AvailabilityCubit(AvailabilityRepo())..start(),
      child: const _AvailabilityView(),
    );
  }
}

class _AvailabilityView extends StatelessWidget {
  const _AvailabilityView();

  Future<void> _guard(BuildContext context, Future<bool> Function() fn) async {
    final ok = await fn();
    if (!ok && context.mounted) {
      toast(context, 'مقدرناش نحفظ التغيير، جرّب تاني', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AvailabilityCubit>();
    return BlocBuilder<AvailabilityCubit, AvailabilityState>(
      builder: (context, state) {
        final cats = state.byCategory;
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'الإيقاف والإخفاء',
              sub: state.total == 0 ? '' : 'موقوف ${state.stopped} من ${itemsCount(state.total)}',
              actions: [
                OutlinedButton.icon(
                  onPressed: cubit.refresh,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('تحديث'),
                ),
              ],
            ),
            if (state.loading && state.items.isEmpty)
              const Loader()
            else if (state.error && state.items.isEmpty)
              ErrorBox(onRetry: cubit.refresh)
            else if (state.items.isEmpty)
              const EmptyState(icon: Icons.menu_book_outlined, text: 'مفيش أصناف لسه')
            else
              for (final c in cats.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SectionCard(
                    title: c.key,
                    icon: Icons.category_outlined,
                    actions: [
                      Text(itemsCount(c.value.length),
                          style: const TextStyle(fontSize: 12, color: kMuted)),
                    ],
                    child: Column(
                      children: [
                        for (final it in c.value)
                          _ItemRow(
                            it: it,
                            onToggle: (v) => _guard(context, () => cubit.setAvailable(it, v)),
                          ),
                      ],
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _ItemRow extends StatelessWidget {
  final Map<String, dynamic> it;
  final ValueChanged<bool> onToggle;
  const _ItemRow({required this.it, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final groups = (it['modifier_groups'] as List?) ?? const [];
    final on = it['is_available'] == true;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 4),
        childrenPadding: const EdgeInsets.only(bottom: 6),
        title: Text('${it['name']}',
            style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: on ? kInk : kMuted)),
        subtitle: groups.isEmpty
            ? null
            : Text('${groups.length} مجموعة إضافات',
                style: const TextStyle(fontSize: 11.5, color: kMuted)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Switch(
            value: on,
            onChanged: onToggle,
          ),
          const Icon(Icons.expand_more, size: 18, color: kMuted),
        ]),
        children: [
          for (final g in groups)
            _GroupRow(g: Map<String, dynamic>.from(g as Map)),
        ],
      ),
    );
  }
}

class _GroupRow extends StatelessWidget {
  final Map<String, dynamic> g;
  const _GroupRow({required this.g});

  Future<void> _save(BuildContext context, Future<bool> Function() fn) async {
    final ok = await fn();
    if (!ok && context.mounted) {
      toast(context, 'مقدرناش نحفظ، جرّب تاني', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AvailabilityCubit>();
    final g = this.g;
    final opts = ((g['options'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final allOn = opts.isNotEmpty && opts.every((o) => o['is_active'] == true);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      decoration: BoxDecoration(
        color: kSurfaceSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text('${g['name']}',
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
            ),
            Text(allOn ? 'الكل شغال' : 'فيه خيارات مقفولة',
                style: const TextStyle(fontSize: 11, color: kMuted)),
            Switch(
              value: allOn,
              onChanged: (v) => _save(context, () => cubit.setGroupActive(g, v)),
            ),
          ]),
          for (final o in opts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 1),
              child: Row(children: [
                Expanded(
                  child: Text('${o['name']}',
                      style: TextStyle(
                          fontSize: 12.5,
                          color: o['is_active'] == true ? kInk : kMuted)),
                ),
                Switch(
                  value: o['is_active'] == true,
                  onChanged: (v) => _save(context, () => cubit.setOptionActive(o, v)),
                ),
              ]),
            ),
        ],
      ),
    );
  }
}
