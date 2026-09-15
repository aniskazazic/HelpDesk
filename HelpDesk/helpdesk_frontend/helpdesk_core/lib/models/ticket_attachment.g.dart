// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ticket_attachment.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TicketAttachment _$TicketAttachmentFromJson(Map<String, dynamic> json) =>
    TicketAttachment(
      id: (json['id'] as num).toInt(),
      ticketId: (json['ticketId'] as num).toInt(),
      uploadedById: (json['uploadedById'] as num).toInt(),
      uploadedByName: json['uploadedByName'] as String?,
      fileName: json['fileName'] as String,
      storedFileName: json['storedFileName'] as String,
      filePath: json['filePath'] as String,
      contentType: json['contentType'] as String,
      fileSize: (json['fileSize'] as num).toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$TicketAttachmentToJson(TicketAttachment instance) =>
    <String, dynamic>{
      'id': instance.id,
      'ticketId': instance.ticketId,
      'uploadedById': instance.uploadedById,
      'uploadedByName': instance.uploadedByName,
      'fileName': instance.fileName,
      'storedFileName': instance.storedFileName,
      'filePath': instance.filePath,
      'contentType': instance.contentType,
      'fileSize': instance.fileSize,
      'createdAt': instance.createdAt.toIso8601String(),
    };
