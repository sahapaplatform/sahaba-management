import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/config.dart';

/// خطأ الـAPI: بنحتفظ بكود الخطأ عشان الشاشة تقول رسالة عربية مفهومة.
class ApiError implements Exception {
  final int status;
  final String code;

  /// رسالة السيرفر نفسها لو بعت واحدة (بيبعتها فى حالات معروفة زى المتجر
  /// الموقوف). بنعرضها زى ما هى بدل ما نخترع رسالة عامة.
  final String? message;
  ApiError(this.status, this.code, [this.message]);

  bool get isAuth => status == 401;
  bool get isDeactivated => code == 'STORE_DEACTIVATED';

  @override
  String toString() => 'ApiError($status, $code)';
}

/// عميل الـAPI بتاع المتجر. كل نداء بيتثبت على توكن المتجر، والسيرفر بيرجّع
/// بيانات المتجر صاحبه بس — مفيش أى متجر تانى فى الرد.
class Api {
  Api._();

  static String? token;

  /// هوك واحد لانتهاء الجلسة: أى ريبو شاف 401 بينده عليه، والتطبيق بيرجع
  /// لشاشة الدخول. بيتظبط مرة واحدة فى main.
  static void Function()? onAuthExpired;

  // عميل واحد مشترك: الاتصالات بتفضل مفتوحة (keep-alive).
  // قابل للتبديل من الاختبارات (MockClient) عشان الشاشات تتختبر بنداءات حقيقية الشكل.
  static http.Client _c = http.Client();
  static set client(http.Client c) => _c = c;

  static Uri _u(String path, [Map<String, String>? query, String? root]) {
    final base = Uri.parse('${root ?? Config.apiBase}/$path');
    return base.replace(
      queryParameters: {
        ...base.queryParameters,
        ...?query,
        'forceFunctionRegion': Config.functionRegion,
      },
    );
  }

  /// كود الخطأ اللي رجع من `merchant/refresh` آخر مرة فشل فيها. شاشة الدخول
  /// بتفرّق بيه بين جلسة انتهت عادي وكود متجر اتغيّر (`MERCHANT_CODE_ROTATED`)،
  /// وبيتمسح أول ما التجديد ينجح.
  static String? refreshErrorCode;

  /// رسالة السيرفر العربية اللي جت مع كود الخطأ — بنعرضها زي ما هي بدل ما
  /// نخترع نص من عندنا (عقد `MERCHANT_CODE_ROTATED`).
  static String? refreshErrorText;

  /// آخر خطأ ٤٠١ من أي نداء، عشان شاشة الدخول تعرف السبب حتى لو التجديد
  /// نفسه هو اللي فشل.
  static ApiError? lastAuthError;

  static Future<bool>? _refreshing;

  /// التوكن بيعيش ٣٠ يوم. أول 401 بنحاول نجيبه من جديد مرة واحدة بهدوء.
  static Future<bool> _refresh() =>
      _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  static Future<bool> _doRefresh() async {
    final t = token;
    if (t == null) return false;
    try {
      final r = await _c
          .post(
            _u('refresh', null, Config.merchantBase),
            headers: {'authorization': 'Bearer $t'},
          )
          .timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) {
        final j = _decode(r);
        final c = j is Map ? '${j['error'] ?? j['code'] ?? ''}' : '';
        final m = j is Map ? '${j['message'] ?? ''}'.trim() : '';
        refreshErrorCode = c.isEmpty ? null : c;
        refreshErrorText = m.isEmpty ? null : m;
        return false;
      }
      final j = jsonDecode(r.body);
      if (j is! Map || j['token'] is! String) return false;
      token = j['token'] as String;
      refreshErrorCode = null;
      refreshErrorText = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(Config.tokenKey, token!);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// تفعيل المتجر بكود لوحة التاجر — بيرجّع التوكن وبيانات المتجر.
  static Future<Map<String, dynamic>> activate(String code) async {
    final r = await _c
        .post(
          _u('activate', null, Config.merchantBase),
          headers: {'content-type': 'application/json'},
          body: jsonEncode({'code': code.trim()}),
        )
        .timeout(const Duration(seconds: 25));
    final j = _decode(r);
    if (r.statusCode >= 400) {
      throw ApiError(r.statusCode, '${j is Map ? j['error'] ?? '' : ''}');
    }
    return Map<String, dynamic>.from(j as Map);
  }

  static dynamic _decode(http.Response r) {
    if (r.body.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {
      return null;
    }
  }

  static Future<dynamic> call(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    bool auth = true,
    bool retried = false,
    String? base,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final uri = _u(path, query, base);
    final headers = <String, String>{'content-type': 'application/json'};
    if (auth && token != null) headers['authorization'] = 'Bearer $token';
    final b = body == null ? null : jsonEncode(body);

    Future<http.Response> send() => switch (method) {
      'GET' => _c.get(uri, headers: headers),
      'POST' => _c.post(uri, headers: headers, body: b),
      'PUT' => _c.put(uri, headers: headers, body: b),
      'PATCH' => _c.patch(uri, headers: headers, body: b),
      'DELETE' => _c.delete(uri, headers: headers, body: b),
      _ => throw ArgumentError(method),
    };

    final r = await send().timeout(timeout);
    final j = _decode(r);
    if (r.statusCode == 401 && auth && !retried && await _refresh()) {
      return call(
        method,
        path,
        body: body,
        query: query,
        auth: auth,
        retried: true,
        base: base,
        timeout: timeout,
      );
    }
    if (r.statusCode >= 400) {
      final code = j is Map ? '${j['error'] ?? j['code'] ?? ''}' : '';
      final raw = j is Map ? j['message'] : null;
      final msg = raw == null ? '' : '$raw'.trim();
      final err = ApiError(r.statusCode, code, msg.isEmpty ? null : msg);
      // كود التجديد أخص من كود النداء الأصلي (النداء بيرجّع EXPIRED_TOKEN
      // والتجديد بيرجّع MERCHANT_CODE_ROTATED)، فبنحتفظ بالأخص.
      if (err.isAuth && refreshErrorCode == null) lastAuthError = err;
      throw err;
    }
    return j;
  }
}
