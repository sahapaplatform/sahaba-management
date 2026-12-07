import '../../../core/config/config.dart';
import '../../../core/data/feature_repo.dart';
import '../../../core/network/merchant_api.dart';

/// حساب المتجر: الاشتراك والمستحقات ورقم الدعم — من `merchant/account`.
/// مالك الحالة لوحده، وكل الشاشات اللي محتاجة رقم منه بتقرا من هنا.
class AccountRepo extends FeatureRepo {
  AccountRepo._();
  static final AccountRepo i = AccountRepo._();

  Map<String, dynamic>? account;
  bool loading = false;

  void reset() {
    account = null;
    loading = false;
    notifyListeners();
  }

  bool get expired => account?['expired'] == true;
  bool get due => account?['due'] == true;
  bool get blocked => expired || due;
  bool get canRequestAds => account?['can_request_ads'] != false;

  String? get supportWhatsApp {
    final v = '${account?['support_whatsapp'] ?? ''}'.replaceAll(RegExp(r'[^0-9]'), '');
    return v.isEmpty ? null : v;
  }

  /// قراءة بس، ولو النداء فشل الشاشات بتفضل شغالة.
  Future<void> load({bool quiet = false}) async {
    if (!quiet) {
      loading = true;
      notifyListeners();
    }
    try {
      account = await MerchantApi.get('merchant/account', timeout: Config.bootTimeout);
    } catch (_) {
      // مش حاجز: الشاشة بتشتغل من غير الشريط.
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
