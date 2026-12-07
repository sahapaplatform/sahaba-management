import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// كارت قسم بعنوان — أى مجموعة بيانات فى اللوحة بتترسم جوه واحد منه.
class SectionCard extends StatelessWidget {
  final String title;
  final IconData? icon;
  final String? tip;
  final Widget child;
  final List<Widget> actions;
  const SectionCard({
    super.key,
    required this.title,
    this.icon,
    this.tip,
    required this.child,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              if (icon != null) ...[
                Icon(icon, size: 19, color: kBrand),
                const SizedBox(width: 8),
              ],
              // العنوان بياخد المساحة الفاضية والنص الطويل بيتقصّر بـ(…) بدل
              // ما الصف يفيض على العرض الضيق. على العرض الواسع الشكل زي ما هو.
              Expanded(
                child: Row(children: [
                  Flexible(
                    child: Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
                  ),
                  if (tip != null) ...[
                    const SizedBox(width: 6),
                    InfoTip(tip!),
                  ],
                ]),
              ),
              ...actions,
            ]),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

/// علامة (؟) بشرح مختصر — الشروح الطويلة بتدخل هنا مش تحت الحقول.
class InfoTip extends StatelessWidget {
  final String text;
  const InfoTip(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: text,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 6),
      child: const Icon(Icons.help_outline, size: 15, color: kMuted),
    );
  }
}
