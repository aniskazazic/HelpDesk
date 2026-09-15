import 'package:json_annotation/json_annotation.dart';

part 'ticket_attachment.g.dart';

@JsonSerializable()
class TicketAttachment {
  final int id;
  final int ticketId;
  final int uploadedById;
  final String? uploadedByName;
  final String fileName;
  final String storedFileName;
  final String filePath;
  final String contentType;
  final int fileSize;
  final DateTime createdAt;

  TicketAttachment({
    required this.id,
    required this.ticketId,
    required this.uploadedById,
    this.uploadedByName,
    required this.fileName,
    required this.storedFileName,
    required this.filePath,
    required this.contentType,
    required this.fileSize,
    required this.createdAt,
  });

  factory TicketAttachment.fromJson(Map<String, dynamic> json) =>
      _$TicketAttachmentFromJson(json);
  Map<String, dynamic> toJson() => _$TicketAttachmentToJson(this);
}
