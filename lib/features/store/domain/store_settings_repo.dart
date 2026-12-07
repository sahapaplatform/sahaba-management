import '../../../core/config/config.dart';
import '../../../core/data/feature_repo.dart';
import '../../../core/network/merchant_api.dart';
import '../../account/domain/account_repo.dart';

/// ريبو إعدادات المتجر: بيانات المتجر وتعبئة الخانات الناقصة — مالك الحالة لوحده.
/// رقم الدعم جوه `AccountRepo`، فبنمرر تغييراته للمستمعين هنا.
class StoreSettingsRepo extends FeatureRepo {
  StoreSettingsRepo._() {
    AccountRepo.i.addListener(notifyListeners);
  }

  static final StoreSettingsRepo i = StoreSettingsRepo._();

  Map<String, dynamic>? info;
  bool loading = false;
  bool error = false;

  String? get supportPhone => AccountRepo.i.supportWhatsApp;

  void reset() {
    info = null;
    loading = false;
    error = false;
    notifyListeners();
  }

  Future<void> load({bool quiet = false}) async {
    if (!quiet) {
      loading = true;
      error = false;
      notifyListeners();
    }
    try {
      final j = await MerchantApi.get('merchant/store', timeout: Config.bootTimeout);
      info = Map<String, dynamic>.from((j['store'] as Map?) ?? {});
      error = false;
    } catch (e) {
      failApi(e);
      error = true;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// تعبئة خانة فاضية بس (اسم/تليفون/عنوان). أى خانة مليانة السيرفر بيرفض
  /// تعديلها، فالشاشة مابتبعتش غير الناقص.
  Future<void> fillFields(Map<String, String> patch) async {
    final j = await MerchantApi.send('PATCH', 'merchant/store', body: patch);
    info = Map<String, dynamic>.from((j['store'] as Map?) ?? {});
    notifyListeners();
  }

  /// رقم الدعم جوه شاشة الحساب؛ بنجيبه هنا كمان عشان زرار الواتساب.
  Future<void> loadAccount() => AccountRepo.i.load(quiet: true);
}
