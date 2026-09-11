import 'ticket_status.dart';
import 'ticket_priority.dart';

class Ticket {
  final int id;
  final String ticketNumber;
  final String title;
  final String description;
  final TicketStatus status;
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

/*
  factory Ticket.fromJson(Map<String, dynamic> json) {
    return Ticket(
      id: json['id'],
      ticketNumber: json['ticketNumber'],
      title: json['title'],
      description: json['description'],
      status: TicketStatus.fromValue(json['status']),
      priority: TicketPriority.fromValue(json['priority']),
      categoryId: json['categoryId'],
      categoryName: json['categoryName'],
      createdById: json['createdById'],
      createdByName: json['createdByName'],
      assignedToId: json['assignedToId'],
      assignedToName: json['assignedToName'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
      resolvedAt: json['resolvedAt'] != null ? DateTime.parse(json['resolvedAt']) : null,
      closedAt: json['closedAt'] != null ? DateTime.parse(json['closedAt']) : null,
    );
  }
  */
}