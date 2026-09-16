class TicketInsertRequest {
  final String title;
  final String description;
  final int categoryId;
  final int priority; // koristi TicketPriority.value (1-4)

  TicketInsertRequest({
    required this.title,
    required this.description,
    required this.categoryId,
    required this.priority,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'categoryId': categoryId,
    'priority': priority,
  };
}
