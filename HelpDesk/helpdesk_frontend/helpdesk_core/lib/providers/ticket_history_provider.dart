import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/ticket_history.dart';
import 'base_provider.dart';

class TicketHistoryProvider extends BaseProvider<TicketHistory> {
  TicketHistoryProvider() : super("TicketHistory");

  @override
  TicketHistory fromJson(dynamic json) => TicketHistory.fromJson(json);

  Future<List<TicketHistory>> getByTicketId(int ticketId) async {
    final response = await http.get(
      Uri.parse("$baseUrl/TicketHistory/ticket/$ticketId"),
      headers: createHeaders(),
    );
    validateResponse(response);
    final data = jsonDecode(response.body) as List;
    return data.map((e) => fromJson(e)).toList();
  }
}
