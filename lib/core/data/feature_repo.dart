import 'package:flutter/foundation.dart';

import '../network/api.dart';

/// أساس ريبوهات الشاشات: `ChangeNotifier` + تعامل واحد مع 401.
/// أى 401 معناه الجلسة انتهت، والتطبيق بيرجع لشاشة الدخول من مكان واحد
/// (`Api.onAuthExpired`) بدل ما كل ريبو يمسك الهوك بنفسه.
abstract class FeatureRepo extends ChangeNotifier {
  void failApi(Object e) {
    if (e is ApiError && e.isAuth) Api.onAuthExpired?.call();
  }
}
