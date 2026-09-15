// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ticket_statistics.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TicketStatistics _$TicketStatisticsFromJson(Map<String, dynamic> json) =>
    TicketStatistics(
      totalTickets: (json['totalTickets'] as num).toInt(),
      ticketsByStatus: _intMapFromJson(
        json['ticketsByStatus'] as Map<String, dynamic>,
      ),
      ticketsByPriority: _intMapFromJson(
        json['ticketsByPriority'] as Map<String, dynamic>,
      ),
    );

Map<String, dynamic> _$TicketStatisticsToJson(TicketStatistics instance) =>
    <String, dynamic>{
      'totalTickets': instance.totalTickets,
      'ticketsByStatus': _intMapToJson(instance.ticketsByStatus),
      'ticketsByPriority': _intMapToJson(instance.ticketsByPriority),
    };
