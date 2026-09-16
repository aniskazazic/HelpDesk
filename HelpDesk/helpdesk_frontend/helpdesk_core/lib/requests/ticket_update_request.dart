class TicketUpdateRequest {
  final String? title;
  final String? description;
  final int? categoryId;
  final int? priority;

  TicketUpdateRequest({
    this.title,
    this.description,
    this.categoryId,
    this.priority,
  });

  Map<String, dynamic> toJson() => {
    if (title != null) 'title': title,
    if (description != null) 'description': description,
    if (categoryId != null) 'categoryId': categoryId,
    if (priority != null) 'priority': priority,
  };
}
