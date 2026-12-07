import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahaba_merchant/core/data/store_repo.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/core/network/merchant_api.dart';
import 'package:sahaba_merchant/features/account/domain/account_repo.dart';
import 'package:sahaba_merchant/features/store/domain/store_settings_repo.dart';
import 'package:sahaba_merchant/features/store/presentation/store_page.dart';

/// عميل بيرد على كل حاجة بـ200، إلا المسارات اللي بنعلّقها.
class HangingClient {
  HangingClient({this.hang = const ['store', 'account']});

  final List<String> hang;

  http.Client client() => MockClient((req) {
        final path = req.url.path;
        if (hang.any(path.endsWith)) {
          // شبكة معلّقة: الطلب ما بيرجعش أبدًا.
          return Completer<http.Response>().future;
        }
        return Future.value(http.Response.bytes(
            utf8.encode(jsonEncode(<String, dynamic>{})), 200,
            headers: {'content-type': 'application/json; charset=utf-8'}));
      });
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
  });

  setUp(() {
    Api.token = 'test-token';
    MerchantApi.available = true;
    StoreRepo.i.reset();
    StoreSettingsRepo.i.reset();
    AccountRepo.i.reset();
  });

  testWidgets('شبكة معلّقة: رسالة «حاول تاني» بعد 12 ثانية — مش شاشة مجمّدة',
      (t) async {
    Api.client = HangingClient().client();

    await t.pumpWidget(const MaterialApp(
      locale: Locale('ar'),
      home: Scaffold(body: StorePage()),
    ));
    await t.pump();

    // أول 11 ثانية: لسه بيحمّل، مفيش رسالة ولا تعليق للواجهة.
    await t.pump(const Duration(seconds: 11));
    expect(find.text('حاول تاني'), findsNothing);

    // بعد المهلة (12 ثانية) الخطأ بيظهر.
    await t.pump(const Duration(seconds: 2));
    await t.pump();
    expect(find.text('حاول تاني'), findsWidgets);
    expect(find.textContaining('اتصال'), findsWidgets);
  });

  testWidgets('مسار الإقلاع بيرجع بسرعة لما السيرفر يرد', (t) async {
    Api.client = HangingClient(hang: const []).client();

    await t.pumpWidget(const MaterialApp(
      locale: Locale('ar'),
      home: Scaffold(body: StorePage()),
    ));
    await t.pump();
    await t.pump(const Duration(seconds: 1));

    expect(find.text('حاول تاني'), findsNothing);
  });
}
