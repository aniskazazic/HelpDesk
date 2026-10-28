import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../theme/app_theme.dart';

Color statusColor(TicketStatus s) {
  switch (s) {
    case TicketStatus.open:
      return const Color(0xFF3B6FD6);
    case TicketStatus.inProgress:
      return AppColors.amber;
    case TicketStatus.resolved:
      return const Color(0xFF2E9E6B);
    case TicketStatus.closed:
      return AppColors.muted;
  }
}

Color priorityColor(TicketPriority p) {
  switch (p) {
    case TicketPriority.low:
      return const Color(0xFF7FA88A);
    case TicketPriority.normal:
      return const Color(0xFF6B7A99);
    case TicketPriority.high:
      return const Color(0xFFE07B39);
    case TicketPriority.urgent:
      return const Color(0xFFD64545);
  }
}

class TicketBadge extends StatelessWidget {
  final String text;
  final Color color;
  const TicketBadge({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
