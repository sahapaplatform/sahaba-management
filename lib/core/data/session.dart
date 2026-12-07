import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/config.dart';
import '../network/api.dart';
import 'store_repo.dart';

/// جلسة المتجر: تفعيل بكود لوحة التاجر، استرجاع الجلسة بعد إعادة تحميل الصفحة، وخروج.
class Session extends ChangeNotifier {
  Session._();
  static final Session i = Session._();

  Map<String, dynamic>? store;
  bool ready = false;
  bool busy = false;
  String? error;

  bool get signedIn => store != null;

  /// بنقرا التوكن والمتجر من تخزين المتصفح قبل أول رسمة.
  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final t = prefs.getString(Config.tokenKey);
    final s = prefs.getString(Config.storeKey);
    if (t != null && s != null) {
      Api.token = t;
      try {
        store = Map<String, dynamic>.from(jsonDecode(s) as Map);
      } catch (_) {
        store = null;
      }
      // توكن قديم ومتجر متوقف: أول نداء هيرجّع 403 ونطلع برة بهدوء.
    }
    ready = true;
    notifyListeners();
  }

  Future<bool> login(String code) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final j = await Api.activate(code);
      final t = j['token'] as String?;
      final r = j['restaurant'];
      if (t == null || r is! Map) throw ApiError(500, 'BAD_RESPONSE');
      Api.token = t;
      store = Map<String, dynamic>.from(r);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(Config.tokenKey, t);
      await prefs.setString(Config.storeKey, jsonEncode(store));
      StoreRepo.i.reset();
      return true;
    } on ApiError catch (e) {
      error = switch (e.code) {
        'INVALID_CODE' => 'الكود غلط، تأكد منه وجرّب تاني',
        'STORE_DEACTIVATED' => 'المتجر موقوف حاليًا، كلّم الدعم',
        'WRONG_APP_CODE' => 'الكود ده مش كود لوحة التاجر',
        _ => 'مقدرناش نفعّل، جرّب تاني',
      };
      return false;
    } catch (_) {
      error = 'مفيش اتصال بالنت، جرّب تاني';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    Api.token = null;
    store = null;
    StoreRepo.i.reset();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(Config.tokenKey);
    await prefs.remove(Config.storeKey);
    notifyListeners();
  }

  /// الجلسة بقت مش صالحة (401 من غير ما التوكن يتجدد): بنرجع لشاشة الدخول.
  Future<void> expire() async {
    if (store == null) return;
    error = 'انتهت الجلسة، ادخل الكود تانى';
    await logout();
  }
}
