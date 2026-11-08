import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import 'ticket_badge.dart';

class TicketCard extends StatelessWidget {
  static final _dateFormat = DateFormat('dd.MM.yyyy');

  final Ticket ticket;
  final VoidCallback onTap;

  const TicketCard({super.key, required this.ticket, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      ticket.ticketNumber,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TicketBadge(
                    text: ticket.status.label,
                    color: statusColor(ticket.status),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                ticket.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TicketBadge(
                    text: ticket.priority.label,
                    color: priorityColor(ticket.priority),
                  ),
                  _meta(Icons.folder_outlined, ticket.categoryName ?? '-'),
                  _meta(
                    Icons.person_outline,
                    ticket.assignedToName ?? 'Nedodijeljen',
                  ),
                  _meta(
                    Icons.schedule,
                    _dateFormat.format(ticket.createdAt.toLocal()),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.muted),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 150),
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
