import '../models/ticket_comment.dart';
import 'base_provider.dart';

class TicketCommentProvider extends BaseProvider<TicketComment> {
  TicketCommentProvider() : super("TicketComment");

  @override
  TicketComment fromJson(dynamic json) => TicketComment.fromJson(json);

  Future<List<TicketComment>> getByTicketId(int ticketId) async {
    final result = await get(filter: {'ticketId': ticketId});
    return result.items;
  }
}
