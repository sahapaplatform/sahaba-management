import '../core/data/session.dart';

/// ريبو مستوى التطبيق: الجلسة والمتجر اللي اللوحة كلها بتشتغل عليه.
/// الشاشات والـcubits بيتكلموا مع ده، مش مع `Session` على طول.
class AppRepo {
  AppRepo(this._session);

  final Session _session;

  Session get session => _session;

  bool get signedIn => _session.signedIn;

  Map<String, dynamic>? get store => _session.store;

  String get storeName => '${_session.store?['name'] ?? ''}';

  Future<void> restore() => _session.restore();

  Future<bool> login(String code) => _session.login(code);

  Future<void> logout() => _session.logout();

  Future<void> expire({String? code, String? message}) =>
      _session.expire(code: code, message: message);
}
