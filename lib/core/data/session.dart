import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/config.dart';
import '../network/api.dart';
import 'store_repo.dart';

/// جلسة المتجر: تفعيل بكود الاستقبال، استرجاع الجلسة بعد إعادة تحميل الصفحة، وخروج.
class Session extends ChangeNotifier {
  Session._();
  static final Session i = Session._();

  Map<String, dynamic>? store;
  bool ready = false;
  bool busy = false;
  String? error;

  bool get signedIn => store != null;

  /// بنقرا التوكن والمتجر من تخزين المتصفح قبل أول رسمة.
  ///
  /// التخزين ده بيتكتب من إصدارات مختلفة من اللوحة، فالقيمة ممكن تكون محفوظة
  /// بشكل قديم (خريطة بدل نص). قراءة `getString` بترمى TypeError في الحالة دى
  /// والرسمة بتقف على اللوجو للأبد من غير أى رسالة، فبنقرا بحذر: أى قيمة مش
  /// نص، أو نص مش JSON، بتتمسح والشاشة تروح لشاشة الكود بدل ما اللوحة تقع.
  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    String? t;
    String? s;
    try {
      t = _asText(prefs.get(Config.tokenKey));
      s = _asText(prefs.get(Config.storeKey));
    } catch (_) {
      t = null;
      s = null;
    }
    Map<String, dynamic>? parsed;
    if (t != null && s != null) {
      try {
        final d = jsonDecode(s);
        if (d is Map) parsed = Map<String, dynamic>.from(d);
      } catch (_) {
        parsed = null;
      }
    }
    if (t == null || parsed == null) {
      // جلسة بشكل قديم أو ناقصة: بنمسحها ونرجع لشاشة الدخول.
      await prefs.remove(Config.tokenKey);
      await prefs.remove(Config.storeKey);
      Api.token = null;
      store = null;
      ready = true;
      notifyListeners();
      return;
    }
    Api.token = t;
    store = parsed;
    // توكن قديم ومتجر متوقف: أول نداء هيرجّع 403 ونطلع برة بهدوء.
    ready = true;
    notifyListeners();
  }

  /// القيمة من التخزين كنص. أى شكل تانى (خريطة/قائمة/رقم) مش صالح كجلسة،
  /// فبيرجع null بدل ما يرمى.
  static String? _asText(Object? v) => v is String ? v : null;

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
