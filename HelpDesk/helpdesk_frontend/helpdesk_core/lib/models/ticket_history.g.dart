// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ticket_history.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TicketHistory _$TicketHistoryFromJson(Map<String, dynamic> json) =>
    TicketHistory(
      id: (json['id'] as num).toInt(),
      ticketId: (json['ticketId'] as num).toInt(),
      changedById: (json['changedById'] as num).toInt(),
      changedByName: json['changedByName'] as String?,
      action: json['action'] as String,
      oldValue: json['oldValue'] as String?,
      newValue: json['newValue'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$TicketHistoryToJson(TicketHistory instance) =>
    <String, dynamic>{
      'id': instance.id,
      'ticketId': instance.ticketId,
      'changedById': instance.changedById,
      'changedByName': instance.changedByName,
      'action': instance.action,
      'oldValue': instance.oldValue,
      'newValue': instance.newValue,
      'createdAt': instance.createdAt.toIso8601String(),
    };
