import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/feedback.dart';
import '../domain/hours_repo.dart';
import '../state/hours_cubit.dart';
import '../state/hours_state.dart';

/// المواعيد: لكل يوم مفتوح/مقفول + وقت الفتح والقفل. الحفظ مرة واحدة لكل الأسبوع.
class HoursPage extends StatelessWidget {
  const HoursPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HoursCubit(HoursRepo.i)..start(),
      child: const _HoursView(),
    );
  }
}

class _HoursView extends StatelessWidget {
  const _HoursView();

  Future<void> _pick(BuildContext context, int i, bool open) async {
    final cubit = context.read<HoursCubit>();
    final cur = '${cubit.state.draft[i][open ? 'opens_at' : 'closes_at']}';
    final parts = cur.split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 10,
        minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
      ),
    );
    if (t == null) return;
    cubit.setTime(i,
        open: open,
        hhmm:
            '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
  }

  Future<void> _save(BuildContext context) async {
    final cubit = context.read<HoursCubit>();
    final ok = await cubit.save();
    if (!context.mounted) return;
    toast(context, ok ? 'المواعيد اتحفظت' : 'مقدرناش نحفظ المواعيد، جرّب تاني', error: !ok);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HoursCubit>();
    return BlocBuilder<HoursCubit, HoursState>(
      builder: (context, state) {
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            PageHeader(
              title: 'المواعيد',
              sub: 'ساعات العمل اللى العميل بيشوفها',
              actions: [
                if (state.dirty)
                  FilledButton(
                    onPressed: state.saving ? null : () => _save(context),
                    child: state.saving
                        ? const SizedBox(
                            width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('حفظ التغييرات'),
                  ),
              ],
            ),
            if (state.loading && state.loadedCount == 0)
              const Loader()
            else if (state.error && state.loadedCount == 0)
              ErrorBox(onRetry: cubit.refresh)
            else
              SectionCard(
                title: 'الأسبوع',
                icon: Icons.schedule_outlined,
                child: Column(
                  children: [
                    for (var i = 0; i < 7; i++) _dayRow(context, state, i),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'اليوم المقفول مش هيستقبل طلبات، والعميل هيشوف «مغلق». المواعيد بتتحفظ للمتجر كله.',
                style: TextStyle(fontSize: 12, color: kMuted, height: 1.7),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _dayRow(BuildContext context, HoursState state, int i) {
    final cubit = context.read<HoursCubit>();
    final d = state.draft[i];
    final closed = d['is_closed'] == true;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 74,
            child: Text(S.dayNames[i],
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: kInk)),
          ),
          Switch(
            value: !closed,
            onChanged: (v) => cubit.setClosed(i, !v),
          ),
          const SizedBox(width: 4),
          if (closed)
            const Expanded(
              child: Text('مقفول',
                  style: TextStyle(fontSize: 12.5, color: kMuted, fontWeight: FontWeight.w600)),
            )
          else ...[
            Expanded(
              child: _timeButton('من', '${d['opens_at']}', () => _pick(context, i, true)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _timeButton('لـ', '${d['closes_at']}', () => _pick(context, i, false)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _timeButton(String label, String value, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: kSurfaceSoft,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: kLine),
        ),
        // الأرقام اللاتينية في الوقت (2:30 م) أعرض من الهندية، فعلى 390px
        // الـRow كان بيفيض 2px والوقت بيتقطع. الوقت بيتصغّر لوحده لو المساحة
        // ضاقت، وعلى العرض الواسع بيرسم زي ما هو بالظبط.
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('$label ',
                style: const TextStyle(fontSize: 11.5, color: kMuted)),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Text(clock(value),
                    maxLines: 1,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: kInk)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
