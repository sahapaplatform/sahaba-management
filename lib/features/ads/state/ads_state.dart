import 'package:equatable/equatable.dart';

/// حالة الإعلانات: البيانات المحمّلة وهل يقدر يطلب إعلان.
class AdsState extends Equatable {
  final Map<String, dynamic>? ads;
  final bool loading;
  final bool error;
  final bool canRequest;

  const AdsState({this.ads, this.loading = false, this.error = false, this.canRequest = true});

  @override
  List<Object?> get props => [ads, loading, error, canRequest];
}
