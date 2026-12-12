import 'dart:async';
import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sahaba_merchant/app/app_repo.dart';
import 'package:sahaba_merchant/core/config/config.dart';
import 'package:sahaba_merchant/core/constants/api_errors.dart';
import 'package:sahaba_merchant/core/data/session.dart';
import 'package:sahaba_merchant/core/network/api.dart';
import 'package:sahaba_merchant/features/auth/presentation/login_page.dart';

/// سقوط الجلسة بسبب تدوير كود المتجر (`MERCHANT_CODE_ROTATED`): السيرفر بيبطّل
/// كل التوكنات القديمة و`merchant/refresh` بترجع 401. اللوحة كانت بترجّع التاجر
/// لشاشة الدخول من غير أي كلمة، فيفتكر إنها بايظة (شكوى ٢٠٢٦-١٢-٠٧).
/// المطلوب: شاشة الدخول تقول «كود الدخول اتغيّر» بدل «انتهت الجلسة» وبدل الصمت.
http.Response _json(Object body, int status) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

/// نداء بيفشل بـ401 والتجديد بيفشل بالكود اللي بنحدده، زي ما بيحصل على اللايف.
Future<void> _failWithRefreshCode(
  String refreshError, {
  String? serverMessage,
}) async {
  Api.client = MockClient((req) async {
    if (req.url.path.endsWith('/refresh')) {
      return _json({
        'error': refreshError,
        if (serverMessage != null) 'message': serverMessage,
      }, 401);
    }
    return _json({'error': 'EXPIRED_TOKEN'}, 401);
  });
  final done = Completer<void>();
  Api.onAuthExpired = () async {
    await Session.i.expire();
    done.complete();
  };
  try {
    await Api.call('GET', 'merchant/orders');
  } on ApiError {
    Api.onAuthExpired!();
  }
  await done.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Api.token = null;
    Api.refreshErrorCode = null;
    Session.i.store = null;
    Session.i.busy = false;
    Session.i.error = null;
    Session.i.notice = null;
    Api.onAuthExpired = null;
  });

  tearDown(() {
    Api.client = http.Client();
    Api.onAuthExpired = null;
  });

  test('كود المتجر اتغيّر: شاشة الدخول تقول كده مش «انتهت الجلسة»', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      Config.tokenKey: 'old-token',
      Config.storeKey: '{"id":"s1","name":"SheepBurger"}',
    });
    await Session.i.restore();
    expect(Session.i.signedIn, isTrue);

    await _failWithRefreshCode('MERCHANT_CODE_ROTATED');

    expect(Session.i.signedIn, isFalse);
    expect(Session.i.notice, codeRotatedText);
    expect(Session.i.notice, isNot(sessionEndedText));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.get(Config.tokenKey), isNull);
  });

  test('رسالة السيرفر العربية بتتعرض زي ما هي مع كود التدوير', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      Config.tokenKey: 'old-token',
      Config.storeKey: '{"id":"s1","name":"SheepBurger"}',
    });
    await Session.i.restore();

    await _failWithRefreshCode(
      'MERCHANT_CODE_ROTATED',
      serverMessage: 'كود الدخول اتغيّر. ادخل بكود المتجر الجديد.',
    );

    expect(Session.i.notice, 'كود الدخول اتغيّر. ادخل بكود المتجر الجديد.');
  });

  test('401 عادي: رسالة انتهاء الجلسة العادية', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      Config.tokenKey: 'old-token',
      Config.storeKey: '{"id":"s1","name":"SheepBurger"}',
    });
    await Session.i.restore();

    await _failWithRefreshCode('INVALID_TOKEN');

    expect(Session.i.signedIn, isFalse);
    expect(Session.i.notice, sessionEndedText);
  });

  test('التجديد الناجح مابيسيبش أثر لكود خطأ قديم', () async {
    var calls = 0;
    Api.client = MockClient((req) async {
      if (req.url.path.endsWith('/refresh')) {
        return _json({'token': 'new-token'}, 200);
      }
      calls++;
      // أول نداء بالتوكن القديم بياخد 401، وبعد التجديد بينجح.
      if (calls == 1) return _json({'error': 'EXPIRED_TOKEN'}, 401);
      return _json({'orders': []}, 200);
    });
    Api.token = 'old-token';
    Api.refreshErrorCode = 'MERCHANT_CODE_ROTATED';

    await Api.call('GET', 'merchant/orders');

    expect(Api.refreshErrorCode, isNull);
    expect(Api.token, 'new-token');
  });

  testWidgets('الرسالة بتظهر على شاشة الدخول فوق حقل الكود', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Session.i.store = null;
    Session.i.notice = codeRotatedText;

    await tester.pumpWidget(
      RepositoryProvider<AppRepo>.value(
        value: AppRepo(Session.i),
        child: const MaterialApp(locale: Locale('ar'), home: LoginPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(codeRotatedText), findsOneWidget);
    expect(find.text('كود لوحة التاجر'), findsOneWidget);
  });
}
