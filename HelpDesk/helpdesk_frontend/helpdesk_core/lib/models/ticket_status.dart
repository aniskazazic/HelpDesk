enum TicketStatus {
  open(1),
  inProgress(2),
  resolved(3),
  closed(4);

  final int value;
  const TicketStatus(this.value);

  static TicketStatus fromValue(int value) {
    return TicketStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => TicketStatus.open,
    );
  }

  String get label {
    switch (this) {
      case TicketStatus.open:
        return 'Open';
      case TicketStatus.inProgress:
        return 'In Progress';
      case TicketStatus.resolved:
        return 'Resolved';
      case TicketStatus.closed:
        return 'Closed';
    }
  }

  bool get isClosed => this == TicketStatus.closed;
}