import 'package:material_ui/material_ui.dart';

import '../../../core/data/store_repo.dart';
import '../../../core/network/merchant_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import 'menu_forms.dart';

/// المنيو: الأقسام والأصناف بالأسعار، وكل صنف ليه سويتش إيقاف، وتحت كل صنف
/// مجموعات الإضافات وخياراتها بأسعارها.
class MenuPage extends StatefulWidget {
  const MenuPage({super.key});
  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  final repo = StoreRepo.i;
  final _search = TextEditingController();
  String _q = '';

  @override
  void initState() {
    super.initState();
    repo.loadMenu();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: repo,
      builder: (context, _) {
        final cats = repo.menu;
        final q = _q.trim().toLowerCase();
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'المنيو',
              sub: '${cats.length} قسم • ${itemsCount(cats.fold<int>(0, (a, c) => a + ((c['items'] as List?)?.length ?? 0)))}',
              actions: [
                FilledButton.icon(
                  onPressed: () => addCategorySheet(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('قسم جديد'),
                ),
                OutlinedButton.icon(
                  onPressed: () => repo.loadMenu(),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('تحديث'),
                ),
              ],
            ),
            if (!MerchantApi.available)
              const _Unavailable()
            else if (repo.menuLoading && cats.isEmpty)
              const Loader()
            else if (repo.menuError && cats.isEmpty)
              ErrorBox(onRetry: repo.loadMenu)
            else ...[
              SearchField(
                controller: _search,
                hint: 'ابحث عن صنف',
                onChanged: (v) => setState(() => _q = v),
              ),
              const SizedBox(height: 12),
              for (final c in cats)
                if (_matches(c, q))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _CategoryCard(cat: c, q: q),
                  ),
            ],
          ],
        );
      },
    );
  }

  bool _matches(Map<String, dynamic> c, String q) {
    if (q.isEmpty) return true;
    if ('${c['name']}'.toLowerCase().contains(q)) return true;
    for (final i in (c['items'] as List?) ?? const []) {
      if ('${(i as Map)['name']}'.toLowerCase().contains(q)) return true;
    }
    return false;
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable();
  @override
  Widget build(BuildContext context) => const SectionCard(
        title: 'المنيو بالأسعار',
        icon: Icons.menu_book_outlined,
        child: EmptyState(
          icon: Icons.construction_outlined,
          text: 'القسم ده بيتفتح مع تحديث اللوحة',
          sub: 'الأصناف والأسعار محتاجة خدمة اللوحة الجديدة، ولسه مش متنشرة',
        ),
      );
}

class _CategoryCard extends StatelessWidget {
  final Map<String, dynamic> cat;
  final String q;
  const _CategoryCard({required this.cat, required this.q});

  @override
  Widget build(BuildContext context) {
    final items = ((cat['items'] as List?) ?? const [])
        .where((i) => q.isEmpty ||
            '${(i as Map)['name']}'.toLowerCase().contains(q) ||
            '${cat['name']}'.toLowerCase().contains(q))
        .toList();

    return SectionCard(
      title: '${cat['name']}',
      icon: Icons.category_outlined,
      actions: [
        Text(itemsCount(items.length), style: const TextStyle(fontSize: 12, color: kMuted)),
        IconButton(
          tooltip: 'إضافة صنف',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.add_circle_outline, size: 19, color: kBrand),
          onPressed: () => addItemSheet(context, '${cat['id']}'),
        ),
        IconButton(
          tooltip: 'تعديل القسم',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.edit_outlined, size: 18, color: kMuted),
          onPressed: () => editCategorySheet(context, cat),
        ),
        IconButton(
          tooltip: 'حذف القسم',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.delete_outline, size: 18, color: kDanger),
          onPressed: () => deleteCategoryFlow(context, cat),
        ),
      ],
      child: Column(
        children: [
          for (final raw in items) _ItemTile(it: Map<String, dynamic>.from(raw as Map)),
        ],
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  final Map<String, dynamic> it;
  const _ItemTile({required this.it});

  @override
  Widget build(BuildContext context) {
    final groups = (it['modifier_groups'] as List?) ?? const [];
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 4),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: '${it['image_url'] ?? ''}'.isEmpty
              ? Container(
                  width: 42,
                  height: 42,
                  color: kBrandTint,
                  child: const Icon(Icons.fastfood_outlined, size: 20, color: kBrand),
                )
              : Image.network('${it['image_url']}', width: 42, height: 42, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                        width: 42,
                        height: 42,
                        color: kBrandTint,
                        child: const Icon(Icons.fastfood_outlined, size: 20, color: kBrand),
                      )),
        ),
        title: Text('${it['name']}',
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk)),
        subtitle: Text(money(num.tryParse('${it['price'] ?? 0}')),
            style: const TextStyle(fontSize: 12.5, color: kBrand, fontWeight: FontWeight.w700)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Pill('${it['is_available'] == true ? 'متاح' : 'موقوف'}',
                it['is_available'] == true ? kBrand : kMuted),
            const SizedBox(width: 4),
            const Icon(Icons.expand_more, size: 18, color: kMuted),
          ],
        ),
        children: [
          Row(children: [
            TextButton.icon(
              onPressed: () => editItemSheet(context, it),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('تعديل', style: TextStyle(fontSize: 12)),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: kDanger),
              onPressed: () => deleteItemFlow(context, it),
              icon: const Icon(Icons.delete_outline, size: 16),
              label: const Text('حذف', style: TextStyle(fontSize: 12)),
            ),
            const Spacer(),
          ]),
          if ('${it['description'] ?? ''}'.trim().isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('${it['description']}',
                    style: const TextStyle(fontSize: 12, color: kMuted)),
              ),
            ),
          if (groups.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text('مفيش إضافات على الصنف ده',
                  style: TextStyle(fontSize: 12, color: kMuted)),
            ),
          for (final g in groups) _GroupRow(g: Map<String, dynamic>.from(g as Map)),
        ],
      ),
    );
  }
}

class _GroupRow extends StatelessWidget {
  final Map<String, dynamic> g;
  const _GroupRow({required this.g});

  @override
  Widget build(BuildContext context) {
    final opts = (g['options'] as List?) ?? const [];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAF9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('${g['name']}',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
            const Spacer(),
            Pill('${g['is_active'] == true ? 'شغالة' : 'مقفولة'}',
                g['is_active'] == true ? kBrand : kMuted),
          ]),
          const SizedBox(height: 6),
          for (final o in opts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(children: [
                Icon(
                  (o as Map)['is_active'] == true
                      ? Icons.check_circle
                      : Icons.remove_circle_outline,
                  size: 14,
                  color: (o)['is_active'] == true ? kBrand : kMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('${o['name']}',
                      style: const TextStyle(fontSize: 12.5, color: kInk)),
                ),
                Text(
                    (num.tryParse('${o['price'] ?? 0}') ?? 0) == 0
                        ? 'مجانًا'
                        : '+${money(num.tryParse('${o['price']}'))}',
                    style: const TextStyle(fontSize: 12, color: kMuted)),
              ]),
            ),
        ],
      ),
    );
  }
}
