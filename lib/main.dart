import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_custom.dart';

import 'app/app.dart';
import 'app/app_repo.dart';
import 'core/data/session.dart';
import 'core/data/store_repo.dart';
import 'core/utils/ar_date_symbols.dart';
import 'core/network/api.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // بيانات العربي بس — مش بيانات كل اللغات (توفير ~178 ك.ب في البناء).
  initializeDateFormattingCustom(
    locale: 'ar',
    symbols: arDateSymbols(),
    patterns: arDatePatterns(),
  );
  final appRepo = AppRepo(Session.i);
  await appRepo.restore();
  Api.onAuthExpired = appRepo.expire;
  StoreRepo.i.onExpired = appRepo.expire;
  runApp(MerchantApp(repo: appRepo));
}
