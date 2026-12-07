/// إعدادات الاتصال بالباك اند. كل النداءات بتروح على نفس دالة الـapi
/// اللى تطبيق الاستقبال بيستخدمها، فمفيش سيرفر تانى ولا مفاتيح سرية هنا.
class Config {
  Config._();

  /// عنوان المشروع. بيتغيّر وقت البناء بـ--dart-define لو حبينا نجرّب على
  /// مشروع تجريبى، والافتراضى هو الإنتاج.
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://tarcvpgbkznnpsnyxuth.supabase.co',
  );

  /// عنوان الـEdge Function (نفس عنوان تطبيق الاستقبال بالحرف).
  static const apiBase = '$supabaseUrl/functions/v1/api';

  /// دالة لوحة التاجر المنفصلة (تقارير، مناديب، إعدادات، إعلانات).
  static const merchantBase = '$supabaseUrl/functions/v1/merchant';

  /// منطقة الدالة: بنثبّتها جانب قاعدة البيانات عشان زمن الاستعلام يبقى واحد.
  static const functionRegion = 'eu-west-1';

  /// مهلة مسار الإقلاع: أول بيانات بتيجي من هنا (إعدادات المتجر وحساب المتجر).
  /// 12 ثانية عشان أى شبكة معلّقة تبقى رسالة خطأ سريعة مش شاشة مجمّدة.
  static const bootTimeout = Duration(seconds: 12);

  /// مفاتيح تخزين المتصفح.
  static const tokenKey = 'sahaba.merchant.token';
  static const storeKey = 'sahaba.merchant.store';
}
