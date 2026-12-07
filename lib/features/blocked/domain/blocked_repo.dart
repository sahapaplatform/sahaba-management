import 'package:flutter/foundation.dart';

import '../../../core/data/store_repo.dart';

/// ريبو المحظورين: قراءة الأرقام المحظورة، حظر رقم، ورفع الحظر.
class BlockedRepo {
  BlockedRepo([StoreRepo? store]) : _store = store ?? StoreRepo.i;

  final StoreRepo _store;

  List<Map<String, dynamic>> get numbers => _store.blocked;
  bool get loading => _store.blockedLoading;
  bool get error => _store.blockedError;

  void addListener(VoidCallback listener) => _store.addListener(listener);
  void removeListener(VoidCallback listener) => _store.removeListener(listener);

  Future<void> load() => _store.loadBlocked();
  Future<void> block(String phone, {String? note}) => _store.blockPhone(phone, note: note);
  Future<void> unblock(String id) => _store.unblockPhone(id);
}
