import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// صندوق خطأ بزر «حاول تاني».
class ErrorBox extends StatelessWidget {
  final VoidCallback onRetry;
  final String? text;
  const ErrorBox({super.key, required this.onRetry, this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 38, color: kMuted),
            const SizedBox(height: 8),
            Text(text ?? 'حصل خطأ في الاتصال، جرّب تاني',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, color: kMuted)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('حاول تاني')),
          ],
        ),
      ),
    );
  }
}
