class TicketStatusChangeRequest {
  final int status; // koristi TicketStatus.value (1-4)

  TicketStatusChangeRequest({required this.status});

  Map<String, dynamic> toJson() => {'status': status};
}
