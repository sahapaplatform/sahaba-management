import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// حالة فاضية موحدة.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? sub;
  const EmptyState({super.key, required this.icon, required this.text, this.sub});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: kMuted.withValues(alpha: 0.55)),
            const SizedBox(height: 10),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kInk)),
            if (sub != null) ...[
              const SizedBox(height: 4),
              Text(sub!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, color: kMuted)),
            ],
          ],
        ),
      ),
    );
  }
}
