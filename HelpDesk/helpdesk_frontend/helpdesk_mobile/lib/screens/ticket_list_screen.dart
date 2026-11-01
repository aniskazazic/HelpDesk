import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';
import '../../widgets/paged_list_view.dart';
import '../../widgets/ticket_badge.dart';
import 'ticket_detail_screen.dart';

class TicketListScreen extends StatefulWidget {
  final String title;
  const TicketListScreen({super.key, this.title = 'Tiketi'});

  @override
  State<TicketListScreen> createState() => TicketListScreenState();
}

class TicketListScreenState extends State<TicketListScreen> {
  static final _dateFormat = DateFormat('dd.MM.yyyy');

  final _provider = TicketProvider();
  final _listKey = GlobalKey<PagedListViewState<Ticket>>();

  TicketStatus? _statusFilter;
  TicketPriority? _priorityFilter;
  bool _unassignedOnly = false;

  bool get _hasSheetFilters => _priorityFilter != null || _unassignedOnly;

  void refresh() => _listKey.currentState?.refresh();

  Future<PagedResult<Ticket>> _fetch(int page, int pageSize) {
    final filter = <String, dynamic>{'page': page, 'pageSize': pageSize};
    if (_statusFilter != null) filter['status'] = _statusFilter!.value;
    if (_priorityFilter != null) filter['priority'] = _priorityFilter!.value;
    if (_unassignedOnly) filter['unassignedOnly'] = true;
    return _provider.get(filter: filter);
  }

  void _applyFilters() => _listKey.currentState?.refresh();

  Future<void> _openDetail(Ticket ticket) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TicketDetailScreen(ticketId: ticket.id),
      ),
    );
    if (changed == true) _listKey.currentState?.refresh();
  }

  Future<void> _openFilters() async {
    var priority = _priorityFilter;
    var unassigned = _unassignedOnly;

    final applied = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Filteri',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Prioritet',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterChip(
                      label: 'Svi',
                      selected: priority == null,
                      onTap: () => setSheet(() => priority = null),
                    ),
                    ...TicketPriority.values.map(
                      (p) => _FilterChip(
                        label: p.label,
                        selected: priority == p,
                        onTap: () => setSheet(() => priority = p),
                      ),
                    ),
                  ],
                ),
                if (AuthProvider.isAdmin) ...[
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Samo nedodijeljeni'),
                    value: unassigned,
                    activeThumbColor: AppColors.ink,
                    activeTrackColor: AppColors.amber,
                    onChanged: (v) => setSheet(() => unassigned = v),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setSheet(() {
                          priority = null;
                          unassigned = false;
                        }),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.ink,
                          side: const BorderSide(color: AppColors.border),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Poništi'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Primijeni'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (applied == true && mounted) {
      setState(() {
        _priorityFilter = priority;
        _unassignedOnly = unassigned;
      });
      _applyFilters();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Filteri',
            onPressed: _openFilters,
            icon: Badge(
              isLabelVisible: _hasSheetFilters,
              smallSize: 9,
              backgroundColor: AppColors.amber,
              child: const Icon(Icons.tune),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildStatusChips(),
          Expanded(
            child: PagedListView<Ticket>(
              key: _listKey,
              emptyMessage: 'Nema tiketa za odabrane filtere.',
              fetcher: _fetch,
              itemBuilder: (context, ticket) => _buildCard(ticket),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChips() {
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        children: [
          _FilterChip(
            label: 'Svi',
            selected: _statusFilter == null,
            onTap: () {
              setState(() => _statusFilter = null);
              _applyFilters();
            },
          ),
          ...TicketStatus.values.map(
            (s) => Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _FilterChip(
                label: s.label,
                selected: _statusFilter == s,
                onTap: () {
                  setState(() => _statusFilter = s);
                  _applyFilters();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(Ticket ticket) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openDetail(ticket),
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

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      backgroundColor: AppColors.white,
      selectedColor: AppColors.amber.withValues(alpha: 0.25),
      side: BorderSide(color: selected ? AppColors.amber : AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      labelStyle: TextStyle(
        color: selected ? AppColors.ink : AppColors.muted,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 13,
      ),
    );
  }
}
