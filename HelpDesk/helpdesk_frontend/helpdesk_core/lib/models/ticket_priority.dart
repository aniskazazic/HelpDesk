enum TicketPriority {
  low(1),
  normal(2),
  high(3),
  urgent(4);

  final int value;
  const TicketPriority(this.value);

  static TicketPriority fromValue(int value) {
    return TicketPriority.values.firstWhere(
      (e) => e.value == value,
      orElse: () => TicketPriority.normal,
    );
  }

  String get label {
    switch (this) {
      case TicketPriority.low:
        return 'Low';
      case TicketPriority.normal:
        return 'Normal';
      case TicketPriority.high:
        return 'High';
      case TicketPriority.urgent:
        return 'Urgent';
    }
  }
}