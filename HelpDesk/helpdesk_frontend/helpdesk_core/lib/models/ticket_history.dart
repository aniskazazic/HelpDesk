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

/*
  factory TicketHistory.fromJson(Map<String, dynamic> json) {
    return TicketHistory(
      id: json['id'],
      ticketId: json['ticketId'],
      changedById: json['changedById'],
      changedByName: json['changedByName'],
      action: json['action'],
      oldValue: json['oldValue'],
      newValue: json['newValue'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
  */
}