import 'package:material_ui/material_ui.dart';

import '../data/store_repo.dart';
import '../theme/app_colors.dart';
import '../utils/image_pick.dart';
import 'feedback.dart';

/// حقل صورة: بيختار صورة من الجهاز، بيضغطها، بيرفعها، وبيحط رابطها فى
/// الـcontroller. نفس مسار لوحة الأدمن بالحرف.
class ImageField extends StatefulWidget {
  final TextEditingController controller;
  final String kind; // items | categories
  final String label;
  const ImageField({
    super.key,
    required this.controller,
    required this.kind,
    this.label = 'صورة الصنف',
  });

  @override
  State<ImageField> createState() => _ImageFieldState();
}

class _ImageFieldState extends State<ImageField> {
  bool _busy = false;

  Future<void> _pick() async {
    final raw = await pickImageBytes();
    if (raw == null) return;
    if (raw.length > 20 * 1024 * 1024) {
      if (mounted) toast(context, 'الصورة كبيرة أوى، اختار صورة أصغر', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final prepared = await prepareImage(raw);
      if (prepared == null) {
        if (mounted) toast(context, 'الملف ده مش صورة', error: true);
        return;
      }
      final url = await StoreRepo.i.uploadImage(widget.kind, prepared.ext, prepared.bytes);
      widget.controller.text = url;
      if (mounted) {
        setState(() {});
        toast(context, 'الصورة اترفعت (${prepared.summary})');
      }
    } catch (_) {
      if (mounted) toast(context, 'مقدرناش نرفع الصورة، جرّب تانى', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.controller.text.trim();
    final has = url.startsWith('http');
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 64,
            height: 64,
            color: kBrandTint,
            child: has
                ? Image.network(url, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.image_outlined, color: kMuted))
                : const Icon(Icons.image_outlined, color: kMuted),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.label,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
              const SizedBox(height: 4),
              Wrap(spacing: 6, children: [
                TextButton.icon(
                  onPressed: _busy ? null : _pick,
                  icon: _busy
                      ? const SizedBox(
                          width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.photo_camera_outlined, size: 17),
                  label: Text(has ? 'تغيير الصورة' : 'رفع صورة'),
                ),
                if (has)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () {
                            widget.controller.text = '';
                            setState(() {});
                          },
                    style: TextButton.styleFrom(foregroundColor: kDanger),
                    child: const Text('شيل الصورة', style: TextStyle(fontSize: 12.5)),
                  ),
              ]),
            ],
          ),
        ),
      ]),
    );
  }
}
