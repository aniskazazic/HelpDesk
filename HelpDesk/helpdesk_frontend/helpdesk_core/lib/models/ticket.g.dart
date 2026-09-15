// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ticket.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Ticket _$TicketFromJson(Map<String, dynamic> json) => Ticket(
  id: (json['id'] as num).toInt(),
  ticketNumber: json['ticketNumber'] as String,
  title: json['title'] as String,
  description: json['description'] as String,
  status: _statusFromJson((json['status'] as num).toInt()),
  priority: _priorityFromJson((json['priority'] as num).toInt()),
  categoryId: (json['categoryId'] as num).toInt(),
  categoryName: json['categoryName'] as String?,
  createdById: (json['createdById'] as num).toInt(),
  createdByName: json['createdByName'] as String?,
  assignedToId: (json['assignedToId'] as num?)?.toInt(),
  assignedToName: json['assignedToName'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: json['updatedAt'] == null
      ? null
      : DateTime.parse(json['updatedAt'] as String),
  resolvedAt: json['resolvedAt'] == null
      ? null
      : DateTime.parse(json['resolvedAt'] as String),
  closedAt: json['closedAt'] == null
      ? null
      : DateTime.parse(json['closedAt'] as String),
);

Map<String, dynamic> _$TicketToJson(Ticket instance) => <String, dynamic>{
  'id': instance.id,
  'ticketNumber': instance.ticketNumber,
  'title': instance.title,
  'description': instance.description,
  'status': _statusToJson(instance.status),
  'priority': _priorityToJson(instance.priority),
  'categoryId': instance.categoryId,
  'categoryName': instance.categoryName,
  'createdById': instance.createdById,
  'createdByName': instance.createdByName,
  'assignedToId': instance.assignedToId,
  'assignedToName': instance.assignedToName,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt?.toIso8601String(),
  'resolvedAt': instance.resolvedAt?.toIso8601String(),
  'closedAt': instance.closedAt?.toIso8601String(),
};
