import 'dart:html' as html;

import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import 'sidebar.dart';
import '../../../core/data/store_repo.dart';
import '../../../core/utils/format.dart';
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
    // ads_enabled من بيانات المتجر هى اللى بتقرر تبويب الإعلانات يظهر ولا لأ
    StoreRepo.i.loadStore(quiet: true);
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
    return AnimatedBuilder(
      animation: StoreRepo.i,
      builder: (context, _) {
        final info = StoreRepo.i.storeInfo;
        final adsEnabled = info?['ads_enabled'] == true;
        // الإعلانات مقفولة للمتجر: التبويب بيتشال، والمسار نفسه كمان مابيفتحش.
        final offAds = info != null && !adsEnabled && appRoutes[_i].path == 'ads';
        if (offAds) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && appRoutes[_i].path == 'ads') _go(0);
          });
        }
        final i = offAds ? 0 : _i;
        final wide = MediaQuery.of(context).size.width >= 980;
        final body = Column(
          children: [
            const _AccountBanner(),
            Expanded(
              child: KeyedSubtree(
                key: ValueKey('${appRoutes[i].path}#$_gen'),
                child: appRoutes[i].build(),
              ),
            ),
          ],
        );

        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                MerchantSidebar(
                  current: i,
                  storeName: widget.storeName,
                  adsEnabled: adsEnabled,
                  onSelect: _go,
                ),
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
              Text(appRoutes[i].title),
            ]),
            leading: IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => _scaffold.currentState?.openDrawer(),
            ),
          ),
          drawer: Drawer(
            child: MerchantSidebar(
              current: i,
              storeName: widget.storeName,
              adsEnabled: adsEnabled,
              onSelect: _go,
            ),
          ),
          body: body,
        );
      },
    );
  }
}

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
                      : 'عليك مستحقات ${money(balance)}. بياناتك بتشوفها عادى، بس مفيش طلبات جديدة ولا إعلانات لحد ما تسدد.',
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
