import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart' hide GlobalMaterialLocalizations;

import '../core/data/session.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/shell/presentation/shell.dart';
import 'theme.dart';

/// الجذر: بيبدّل بين شاشة الدخول واللوحة حسب الجلسة.
class MerchantApp extends StatelessWidget {
  const MerchantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Session.i,
      builder: (context, _) {
        final signedIn = Session.i.signedIn;
        return MaterialApp(
          title: 'سحابة | لوحة التاجر',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          scrollBehavior: const AppScrollBehavior(),
          locale: const Locale('ar', 'EG'),
          supportedLocales: const [Locale('ar', 'EG')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: signedIn
              ? Shell(storeName: '${Session.i.store?['name'] ?? ''}')
              : const LoginPage(),
        );
      },
    );
  }
}
