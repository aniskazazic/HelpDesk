import 'package:json_annotation/json_annotation.dart';

part 'ticket_history.g.dart';

@JsonSerializable()
class TicketHistory {
  final int id;
  final int ticketId;
  final int changedById;
  final String? changedByName;
  final String action;
  final String? oldValue;
  final String? newValue;
  final DateTime createdAt;

  TicketHistory({
    required this.id,
    required this.ticketId,
    required this.changedById,
    this.changedByName,
    required this.action,
    this.oldValue,
    this.newValue,
    required this.createdAt,
  });

  factory TicketHistory.fromJson(Map<String, dynamic> json) =>
      _$TicketHistoryFromJson(json);
  Map<String, dynamic> toJson() => _$TicketHistoryToJson(this);
}
