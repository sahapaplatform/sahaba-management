import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// رسائل قصيرة موحدة: توست + تأكيد + فورم.
void toast(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? kDanger : kInk,
      duration: const Duration(seconds: 3),
    ));
}

Future<bool> confirm(BuildContext context, String title,
    {String? body, String ok = 'تأكيد', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('رجوع')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: kDanger) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r == true;
}

/// فورم بسيط: الزرار مايقفلش الشاشة غير لما الحفظ ينجح، عشان المدخلات متضيعش.
Future<void> showFormSheet(
  BuildContext context, {
  required String title,
  required Widget child,
  required Future<bool> Function() onSave,
  String saveLabel = 'حفظ',
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _FormSheet(
        title: title, child: child, onSave: onSave, saveLabel: saveLabel),
  );
}

class _FormSheet extends StatefulWidget {
  final String title;
  final Widget child;
  final Future<bool> Function() onSave;
  final String saveLabel;
  const _FormSheet(
      {required this.title, required this.child, required this.onSave, required this.saveLabel});

  @override
  State<_FormSheet> createState() => _FormSheetState();
}

class _FormSheetState extends State<_FormSheet> {
  bool busy = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(
                    child: Text(widget.title,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                IconButton(
                    onPressed: busy ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close)),
              ]),
              const SizedBox(height: 8),
              // الفورم بيبقى قابل للسحب لو المحتوى طويل (صنف فيه أحجام وإضافات)
              // بدل ما يتقص من تحت على الموبايل.
              Flexible(
                child: SingleChildScrollView(child: widget.child),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        setState(() => busy = true);
                        final ok = await widget.onSave();
                        if (!mounted) return;
                        setState(() => busy = false);
                        if (ok) Navigator.pop(context);
                      },
                child: busy
                    ? const SizedBox(
                        width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(widget.saveLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
