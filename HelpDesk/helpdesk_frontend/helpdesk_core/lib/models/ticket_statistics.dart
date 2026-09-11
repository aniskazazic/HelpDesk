class TicketStatistics {
  final int totalTickets;
  final Map<int, int> ticketsByStatus;
  final Map<int, int> ticketsByPriority;

  TicketStatistics({
    required this.totalTickets,
    required this.ticketsByStatus,
    required this.ticketsByPriority,
  });

/*
  factory TicketStatistics.fromJson(Map<String, dynamic> json) {
    return TicketStatistics(
      totalTickets: json['totalTickets'],
      ticketsByStatus: (json['ticketsByStatus'] as Map<String, dynamic>)
          .map((key, value) => MapEntry(int.parse(key), value as int)),
      ticketsByPriority: (json['ticketsByPriority'] as Map<String, dynamic>)
          .map((key, value) => MapEntry(int.parse(key), value as int)),
    );
  }
  */
}