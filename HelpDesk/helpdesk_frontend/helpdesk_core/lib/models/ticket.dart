import 'package:json_annotation/json_annotation.dart';
import 'ticket_status.dart';
import 'ticket_priority.dart';

part 'ticket.g.dart';

TicketStatus _statusFromJson(int value) => TicketStatus.fromValue(value);
int _statusToJson(TicketStatus status) => status.value;

TicketPriority _priorityFromJson(int value) => TicketPriority.fromValue(value);
int _priorityToJson(TicketPriority priority) => priority.value;

@JsonSerializable()
class Ticket {
  final int id;
  final String ticketNumber;
  final String title;
  final String description;

  @JsonKey(fromJson: _statusFromJson, toJson: _statusToJson)
  final TicketStatus status;

  @JsonKey(fromJson: _priorityFromJson, toJson: _priorityToJson)
  final TicketPriority priority;

  final int categoryId;
  final String? categoryName;
  final int createdById;
  final String? createdByName;
  final int? assignedToId;
  final String? assignedToName;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? resolvedAt;
  final DateTime? closedAt;

  Ticket({
    required this.id,
    required this.ticketNumber,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.categoryId,
    this.categoryName,
    required this.createdById,
    this.createdByName,
    this.assignedToId,
    this.assignedToName,
    required this.createdAt,
    this.updatedAt,
    this.resolvedAt,
    this.closedAt,
  });

  factory Ticket.fromJson(Map<String, dynamic> json) => _$TicketFromJson(json);
  Map<String, dynamic> toJson() => _$TicketToJson(this);
}
