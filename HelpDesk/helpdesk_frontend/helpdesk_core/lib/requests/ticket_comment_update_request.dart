class TicketCommentUpdateRequest {
  final String content;

  TicketCommentUpdateRequest({required this.content});

  Map<String, dynamic> toJson() => {'content': content};
}
