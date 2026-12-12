import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart' hide GlobalMaterialLocalizations;
import 'package:material_ui/material_ui.dart';

import '../features/auth/presentation/login_page.dart';
import '../features/shell/presentation/shell.dart';
import 'app_cubit.dart';
import 'app_repo.dart';
import 'theme.dart';

/// الجذر: بيبدّل بين شاشة الدخول واللوحة حسب حالة `AppCubit`،
/// والـ`AppRepo` هو اللي بيكلم الجلسة.
class MerchantApp extends StatelessWidget {
  const MerchantApp({super.key, required this.repo});

  final AppRepo repo;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<AppRepo>(
      create: (_) => repo,
      child: BlocProvider(
        create: (ctx) => AppCubit(ctx.read<AppRepo>()),
        child: BlocBuilder<AppCubit, AppState>(
        builder: (context, state) {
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
            home: state.status == AppStatus.signedIn
                ? Shell(storeName: state.storeName)
                : const LoginPage(),
          );
          },
        ),
      ),
    );
  }
}
