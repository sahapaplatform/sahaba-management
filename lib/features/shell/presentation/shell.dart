import 'dart:html' as html;

import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/data/session.dart';
import '../../../core/data/store_repo.dart';
import '../../../core/theme/app_colors.dart';

/// هيكل اللوحة: قايمة جانبية بالمجموعات + الشاشة الحالية.
/// الشاشة مربوطة بالعنوان، فالتحديث بيفضل على نفس الشاشة.
class Shell extends StatefulWidget {
  final String storeName;
  const Shell({super.key, required this.storeName});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;
  int _gen = 0;
  final _scaffold = GlobalKey<ScaffoldState>();

  static const _routeKey = 'sahaba.merchant.screen';

  static String? _urlPath() {
    final seg = Uri.base.pathSegments.where((e) => e.isNotEmpty).toList();
    return seg.isEmpty ? null : seg.first;
  }

  static String? _storedPath() {
    try {
      return html.window.sessionStorage[_routeKey];
    } catch (_) {
      return null;
    }
  }

  static void _storePath(String p) {
    try {
      html.window.sessionStorage[_routeKey] = p;
    } catch (_) {}
  }

  static void _writeUrl(String p) {
    try {
      html.window.history.replaceState(null, '', '/$p');
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    StoreRepo.i.loadAccount();
    final fromUrl = _urlPath();
    final path = fromUrl != null && appRoutes.any((r) => r.path == fromUrl)
        ? fromUrl
        : (_storedPath() ?? appRoutes.first.path);
    _i = routeIndex(path);
    _writeUrl(appRoutes[_i].path);
    _storePath(appRoutes[_i].path);
  }

  void _go(int k) {
    if (k == _i) return;
    setState(() {
      _i = k;
      _gen++;
    });
    _writeUrl(appRoutes[k].path);
    _storePath(appRoutes[k].path);
    if (_scaffold.currentState?.isDrawerOpen == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 980;
    final body = Column(
      children: [
        const _AccountBanner(),
        Expanded(
          child: KeyedSubtree(
            key: ValueKey('${appRoutes[_i].path}#$_gen'),
            child: appRoutes[_i].build(),
          ),
        ),
      ],
    );

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            _Sidebar(current: _i, storeName: widget.storeName, onSelect: _go),
            const VerticalDivider(width: 1),
            Expanded(child: ColoredBox(color: kBg, child: body)),
          ],
        ),
      );
    }

    return Scaffold(
      key: _scaffold,
      appBar: AppBar(
        title: Row(children: [
          Image.asset('assets/images/logo-icon.png', height: 26),
          const SizedBox(width: 8),
          Text(appRoutes[_i].title),
        ]),
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => _scaffold.currentState?.openDrawer(),
        ),
      ),
      drawer: Drawer(child: _Sidebar(current: _i, storeName: widget.storeName, onSelect: _go)),
      body: body,
    );
  }
}

class _Sidebar extends StatelessWidget {
  final int current;
  final String storeName;
  final void Function(int) onSelect;
  const _Sidebar({required this.current, required this.storeName, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<int>>{};
    for (var i = 0; i < appRoutes.length; i++) {
      groups.putIfAbsent(appRoutes[i].group, () => []).add(i);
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
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                      child: Text(g.key,
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w700, color: kMuted)),
                    ),
                    for (final i in g.value)
                      _NavItem(
                        route: appRoutes[i],
                        selected: i == current,
                        onTap: () => onSelect(i),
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
                  Container(
                    width: 32,
                    height: 32,
                    decoration:
                        BoxDecoration(color: kBrandTint, borderRadius: BorderRadius.circular(9)),
                    child: const Icon(Icons.storefront, size: 17, color: kBrand),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(storeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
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
class _AccountBanner extends StatelessWidget {
  const _AccountBanner();

  void _contact(String phone) {
    final text = Uri.encodeComponent('مرحبا، عايز أسدد مستحقات متجرى فى سحابة.');
    html.window.open('https://wa.me/$phone?text=$text', '_blank');
  }

  @override
  Widget build(BuildContext context) {
    final repo = StoreRepo.i;
    return AnimatedBuilder(
      animation: repo,
      builder: (context, _) {
        if (!repo.accountBlocked) return const SizedBox.shrink();
        final expired = repo.accountExpired;
        final balance = num.tryParse('${repo.account?['balance'] ?? 0}') ?? 0;
        final phone = repo.supportWhatsApp;
        return Container(
          width: double.infinity,
          color: const Color(0xFFFFF4E5),
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
          child: Row(
            children: [
              const Icon(Icons.info_outline, size: 18, color: Color(0xFFB26A00)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  expired
                      ? 'اشتراك متجرك خلص. بياناتك كلها موجودة وبتشوفها عادى، بس مفيش طلبات جديدة ولا إعلانات لحد ما تجدد.'
                      : 'عليك مستحقات ${balance.toStringAsFixed(0)} جنيه. بياناتك بتشوفها عادى، بس مفيش طلبات جديدة ولا إعلانات لحد ما تسدد.',
                  style: const TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF7A4A00)),
                ),
              ),
              if (phone != null) ...[
                const SizedBox(width: 10),
                TextButton.icon(
                  onPressed: () => _contact(phone),
                  icon: const Icon(Icons.chat_bubble_outline, size: 16),
                  label: const Text('تواصل معنا'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
