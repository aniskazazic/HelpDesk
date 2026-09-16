class TicketAssignRequest {
  final int? assignedToId;

  TicketAssignRequest({this.assignedToId});

  Map<String, dynamic> toJson() => {'assignedToId': assignedToId};
}
