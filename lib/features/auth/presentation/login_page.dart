import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_repo.dart';
import '../../../core/theme/app_colors.dart';
import '../state/login_cubit.dart';
import '../state/login_state.dart';

/// الدخول بكود لوحة التاجر — كود منفصل عن كود تطبيق الاستقبال، والسيرفر بيقبل
/// كود اللوحة بس. وكل بيانات اللوحة بعد كده بتاعة المتجر صاحب الكود.
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LoginCubit(context.read<AppRepo>()),
      child: const _LoginForm(),
    );
  }
}

class _LoginForm extends StatefulWidget {
  const _LoginForm();

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LoginCubit>();
    return BlocBuilder<LoginCubit, LoginState>(
      builder: (context, state) {
        return Scaffold(
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Image.asset(
                            'assets/images/logo.png',
                            height: 74,
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'لوحة التاجر',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: kInk,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'ادخل كود لوحة التاجر عشان تشوف طلباتك ومنيوك وتقاريرك',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: kMuted,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 22),
                        if (state.notice != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: kWarn.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: kWarn.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  size: 18,
                                  color: kWarn,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    state.notice!,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: kInk,
                                      height: 1.6,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        TextField(
                          controller: _code,
                          obscureText: state.obscure,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            fontSize: 17,
                            letterSpacing: 2,
                          ),
                          decoration: InputDecoration(
                            labelText: 'كود لوحة التاجر',
                            hintText: '••••••••••••',
                            errorText: state.error,
                            suffixIcon: IconButton(
                              icon: Icon(
                                state.obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                              ),
                              onPressed: cubit.toggleObscure,
                            ),
                          ),
                          onChanged: (_) => cubit.clearError(),
                          onSubmitted: (_) => cubit.submit(_code.text),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: state.busy
                              ? null
                              : () => cubit.submit(_code.text),
                          child: state.busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('دخول'),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'كود لوحة التاجر منفصل عن كود تطبيق الاستقبال. لو مش معاك، كلّم الدعم.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11.5, color: kMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
