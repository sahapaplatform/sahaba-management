import '../../../core/data/feature_repo.dart';
import '../../../core/network/merchant_api.dart';

/// ريبو المواعيد: قراءة ساعات المتجر وحفظها — مالك الحالة لوحده.
class HoursRepo extends FeatureRepo {
  HoursRepo._();
  static final HoursRepo i = HoursRepo._();

  List<Map<String, dynamic>> hours = [];
  bool loading = false;
  bool error = false;

  void reset() {
    hours = [];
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
      final j = await MerchantApi.get('merchant/hours');
      hours = ((j['hours'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      error = false;
    } catch (e) {
      failApi(e);
      error = true;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> save(List<Map<String, dynamic>> week) async {
    await MerchantApi.send('PUT', 'merchant/hours', body: {'hours': week});
    hours = week;
    notifyListeners();
  }
}
