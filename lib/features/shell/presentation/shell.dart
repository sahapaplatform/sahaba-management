import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/platform/route_url.dart';
import '../../../core/utils/format.dart';
import '../../../core/theme/app_colors.dart';
import '../../account/domain/account_repo.dart';
import '../../store/domain/store_settings_repo.dart';
import '../state/account_cubit.dart';
import '../state/account_state.dart';
import '../state/shell_cubit.dart';
import '../state/shell_state.dart';
import 'sidebar.dart';

/// هيكل اللوحة: قايمة جانبية بالمجموعات + الشاشة الحالية.
/// الشاشة مربوطة بالعنوان، فالتحديث بيفضل على نفس الشاشة.
class Shell extends StatelessWidget {
  final String storeName;
  const Shell({super.key, required this.storeName});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ShellCubit(StoreSettingsRepo.i)..init()),
        BlocProvider(create: (_) => AccountCubit(AccountRepo.i)..load()),
      ],
      child: _ShellView(storeName: storeName),
    );
  }
}

class _ShellView extends StatefulWidget {
  final String storeName;
  const _ShellView({required this.storeName});

  @override
  State<_ShellView> createState() => _ShellViewState();
}

class _ShellViewState extends State<_ShellView> {
  final _scaffold = GlobalKey<ScaffoldState>();

  void _go(int k) {
    context.read<ShellCubit>().go(k);
    if (_scaffold.currentState?.isDrawerOpen == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ShellCubit, ShellState>(
      builder: (context, state) {
        final i = state.index;
        final wide = MediaQuery.of(context).size.width >= 980;
        final body = Column(
          children: [
            const _AccountBanner(),
            Expanded(
              child: KeyedSubtree(
                key: ValueKey('${appRoutes[i].path}#${state.generation}'),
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
                  adsEnabled: state.adsEnabled,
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
              adsEnabled: state.adsEnabled,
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
    openExternal('https://wa.me/$phone?text=$text');
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountCubit, AccountState>(
      builder: (context, account) {
        if (!account.blocked) return const SizedBox.shrink();
        final expired = account.expired;
        final balance = account.balance;
        final phone = account.supportPhone;
        return Container(
          width: double.infinity,
          color: kBannerBg,
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
          child: Row(
            children: [
              const Icon(Icons.info_outline, size: 18, color: kBannerIcon),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  accountBannerText(
                    expired: expired,
                    balance: balance,
                    canTakeOrders: account.canTakeOrders,
                    debtOverLimit: account.debtOverLimit,
                  ),
                  style: const TextStyle(fontSize: 12.5, height: 1.5, color: kBannerText),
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

/// نص شريط المستحقات. حالة الطلبات بتتقرا من السيرفر (`can_take_orders`)،
/// مش من `due` — ممكن يكون على المتجر مستحقات والطلبات شغالة.
/// باج ٢٠٢٦-١٢-٠٨: البانر كان بيقول «مفيش طلبات جديدة» والسيرفر بيقول `can_take_orders: true`.
String accountBannerText({
  required bool expired,
  required double balance,
  required bool? canTakeOrders,
  required bool debtOverLimit,
}) {
  final debt = debtOverLimit ? ' ووصلت حد المديونية.' : '';
  if (expired) {
    return 'اشتراك متجرك خلص. بياناتك كلها موجودة وبتشوفها عادى، بس مفيش طلبات جديدة ولا إعلانات لحد ما تجدد.$debt';
  }
  final amount = money(balance);
  if (canTakeOrders == true) {
    return 'إجمالي المستحق $amount. الطلبات شغالة، والإعلانات متوقفة لحد السداد.$debt';
  }
  if (canTakeOrders == false) {
    return 'إجمالي المستحق $amount. بياناتك بتشوفها عادى، بس مفيش طلبات جديدة ولا إعلانات لحد ما تسدد.$debt';
  }
  return 'إجمالي المستحق $amount. بياناتك بتشوفها عادى، والإعلانات متوقفة لحد السداد.$debt';
}
