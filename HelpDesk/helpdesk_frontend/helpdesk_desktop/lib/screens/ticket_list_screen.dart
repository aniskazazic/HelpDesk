import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:helpdesk_desktop/widgets/ticket_badge.dart';
import '../../theme/app_theme.dart';
import '../../widgets/paged_list_view.dart';
import 'ticket_detail_screen.dart';

class TicketListScreen extends StatefulWidget {
  const TicketListScreen({super.key});

  @override
  State<TicketListScreen> createState() => _TicketListScreenState();
}

class _TicketListScreenState extends State<TicketListScreen> {
  final _provider = TicketProvider();
  final _listKey = GlobalKey<PagedListViewState<Ticket>>();

  TicketStatus? _statusFilter;
  TicketPriority? _priorityFilter;
  bool _unassignedOnly = false;

  int? _openTicketId; // != null → prikazujemo detalje umjesto liste

  Future<PagedResult<Ticket>> _fetch(int page, int pageSize) {
    final filter = <String, dynamic>{'page': page, 'pageSize': pageSize};
    if (_statusFilter != null) filter['status'] = _statusFilter!.value;
    if (_priorityFilter != null) filter['priority'] = _priorityFilter!.value;
    if (_unassignedOnly) filter['unassignedOnly'] = true;
    return _provider.get(filter: filter);
  }

  void _applyFilters() => _listKey.currentState?.refresh();

  void _openDetail(Ticket ticket) => setState(() => _openTicketId = ticket.id);

  void _closeDetail({required bool didChange}) {
    setState(() => _openTicketId = null);
    if (didChange) _listKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (_openTicketId != null) {
      return TicketDetailScreen(
        ticketId: _openTicketId!,
        onClose: _closeDetail,
      );
    }
    return _buildList();
  }

  Widget _buildList() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tiketi',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          _buildFilterBar(),
          const SizedBox(height: 16),
          Expanded(
            child: PagedListView<Ticket>(
              key: _listKey,
              emptyMessage: 'Nema tiketa za odabrane filtere.',
              fetcher: _fetch,
              itemBuilder: (context, ticket) => _buildTile(ticket),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DropdownButton<TicketStatus?>(
          value: _statusFilter,
          hint: const Text('Status'),
          items: [
            const DropdownMenuItem(value: null, child: Text('Svi statusi')),
            ...TicketStatus.values.map(
              (s) => DropdownMenuItem(value: s, child: Text(s.label)),
            ),
          ],
          onChanged: (v) {
            setState(() => _statusFilter = v);
            _applyFilters();
          },
        ),
        DropdownButton<TicketPriority?>(
          value: _priorityFilter,
          hint: const Text('Prioritet'),
          items: [
            const DropdownMenuItem(value: null, child: Text('Svi prioriteti')),
            ...TicketPriority.values.map(
              (p) => DropdownMenuItem(value: p, child: Text(p.label)),
            ),
          ],
          onChanged: (v) {
            setState(() => _priorityFilter = v);
            _applyFilters();
          },
        ),
        if (AuthProvider.isAdmin)
          FilterChip(
            label: const Text('Samo nedodijeljeni'),
            selected: _unassignedOnly,
            onSelected: (v) {
              setState(() => _unassignedOnly = v);
              _applyFilters();
            },
          ),
      ],
    );
  }

  Widget _buildTile(Ticket ticket) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      onTap: () => _openDetail(ticket),
      title: Text(
        '${ticket.ticketNumber} — ${ticket.title}',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        'Kategorija: ${ticket.categoryName ?? "-"} · Dodijeljen: ${ticket.assignedToName ?? "Niko"}',
        style: TextStyle(color: AppColors.muted, fontSize: 13),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TicketBadge(
            text: ticket.priority.label,
            color: priorityColor(ticket.priority),
          ),
          const SizedBox(width: 8),
          TicketBadge(
            text: ticket.status.label,
            color: statusColor(ticket.status),
          ),
        ],
      ),
    );
  }
}
