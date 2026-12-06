import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'core/data/session.dart';
import 'core/data/store_repo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  await Session.i.restore();
  StoreRepo.i.onExpired = Session.i.expire;
  runApp(const MerchantApp());
}
