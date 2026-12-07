import 'package:material_ui/material_ui.dart';

import '../../../core/data/session.dart';
import '../../../core/theme/app_colors.dart';

/// الدخول بكود لوحة التاجر — كود منفصل تمامًا عن كود تطبيق الاستقبال وعن كود
/// التطبيق، والسيرفر بيقبل كود اللوحة بس. وكل بيانات اللوحة بعد كده بتاعة
/// المتجر صاحب الكود.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _code = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_code.text.trim().isEmpty) return;
    await Session.i.login(_code.text);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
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
                    Center(child: Image.asset('assets/images/logo.png', height: 74)),
                    const SizedBox(height: 18),
                    const Text('لوحة التاجر',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
                    const SizedBox(height: 4),
                    const Text('ادخل كود لوحة التاجر عشان تشوف طلباتك ومنيوك وتقاريرك',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: kMuted, height: 1.6)),
                    const SizedBox(height: 22),
                    TextField(
                      controller: _code,
                      obscureText: _obscure,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontSize: 17, letterSpacing: 2),
                      decoration: InputDecoration(
                        labelText: 'كود لوحة التاجر',
                        hintText: '••••••••••••',
                        errorText: Session.i.error,
                        suffixIcon: IconButton(
                          icon: Icon(
                              _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              size: 20),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: Session.i.busy ? null : _submit,
                      child: Session.i.busy
                          ? const SizedBox(
                              width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('دخول'),
                    ),
                    const SizedBox(height: 12),
                    const Text('كود لوحة التاجر منفصل عن كود تطبيق الاستقبال. لو مش معاك، كلّم الدعم.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.5, color: kMuted)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
