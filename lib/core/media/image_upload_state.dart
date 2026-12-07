import 'package:equatable/equatable.dart';

/// حالة رفع الصورة. `messageId` بيتغيّر مع كل رسالة عشان الشاشة تعرض
/// الرسالة مرة واحدة بس (نفس فكرة الـevent).
class ImageUploadState extends Equatable {
  final bool busy;
  final String? url;
  final String? message;
  final int messageId;

  const ImageUploadState({
    this.busy = false,
    this.url,
    this.message,
    this.messageId = 0,
  });

  ImageUploadState copyWith({
    bool? busy,
    String? url,
    bool clearUrl = false,
    String? message,
    bool clearMessage = false,
    int? messageId,
  }) =>
      ImageUploadState(
        busy: busy ?? this.busy,
        url: clearUrl ? null : (url ?? this.url),
        message: clearMessage ? null : (message ?? this.message),
        messageId: messageId ?? this.messageId,
      );

  @override
  List<Object?> get props => [busy, url, message, messageId];
}
