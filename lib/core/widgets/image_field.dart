import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../media/image_upload_cubit.dart';
import '../media/image_upload_repo.dart';
import '../media/image_upload_state.dart';
import '../theme/app_colors.dart';
import 'feedback.dart';

/// حقل صورة: بيعرض الصورة وبيخلي التاجر يرفع/يشيل. الرفع نفسه في
/// `ImageUploadCubit`، والويدجت هنا بيعرض بس. نفس مسار لوحة الأدمن.
class ImageField extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ImageUploadCubit(ImageUploadRepo(), kind),
      child: _ImageFieldView(controller: controller, label: label),
    );
  }
}

class _ImageFieldView extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  const _ImageFieldView({required this.controller, required this.label});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImageUploadCubit>();
    return BlocConsumer<ImageUploadCubit, ImageUploadState>(
      listenWhen: (a, b) => b.messageId != a.messageId || b.url != a.url,
      listener: (context, state) {
        if (state.url != null && controller.text != state.url) {
          controller.text = state.url!;
        }
        if (state.message != null) {
          toast(context, state.message!,
              error: !state.message!.startsWith('الصورة اترفعت'));
        }
      },
      builder: (context, state) {
        final url = (state.url ?? controller.text).trim();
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
                  Text(label,
                      style: const TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.w700, color: kInk)),
                  const SizedBox(height: 4),
                  Wrap(spacing: 6, children: [
                    TextButton.icon(
                      onPressed: state.busy ? null : cubit.pick,
                      icon: state.busy
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.photo_camera_outlined, size: 17),
                      label: Text(has ? 'تغيير الصورة' : 'رفع صورة'),
                    ),
                    if (has)
                      TextButton(
                        onPressed: state.busy
                            ? null
                            : () {
                                controller.text = '';
                                cubit.clearUrl();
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
      },
    );
  }
}
