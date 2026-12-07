import '../../../core/data/feature_repo.dart';
import '../../../core/network/merchant_api.dart';

/// ريبو المحظورين: قراءة الأرقام المحظورة، حظر رقم، ورفع الحظر — مالك الحالة لوحده.
class BlockedRepo extends FeatureRepo {
  BlockedRepo._();
  static final BlockedRepo i = BlockedRepo._();

  List<Map<String, dynamic>> numbers = [];
  bool loading = false;
  bool error = false;

  void reset() {
    numbers = [];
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
      final j = await MerchantApi.get('merchant/blocked-phones');
      numbers = ((j['items'] as List?) ?? [])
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

  Future<void> block(String phone, {String? note}) async {
    await MerchantApi.send('POST', 'merchant/blocked-phones',
        body: {'phone': phone, if (note != null && note.isNotEmpty) 'note': note});
    await load(quiet: true);
  }

  Future<void> unblock(String id) async {
    await MerchantApi.send('DELETE', 'merchant/blocked-phones/$id');
    numbers = numbers.where((e) => '${e['id']}' != id).toList();
    notifyListeners();
  }
}
