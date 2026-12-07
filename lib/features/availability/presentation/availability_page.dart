import 'package:material_ui/material_ui.dart';

import '../../../core/data/store_repo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';

/// الإيقاف والإخفاء: سويتش لكل صنف، ولكل مجموعة إضافات، ولكل خيار جواها.
/// التغيير بيظهر للعميل على طول لأن دالة المنيو العامة بتفلتر الموقوف.
class AvailabilityPage extends StatefulWidget {
  const AvailabilityPage({super.key});
  @override
  State<AvailabilityPage> createState() => _AvailabilityPageState();
}

class _AvailabilityPageState extends State<AvailabilityPage> {
  final repo = StoreRepo.i;

  @override
  void initState() {
    super.initState();
    repo.loadItems();
  }

  Map<String, List<Map<String, dynamic>>> get _byCategory {
    final m = <String, List<Map<String, dynamic>>>{};
    for (final it in repo.items) {
      final c = '${it['category'] ?? 'بدون قسم'}';
      m.putIfAbsent(c, () => []).add(it);
    }
    return m;
  }

  Future<void> _guard(Future<void> Function() fn) async {
    try {
      await fn();
    } catch (_) {
      if (mounted) toast(context, 'مقدرناش نحفظ التغيير، جرّب تاني', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: repo,
      builder: (context, _) {
        final cats = _byCategory;
        final total = repo.items.length;
        final stopped = repo.items.where((i) => i['is_available'] != true).length;
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'الإيقاف والإخفاء',
              sub: total == 0 ? '' : 'موقوف $stopped من ${itemsCount(total)}',
              actions: [
                OutlinedButton.icon(
                  onPressed: () => repo.loadItems(),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('تحديث'),
                ),
              ],
            ),
            if (repo.itemsLoading && repo.items.isEmpty)
              const Loader()
            else if (repo.itemsError && repo.items.isEmpty)
              ErrorBox(onRetry: repo.loadItems)
            else if (repo.items.isEmpty)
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
                          _ItemRow(it: it, onToggle: (v) => _guard(() => repo.setItemAvailable(it, v))),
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

class _GroupRow extends StatefulWidget {
  final Map<String, dynamic> g;
  const _GroupRow({required this.g});
  @override
  State<_GroupRow> createState() => _GroupRowState();
}

class _GroupRowState extends State<_GroupRow> {
  final repo = StoreRepo.i;

  @override
  Widget build(BuildContext context) {
    final g = widget.g;
    final opts = ((g['options'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final allOn = opts.isNotEmpty && opts.every((o) => o['is_active'] == true);

    return AnimatedBuilder(
      animation: repo,
      builder: (context, _) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAF9),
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
                onChanged: (v) async {
                  try {
                    await repo.setGroupActive(g, v);
                  } catch (_) {
                    if (context.mounted) toast(context, 'مقدرناش نحفظ، جرّب تاني', error: true);
                  }
                },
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
                    onChanged: (v) async {
                      try {
                        await repo.setOptionActive(o, v);
                      } catch (_) {
                        if (context.mounted) {
                          toast(context, 'مقدرناش نحفظ، جرّب تاني', error: true);
                        }
                      }
                    },
                  ),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}
