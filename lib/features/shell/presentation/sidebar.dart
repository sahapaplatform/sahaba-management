import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/data/session.dart';
import '../../../core/theme/app_colors.dart';

/// القايمة الجانبية للوحة التاجر. مابتستوردش dart:html زى الـshell، عشان
/// تتختبر عادى فى flutter test.
class MerchantSidebar extends StatelessWidget {
  final int current;
  final String storeName;
  final bool adsEnabled;
  final void Function(int) onSelect;
  const MerchantSidebar({
    super.key,
    required this.current,
    required this.storeName,
    required this.adsEnabled,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    // بس الشاشات المسموح بيها؛ «الإعلانات» مش فى القايمة أصلاً لو مش مفعّلة.
    final groups = <String, List<AppRoute>>{};
    for (final r in visibleRoutes(adsEnabled: adsEnabled)) {
      groups.putIfAbsent(r.group, () => []).add(r);
    }

    return Container(
      width: 252,
      color: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
              child: Row(children: [
                Image.asset('assets/images/logo-icon.png', height: 34),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('سحابة',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kInk)),
                      Text('لوحة التاجر', style: TextStyle(fontSize: 11.5, color: kMuted)),
                    ],
                  ),
                ),
              ]),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  for (final g in groups.entries) ...[
                    // مجموعة فيها شاشة واحدة بس: الضغط على عنوانها بيفتح الشاشة على
                    // طول. «الإعدادات» كانت عنوان ساكت والضغط عليه مابيعملش حاجة.
                    if (g.value.length == 1)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => onSelect(appRoutes.indexOf(g.value.first)),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
                            child: Text(g.key,
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w700, color: kMuted)),
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                        child: Text(g.key,
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w700, color: kMuted)),
                      ),
                    for (final r in g.value)
                      _NavItem(
                        route: r,
                        selected: appRoutes.indexOf(r) == current,
                        onTap: () => onSelect(appRoutes.indexOf(r)),
                      ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Row(
                children: [
                  // اسم المتجر نفسه بيفتح «إعدادات المتجر»: التاجر بيبص على اسم
                  // متجره ويقرب يدوس عليه، وكانت الشريحة ساكتة تمامًا.
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: () => onSelect(routeIndex('store')),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                  color: kBrandTint, borderRadius: BorderRadius.circular(9)),
                              child: const Icon(Icons.storefront, size: 17, color: kBrand),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(storeName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: kInk)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'خروج',
                    icon: const Icon(Icons.logout, size: 18, color: kMuted),
                    onPressed: () => Session.i.logout(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final AppRoute route;
  final bool selected;
  final VoidCallback onTap;
  const _NavItem({required this.route, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
      child: Material(
        color: selected ? kBrandTint : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(children: [
              Icon(route.icon, size: 18, color: selected ? kBrand : kMuted),
              const SizedBox(width: 10),
              Expanded(
                child: Text(route.title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected ? kBrand : kInk,
                    )),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}


/// شريط حالة الحساب: بيظهر لما الاشتراك يخلص أو يبقى عليه فلوس.
/// التاجر بيفضل يشوف كل حاجة (طلبات وتقارير) — اللى بيقف هو الإعلانات الجديدة
/// والطلبات الجديدة، وده بيتحكم فيه السيرفر مش الشاشة.
