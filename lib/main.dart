import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'app/app_repo.dart';
import 'core/data/session.dart';
import 'core/data/store_repo.dart';
import 'core/network/api.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  final appRepo = AppRepo(Session.i);
  await appRepo.restore();
  Api.onAuthExpired = appRepo.expire;
  StoreRepo.i.onExpired = appRepo.expire;
  runApp(MerchantApp(repo: appRepo));
}
