import 'package:equatable/equatable.dart';

/// حالة التقارير: الفترة المختارة والبيانات اللي وصلت.
class ReportsState extends Equatable {
  final String range;
  final Map<String, dynamic>? report;
  final bool loading;
  final bool error;

  const ReportsState({
    this.range = 'week',
    this.report,
    this.loading = false,
    this.error = false,
  });

  @override
  List<Object?> get props => [range, report, loading, error];
}
