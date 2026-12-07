import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';
import '../domain/blocked_repo.dart';
import '../state/blocked_cubit.dart';
import '../state/blocked_state.dart';

/// المحظورين: أرقام ممنوعة من الطلب من المتجر ده بس.
class BlockedPage extends StatelessWidget {
  const BlockedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BlockedCubit(BlockedRepo.i)..start(),
      child: const _BlockedView(),
    );
  }
}

class _BlockedView extends StatelessWidget {
  const _BlockedView();

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<BlockedCubit>();
    final phone = TextEditingController();
    final note = TextEditingController();
    String? err;
    await showFormSheet(
      context,
      title: 'حظر رقم',
      child: StatefulBuilder(
        builder: (ctx, setSt) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(labelText: 'رقم الموبايل', hintText: '01xxxxxxxxx', errorText: err),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: note,
              decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)'),
            ),
          ],
        ),
      ),
      onSave: () async {
        final p = phone.text.trim();
        if (!RegExp(r'^01[0-9]{9}$').hasMatch(p)) {
          err = 'الرقم لازم يكون ١١ رقم ويبدأ بـ 01';
          return false;
        }
        try {
          await cubit.block(p, note: note.text.trim());
          return true;
        } catch (_) {
          err = 'مقدرناش نحظر الرقم، جرّب تاني';
          return false;
        }
      },
      saveLabel: 'حظر',
    );
  }

  Future<void> _unblock(BuildContext context, Map<String, dynamic> b) async {
    final cubit = context.read<BlockedCubit>();
    final ok = await confirm(context, 'فك الحظر؟',
        body: 'الرقم ${b['phone']} هيرجع يقدر يطلب من متجرك.', ok: 'فك الحظر');
    if (!ok) return;
    try {
      await cubit.unblock('${b['id']}');
      if (context.mounted) toast(context, 'الرقم اتفك حظره');
    } catch (_) {
      if (context.mounted) toast(context, 'مقدرناش نفك الحظر، جرّب تاني', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BlockedCubit>();
    return BlocBuilder<BlockedCubit, BlockedState>(
      builder: (context, state) {
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'المحظورين',
              sub: '${state.numbers.length} رقم محظور من الطلب',
              actions: [
                FilledButton.icon(
                  onPressed: () => _add(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('حظر رقم'),
                ),
              ],
            ),
            if (state.loading && state.numbers.isEmpty)
              const Loader()
            else if (state.error && state.numbers.isEmpty)
              ErrorBox(onRetry: cubit.refresh)
            else if (state.numbers.isEmpty)
              const EmptyState(
                icon: Icons.block_outlined,
                text: 'مفيش أرقام محظورة',
                sub: 'الحظر بيمنع الرقم من الطلب من متجرك بس',
              )
            else
              SectionCard(
                title: 'الأرقام المحظورة',
                icon: Icons.block_outlined,
                child: Column(
                  children: [
                    for (final b in state.numbers)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                                color: kDanger.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(9)),
                            child: const Icon(Icons.phone_disabled_outlined,
                                size: 17, color: kDanger),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${b['phone']}',
                                    textDirection: TextDirection.ltr,
                                    style: const TextStyle(
                                        fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk)),
                                Text(
                                    '${'${b['note'] ?? ''}'.isEmpty ? 'بدون ملاحظة' : b['note']} • ${dateOf('${b['created_at']}')}',
                                    style: const TextStyle(fontSize: 11.5, color: kMuted)),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'فك الحظر',
                            icon: const Icon(Icons.delete_outline, size: 19, color: kMuted),
                            onPressed: () => _unblock(context, b),
                          ),
                        ]),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
