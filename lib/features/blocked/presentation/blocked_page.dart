import 'package:material_ui/material_ui.dart';

import '../../../core/data/store_repo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';

/// المحظورين: أرقام ممنوعة من الطلب من المتجر ده بس.
class BlockedPage extends StatefulWidget {
  const BlockedPage({super.key});
  @override
  State<BlockedPage> createState() => _BlockedPageState();
}

class _BlockedPageState extends State<BlockedPage> {
  final repo = StoreRepo.i;

  @override
  void initState() {
    super.initState();
    repo.loadBlocked();
  }

  Future<void> _add() async {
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
          await repo.blockPhone(p, note: note.text.trim());
          return true;
        } catch (_) {
          err = 'مقدرناش نحظر الرقم، جرّب تاني';
          return false;
        }
      },
      saveLabel: 'حظر',
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: repo,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'المحظورين',
              sub: '${repo.blocked.length} رقم محظور من الطلب',
              actions: [
                FilledButton.icon(
                  onPressed: _add,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('حظر رقم'),
                ),
              ],
            ),
            if (repo.blockedLoading && repo.blocked.isEmpty)
              const Loader()
            else if (repo.blockedError && repo.blocked.isEmpty)
              ErrorBox(onRetry: repo.loadBlocked)
            else if (repo.blocked.isEmpty)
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
                    for (final b in repo.blocked)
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
                            onPressed: () async {
                              final ok = await confirm(context, 'فك الحظر؟',
                                  body: 'الرقم ${b['phone']} هيرجع يقدر يطلب من متجرك.',
                                  ok: 'فك الحظر');
                              if (!ok) return;
                              try {
                                await repo.unblockPhone('${b['id']}');
                                if (context.mounted) toast(context, 'الرقم اتفك حظره');
                              } catch (_) {
                                if (context.mounted) {
                                  toast(context, 'مقدرناش نفك الحظر، جرّب تاني', error: true);
                                }
                              }
                            },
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
