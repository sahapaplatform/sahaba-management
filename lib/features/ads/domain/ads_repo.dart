import '../../../core/data/feature_repo.dart';
import '../../../core/network/merchant_api.dart';
import '../../account/domain/account_repo.dart';

/// ريبو الإعلانات: الحملات والطلبات والأسعار — كلها من `merchant/ads`.
/// مالك الحالة لوحده، وبوابة الطلب بتيجي من `AccountRepo`.
class AdsRepo extends FeatureRepo {
  AdsRepo._();
  static final AdsRepo i = AdsRepo._();

  Map<String, dynamic>? ads;
  bool loading = false;
  bool error = false;

  void reset() {
    ads = null;
    loading = false;
    error = false;
    notifyListeners();
  }

  bool get canRequest => AccountRepo.i.canRequestAds;


  Future<void> load({bool quiet = false}) async {
    if (!quiet) {
      loading = true;
      error = false;
      notifyListeners();
    }
    try {
      ads = await MerchantApi.get('merchant/ads');
      error = false;
    } catch (e) {
      failApi(e);
      error = true;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> request(Map<String, dynamic> body) async {
    await MerchantApi.send('POST', 'merchant/ads/request', body: body);
    await load(quiet: true);
  }
}
