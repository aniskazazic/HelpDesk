import 'package:json_annotation/json_annotation.dart';

part 'ticket_comment.g.dart';

@JsonSerializable()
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

  factory TicketComment.fromJson(Map<String, dynamic> json) =>
      _$TicketCommentFromJson(json);
  Map<String, dynamic> toJson() => _$TicketCommentToJson(this);
}
