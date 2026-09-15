import 'package:json_annotation/json_annotation.dart';

part 'ticket_statistics.g.dart';

Map<int, int> _intMapFromJson(Map<String, dynamic> json) =>
    json.map((key, value) => MapEntry(int.parse(key), value as int));

Map<String, int> _intMapToJson(Map<int, int> map) =>
    map.map((key, value) => MapEntry(key.toString(), value));

@JsonSerializable()
class TicketStatistics {
  final int totalTickets;

  @JsonKey(fromJson: _intMapFromJson, toJson: _intMapToJson)
  final Map<int, int> ticketsByStatus;

  @JsonKey(fromJson: _intMapFromJson, toJson: _intMapToJson)
  final Map<int, int> ticketsByPriority;

  TicketStatistics({
    required this.totalTickets,
    required this.ticketsByStatus,
    required this.ticketsByPriority,
  });

  factory TicketStatistics.fromJson(Map<String, dynamic> json) =>
      _$TicketStatisticsFromJson(json);
  Map<String, dynamic> toJson() => _$TicketStatisticsToJson(this);
}
