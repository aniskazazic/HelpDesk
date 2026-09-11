class TicketComment {
  final int id;
  final int ticketId;
  final int userId;
  final String? userName;
  final String content;
  final DateTime createdAt;
  final DateTime? updatedAt;

  TicketComment({
    required this.id,
    required this.ticketId,
    required this.userId,
    this.userName,
    required this.content,
    required this.createdAt,
    this.updatedAt,
  });


/*
  factory TicketComment.fromJson(Map<String, dynamic> json) {
    return TicketComment(
      id: json['id'],
      ticketId: json['ticketId'],
      userId: json['userId'],
      userName: json['userName'],
      content: json['content'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'content': content,
      };
      */
}