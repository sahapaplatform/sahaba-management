import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sahaba_merchant/core/config/config.dart';
import 'package:sahaba_merchant/core/data/session.dart';
import 'package:sahaba_merchant/core/network/api.dart';

/// استرجاع الجلسة المحفوظة: اللوحة لازم تفتح مهما كان شكل اللى محفوظ.
/// الإصدار اللى قبل ده كان بيقرا getString على طول، فلما القيمة المحفوظة من
/// إصدار أقدم تكون خريطة بترمى TypeError والرسمة تقف على اللوجو للأبد
/// (شكوى 2026-12-07: «اللوحة واقفة على اللوجو ومفيش أى رسالة»).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Api.token = null;
    Session.i.store = null;
    Session.i.ready = false;
    Session.i.error = null;
  });

  test('جلسة محفوظة بشكل قديم (خريطة) بتتمسح والشاشة تروح للكود', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      Config.tokenKey: <String, Object>{'old': 'shape'},
      Config.storeKey: <String, Object>{'id': 'x'},
    });

    await Session.i.restore();

    expect(Session.i.signedIn, isFalse);
    expect(Session.i.ready, isTrue);
    expect(Api.token, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.get(Config.tokenKey), isNull);
    expect(prefs.get(Config.storeKey), isNull);
  });

  test('نص مش JSON بيتعامل زى جلسة بايظة', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      Config.tokenKey: 'tok',
      Config.storeKey: 'not-json',
    });

    await Session.i.restore();

    expect(Session.i.signedIn, isFalse);
    expect(Api.token, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.get(Config.storeKey), isNull);
  });

  test('جلسة سليمة بتفضل شغالة', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      Config.tokenKey: 'tok',
      Config.storeKey: '{"id":"s1","name":"SheepBurger"}',
    });

    await Session.i.restore();

    expect(Session.i.signedIn, isTrue);
    expect(Api.token, 'tok');
    expect(Session.i.store!['name'], 'SheepBurger');
  });
}
