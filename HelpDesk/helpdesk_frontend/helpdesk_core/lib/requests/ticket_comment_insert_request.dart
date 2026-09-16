class TicketCommentInsertRequest {
  final int ticketId;
  final String content;

  TicketCommentInsertRequest({required this.ticketId, required this.content});

  Map<String, dynamic> toJson() => {'ticketId': ticketId, 'content': content};
}
