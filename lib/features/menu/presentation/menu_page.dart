import 'package:material_ui/material_ui.dart';

import '../../../core/data/store_repo.dart';
import '../../../core/network/merchant_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';
import 'menu_forms.dart';

/// المنيو: التاجر بيتحكم فى كل حاجة — الأقسام، الأصناف، الأسعار، الصور،
/// الإضافات، الترتيب، والإظهار للعميل.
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
    repo.loadAddons();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _guard(Future<void> Function() fn, {String? done}) async {
    try {
      await fn();
      if (done != null && mounted) toast(context, done);
    } catch (_) {
      if (mounted) toast(context, 'مقدرناش نحفظ التغيير، جرّب تانى', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: repo,
      builder: (context, _) {
        final cats = repo.menu;
        final q = _q.trim().toLowerCase();
        final totalItems = cats.fold<int>(
            0, (a, c) => a + (((c['items'] as List?) ?? const []).length));
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'المنيو',
              sub: '${cats.length} قسم • ${itemsCount(totalItems)}',
              actions: [
                FilledButton.icon(
                  onPressed: () => addCategorySheet(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('قسم جديد'),
                ),
                const SizedBox(width: 6),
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
              if (cats.isNotEmpty) ...[
                SearchField(
                  controller: _search,
                  hint: 'ابحث عن صنف أو قسم',
                  onChanged: (v) => setState(() => _q = v),
                ),
                const SizedBox(height: 12),
              ],
              if (cats.isEmpty)
                SectionCard(
                  title: 'المنيو فاضى',
                  icon: Icons.menu_book_outlined,
                  child: Column(children: [
                    const EmptyState(
                      icon: Icons.add_business_outlined,
                      text: 'لسه مفيش أقسام فى المنيو',
                      sub: 'ابدأ بقسم (مثال: المشويات أو المشروبات)، وبعدها ضيف الأصناف بأسعارها وصورها جواه.',
                    ),
                    FilledButton.icon(
                      onPressed: () => addCategorySheet(context),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('أول قسم'),
                    ),
                  ]),
                )
              else
                for (var i = 0; i < cats.length; i++)
                  if (_matches(cats[i], q))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _CategoryCard(
                        cat: cats[i],
                        q: q,
                        canUp: i > 0,
                        canDown: i < cats.length - 1,
                        onUp: () => _guard(() => repo.moveCategory('${cats[i]['id']}', -1)),
                        onDown: () => _guard(() => repo.moveCategory('${cats[i]['id']}', 1)),
                      ),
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
  final bool canUp;
  final bool canDown;
  final VoidCallback onUp;
  final VoidCallback onDown;
  const _CategoryCard({
    required this.cat,
    required this.q,
    required this.canUp,
    required this.canDown,
    required this.onUp,
    required this.onDown,
  });

  @override
  Widget build(BuildContext context) {
    final all = ((cat['items'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final items = all
        .where((it) =>
            q.isEmpty ||
            '${it['name']}'.toLowerCase().contains(q) ||
            '${cat['name']}'.toLowerCase().contains(q))
        .toList();
    final visible = cat['is_active'] != false;

    return SectionCard(
      title: '${cat['name']}',
      icon: Icons.category_outlined,
      actions: [
        if (!visible) const Pill('مخفى', kMuted),
        Text(itemsCount(all.length), style: const TextStyle(fontSize: 12, color: kMuted)),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(spacing: 4, runSpacing: 0, crossAxisAlignment: WrapCrossAlignment.center, children: [
            OutlinedButton.icon(
              onPressed: () => addItemSheet(context, '${cat['id']}'),
              icon: const Icon(Icons.add, size: 17),
              label: const Text('صنف جديد', style: TextStyle(fontSize: 12.5)),
            ),
            TextButton.icon(
              onPressed: () => editCategorySheet(context, cat),
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('تعديل القسم', style: TextStyle(fontSize: 12.5)),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: kDanger),
              onPressed: () => deleteCategoryFlow(context, cat),
              icon: const Icon(Icons.delete_outline, size: 17),
              label: const Text('حذف القسم', style: TextStyle(fontSize: 12.5)),
            ),
            IconButton(
              tooltip: 'اطلع فوق',
              visualDensity: VisualDensity.compact,
              onPressed: canUp ? onUp : null,
              icon: const Icon(Icons.keyboard_arrow_up, size: 20),
            ),
            IconButton(
              tooltip: 'انزل تحت',
              visualDensity: VisualDensity.compact,
              onPressed: canDown ? onDown : null,
              icon: const Icon(Icons.keyboard_arrow_down, size: 20),
            ),
          ]),
          const SizedBox(height: 6),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text('مفيش أصناف فى القسم ده لسه',
                  style: TextStyle(fontSize: 12.5, color: kMuted)),
            )
          else
            for (final it in items) _ItemTile(it: it, catId: '${cat['id']}'),
          if (items.isNotEmpty) const SizedBox(height: 2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              'الإضافات بتتظبط من صفحة «الإضافات» وتتربط بالصنف من «تعديل الصنف».',
              style: TextStyle(fontSize: 11, color: kMuted.withValues(alpha: 0.9)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  final Map<String, dynamic> it;
  final String catId;
  const _ItemTile({required this.it, required this.catId});

  @override
  Widget build(BuildContext context) {
    final repo = StoreRepo.i;
    final groups = ((it['modifier_groups'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final variants = ((it['variants'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final bySize = it['pricing_mode'] == 'variants' && variants.isNotEmpty;
    final priceLabel = bySize
        ? 'يبدأ من ${money(variants
            .map((v) => num.tryParse('${v['price']}') ?? 0)
            .reduce((a, b) => a < b ? a : b))}'
        : money(num.tryParse('${it['price'] ?? 0}') ?? 0);
    final img = '${it['image_url'] ?? ''}';
    final available = it['is_available'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            InkWell(
              onTap: () => changeItemImage(context, it),
              borderRadius: BorderRadius.circular(10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 46,
                  height: 46,
                  color: kBrandTint,
                  child: img.startsWith('http')
                      ? Image.network(img, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.fastfood_outlined,
                              size: 20, color: kBrand))
                      : const Icon(Icons.fastfood_outlined, size: 20, color: kBrand),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${it['name']}',
                      style: const TextStyle(
                          fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk)),
                  Text(priceLabel,
                      style: const TextStyle(
                          fontSize: 12.5, color: kBrand, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            Column(children: [
              Switch(
                value: available,
                onChanged: (v) async {
                  try {
                    await repo.setItemAvailable(it, v);
                  } catch (_) {
                    if (context.mounted) {
                      toast(context, 'مقدرناش نحفظ التغيير، جرّب تانى', error: true);
                    }
                  }
                },
              ),
              Text(available ? 'متاح' : 'موقوف',
                  style: TextStyle(fontSize: 10.5, color: available ? kBrand : kMuted)),
            ]),
          ]),
          if ('${it['description'] ?? ''}'.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('${it['description']}',
                  style: const TextStyle(fontSize: 11.5, color: kMuted)),
            ),
          if (bySize)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final v in variants)
                    Pill(
                        '${v['name']} • ${money(num.tryParse('${v['price']}') ?? 0)}',
                        v['is_available'] == false ? kMuted : kBrand),
                ],
              ),
            ),
          if (groups.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final g in groups)
                    Pill('${g['name']} • ${((g['options'] as List?) ?? const []).length} خيار',
                        kBrand),
                ],
              ),
            ),
          const SizedBox(height: 2),
          Wrap(spacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
            TextButton.icon(
              onPressed: () => editItemSheet(context, it),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('تعديل', style: TextStyle(fontSize: 12.5)),
            ),
            TextButton.icon(
              onPressed: () => changeItemImage(context, it),
              icon: const Icon(Icons.photo_camera_outlined, size: 16),
              label: Text(img.startsWith('http') ? 'تغيير الصورة' : 'ضيف صورة',
                  style: const TextStyle(fontSize: 12.5)),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: kDanger),
              onPressed: () => deleteItemFlow(context, it),
              icon: const Icon(Icons.delete_outline, size: 16),
              label: const Text('حذف', style: TextStyle(fontSize: 12.5)),
            ),
            IconButton(
              tooltip: 'اطلع فوق',
              visualDensity: VisualDensity.compact,
              onPressed: () async {
                try {
                  await repo.moveItem(catId, '${it['id']}', -1);
                } catch (_) {}
              },
              icon: const Icon(Icons.keyboard_arrow_up, size: 20),
            ),
            IconButton(
              tooltip: 'انزل تحت',
              visualDensity: VisualDensity.compact,
              onPressed: () async {
                try {
                  await repo.moveItem(catId, '${it['id']}', 1);
                } catch (_) {}
              },
              icon: const Icon(Icons.keyboard_arrow_down, size: 20),
            ),
          ]),
        ],
      ),
    );
  }
}
