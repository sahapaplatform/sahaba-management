import 'package:equatable/equatable.dart';

/// حالة الهيكل: الشاشة الحالية، رقم الجيل (بيتبني عليه مفتاح الصفحة عشان
/// الشاشة تتبني من أول وجديد لما نرجع لها)، وهل تبويب الإعلانات ظاهر.
class ShellState extends Equatable {
  final int index;
  final int generation;
  final bool adsEnabled;

  const ShellState({this.index = 0, this.generation = 0, this.adsEnabled = false});

  ShellState copyWith({int? index, int? generation, bool? adsEnabled}) => ShellState(
        index: index ?? this.index,
        generation: generation ?? this.generation,
        adsEnabled: adsEnabled ?? this.adsEnabled,
      );

  @override
  List<Object?> get props => [index, generation, adsEnabled];
}
