import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sahaba_merchant/app/app_repo.dart';
import 'package:sahaba_merchant/core/constants/api_errors.dart';
import 'package:sahaba_merchant/core/data/session.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/features/auth/presentation/login_page.dart';
import 'package:sahaba_merchant/features/auth/state/login_cubit.dart';

/// شاشة الدخول: كل رفض لازم يبان للمستخدم برسالة مختلفة.
/// العيب اللي اتشاف على اللايف 2026-12-07: الحقل بيتمسح، اللوحة مابتدخلش،
/// ومفيش أي رسالة — لأن الكود الفاضي كان بيرجع `false` من غير ما يبعت حاجة
/// للسيرفر ومن غير ما يقول للمستخدم أي كلمة.
const _wrongCode = 'MCH-0000-0000-0000-0000';

Future<void> _pump(WidgetTester t) async {
  await t.pumpWidget(
    RepositoryProvider<AppRepo>.value(
      value: AppRepo(Session.i),
      child: const MaterialApp(locale: Locale('ar'), home: LoginPage()),
    ),
  );
  await t.pumpAndSettle();
}

http.Response _json(Object body, int status) => http.Response.bytes(
    utf8.encode(jsonEncode(body)), status,
    headers: {'content-type': 'application/json'});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Api.token = null;
    Session.i.store = null;
    Session.i.busy = false;
    Session.i.error = null;
  });

  testWidgets('كود فاضي: رسالة واضحة ومفيش أي نداء للسيرفر', (t) async {
    var calls = 0;
    Api.client = MockClient((req) async {
      calls++;
      return _json({'token': 't'}, 200);
    });
    await _pump(t);

    await t.tap(find.text('دخول'));
    await t.pumpAndSettle();

    expect(find.text(LoginCubit.emptyCodeText), findsOneWidget);
    expect(calls, 0);
    // اللوحة فضلت على شاشة الدخول.
    expect(find.text('لوحة التاجر'), findsOneWidget);
  });

  testWidgets('مسافات بس بتتحسب كود فاضي', (t) async {
    var calls = 0;
    Api.client = MockClient((req) async {
      calls++;
      return _json({'token': 't'}, 200);
    });
    await _pump(t);

    await t.enterText(find.byType(TextField), '    ');
    await t.tap(find.text('دخول'));
    await t.pumpAndSettle();

    expect(find.text(LoginCubit.emptyCodeText), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets('كود ناقص: رسالة تالتة مختلفة ومفيش نداء', (t) async {
    var calls = 0;
    Api.client = MockClient((req) async {
      calls++;
      return _json({'error': 'INVALID_CODE'}, 401);
    });
    await _pump(t);

    await t.enterText(find.byType(TextField), 'MCH-12');
    await t.tap(find.text('دخول'));
    await t.pumpAndSettle();

    expect(find.text(LoginCubit.shortCodeText), findsOneWidget);
    expect(find.text('الكود غلط، تأكد منه وجرّب تاني'), findsNothing);
    expect(calls, 0);
  });

  testWidgets('كود غلط من السيرفر: رسالة الرفض والكود بيفضل في الحقل',
      (t) async {
    Api.client = MockClient((req) async {
      expect(req.url.path, endsWith('/merchant/activate'));
      return _json({'error': 'INVALID_CODE'}, 401);
    });
    await _pump(t);

    await t.enterText(find.byType(TextField), _wrongCode);
    await t.tap(find.text('دخول'));
    await t.pumpAndSettle();

    expect(find.text('الكود غلط، تأكد منه وجرّب تاني'), findsOneWidget);
    final field = t.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, _wrongCode);
  });

  testWidgets('شبكة واقعة: رسالة مختلفة عن الكود الغلط', (t) async {
    Api.client = MockClient((req) async => throw Exception('no network'));
    await _pump(t);

    await t.enterText(find.byType(TextField), _wrongCode);
    await t.tap(find.text('دخول'));
    await t.pumpAndSettle();

    expect(find.text(networkErrorText), findsOneWidget);
    expect(find.text('الكود غلط، تأكد منه وجرّب تاني'), findsNothing);
  });

  testWidgets('الكتابة بعد الخطأ بتمسح الرسالة القديمة', (t) async {
    Api.client =
        MockClient((req) async => _json({'error': 'INVALID_CODE'}, 401));
    await _pump(t);

    await t.enterText(find.byType(TextField), _wrongCode);
    await t.tap(find.text('دخول'));
    await t.pumpAndSettle();
    expect(find.text('الكود غلط، تأكد منه وجرّب تاني'), findsOneWidget);

    await t.enterText(find.byType(TextField), '${_wrongCode}X');
    await t.pumpAndSettle();

    expect(find.text('الكود غلط، تأكد منه وجرّب تاني'), findsNothing);
  });

  testWidgets('متجر موقوف: رسالته الخاصة مش رسالة الكود الغلط', (t) async {
    Api.client =
        MockClient((req) async => _json({'error': 'STORE_DEACTIVATED'}, 403));
    await _pump(t);

    await t.enterText(find.byType(TextField), _wrongCode);
    await t.tap(find.text('دخول'));
    await t.pumpAndSettle();

    expect(find.text('المتجر موقوف حاليًا، كلّم الدعم'), findsOneWidget);
  });
}
