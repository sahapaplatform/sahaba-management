import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';
import '../../account/domain/account_repo.dart';

/// ريبو الإعلانات: الحملات والطلبات والأسعار — كلها من `merchant/ads`.
class AdsRepo {
  AdsRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  Map<String, dynamic>? get ads => _store.ads;
  bool get loading => _store.adsLoading;
  bool get error => _store.adsError;
  bool get canRequest => AccountRepo.i.canRequestAds;

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> load() => _store.loadAds();
  Future<void> request(Map<String, dynamic> body) => _store.requestAd(body);
}
