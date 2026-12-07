import '../config/config.dart';
import 'api.dart';

/// نداءات لوحة التاجر الإضافية (تقارير، مناديب، إعدادات المتجر، إعلانات).
/// دى شغالة على دالة `merchant` المنفصلة، مش على دالة التطبيق. لو الدالة
/// لسه مش منشورة بترجع 404، وبنعلّم `available = false` عشان الشاشة تقول
/// الحقيقة بدل ما تعرض أرقام وهمية.
class MerchantApi {
  MerchantApi._();
  static final MerchantApi i = MerchantApi._();

  static bool available = true;

  static Future<dynamic> _call(String method, String path,
      {Object? body, Map<String, String>? query, Duration? timeout}) async {
    if (!available) throw ApiError(404, 'MERCHANT_API_MISSING');
    try {
      return await Api.call(
        method,
        path.replaceFirst(RegExp(r'^merchant/'), ''),
        body: body,
        query: query,
        base: Config.merchantBase,
        timeout: timeout ?? const Duration(seconds: 30),
      );
    } on ApiError catch (e) {
      // 404 من مسار مش موجود = الدالة لسه مش منشورة. أما NOT_FOUND فمعناها
      // العنصر نفسه مش موجود (صنف اتحذف مثلاً) ومالهاش علاقة بالخدمة.
      if (e.status == 404 && e.code != 'NOT_FOUND') available = false;
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> get(String path,
          {Map<String, String>? query, Duration? timeout}) async =>
      Map<String, dynamic>.from(
          (await _call('GET', path, query: query, timeout: timeout) as Map));

  static Future<Map<String, dynamic>> send(String method, String path,
          {Object? body}) async =>
      Map<String, dynamic>.from(
          (await _call(method, path, body: body) as Map));
}
