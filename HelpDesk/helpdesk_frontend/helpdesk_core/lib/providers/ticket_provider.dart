import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/ticket.dart';
import '../models/ticket_statistics.dart';
import '../requests/ticket_assign_request.dart';
import '../requests/ticket_status_change_request.dart';
import '../services/api_config.dart';
import 'base_provider.dart';

class TicketProvider extends BaseProvider<Ticket> {
  TicketProvider() : super("Ticket");

  @override
  Ticket fromJson(dynamic json) => Ticket.fromJson(json);

  Future<Ticket> assign(int ticketId, TicketAssignRequest request) async {
    final response = await http.put(
      Uri.parse("${ApiConfig.baseUrl}/Ticket/$ticketId/assign"),
      headers: createHeaders(),
      body: jsonEncode(request),
    );
    validateResponse(response);
    return fromJson(jsonDecode(response.body));
  }

  Future<Ticket> changeStatus(
    int ticketId,
    TicketStatusChangeRequest request,
  ) async {
    final response = await http.put(
      Uri.parse("${ApiConfig.baseUrl}/Ticket/$ticketId/status"),
      headers: createHeaders(),
      body: jsonEncode(request),
    );
    validateResponse(response);
    return fromJson(jsonDecode(response.body));
  }

  Future<TicketStatistics> getStatistics() async {
    final response = await http.get(
      Uri.parse("${ApiConfig.baseUrl}/Ticket/statistics"),
      headers: createHeaders(),
    );
    validateResponse(response);
    return TicketStatistics.fromJson(jsonDecode(response.body));
  }
}
