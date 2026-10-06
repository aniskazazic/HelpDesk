import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:helpdesk_desktop/widgets/ticket_badge.dart';
import '../../theme/app_theme.dart';
import 'ticket_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _provider = TicketProvider();

  bool _isLoading = true;
  String? _errorMessage;
  int? _openTicketId;

  // Admin
  TicketStatistics? _stats;

  // Agent
  int _myActiveCount = 0;
  int _myResolvedCount = 0;

  // Admin
  int _unassignedCount = 0;

  // Svi
  List<Ticket> _recent = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      if (AuthProvider.isAdmin) {
        await _loadAdmin();
      } else {
        // Desktop aplikaciju koriste samo Admin i Agent, pa je ovo
        // podrazumijevana grana za sve ostale prijavljene korisnike.
        await _loadAgent();
      }
    } on ApiClientException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadAdmin() async {
    final stats = await _provider.getStatistics();
    final unassigned = await _provider.get(
      filter: {'unassignedOnly': true, 'pageSize': 1},
    );
    final recent = await _provider.get(
      filter: {'pageSize': 5, 'sortBy': 'CreatedAt desc'},
    );

    if (!mounted) return;
    setState(() {
      _stats = stats;
      _unassignedCount = unassigned.totalCount ?? 0;
      _recent = recent.items;
    });
  }

  Future<void> _loadAgent() async {
    final myId = AuthProvider.currentUserId;

    final results = await Future.wait([
      _provider.get(
        filter: {
          'assignedToId': myId,
          'status': TicketStatus.open.value,
          'pageSize': 1,
        },
      ),
      _provider.get(
        filter: {
          'assignedToId': myId,
          'status': TicketStatus.inProgress.value,
          'pageSize': 1,
        },
      ),
      _provider.get(
        filter: {
          'assignedToId': myId,
          'status': TicketStatus.resolved.value,
          'pageSize': 1,
        },
      ),
    ]);
    final recent = await _provider.get(
      filter: {'assignedToId': myId, 'pageSize': 5, 'sortBy': 'CreatedAt desc'},
    );

    if (!mounted) return;
    setState(() {
      _myActiveCount =
          (results[0].totalCount ?? 0) + (results[1].totalCount ?? 0);
      _myResolvedCount = results[2].totalCount ?? 0;
      _recent = recent.items;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_openTicketId != null) {
      return TicketDetailScreen(
        ticketId: _openTicketId!,
        onClose: ({required didChange}) {
          setState(() => _openTicketId = null);
          if (didChange) _load();
        },
      );
    }

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          Expanded(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1500),
                child: _buildBody(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dashboard',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              'Dobrodošli, ${AuthProvider.currentUserFirstName ?? ''}',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ],
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _isLoading ? null : _load,
          tooltip: 'Osvježi',
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.only(top: 64),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 64),
        child: Center(
          child: Text(
            _errorMessage!,
            style: const TextStyle(color: Color(0xFFD64545)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (AuthProvider.isAdmin) _buildAdminCards() else _buildAgentCards(),
        const SizedBox(height: 24),
        _buildRecentSection(),
      ],
    );
  }

  // --- Kartice po ulozi ---

  Widget _buildAdminCards() {
    final stats = _stats;
    final byStatus = stats?.ticketsByStatus ?? {};

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _StatCard(
          icon: Icons.confirmation_number_outlined,
          label: 'Ukupno tiketa',
          count: stats?.totalTickets ?? 0,
          color: AppColors.amber,
        ),
        for (final s in TicketStatus.values)
          _StatCard(
            icon: Icons.circle,
            label: s.label,
            count: byStatus[s.value] ?? 0,
            color: statusColor(s),
          ),
        _StatCard(
          icon: Icons.person_off_outlined,
          label: 'Nedodijeljeni tiketi',
          count: _unassignedCount,
          color: const Color(0xFFD64545),
        ),
      ],
    );
  }

  Widget _buildAgentCards() {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _StatCard(
          icon: Icons.assignment_ind_outlined,
          label: 'Dodijeljeno meni (aktivno)',
          count: _myActiveCount,
          color: const Color(0xFF3B6FD6),
        ),
        _StatCard(
          icon: Icons.check_circle_outline,
          label: 'Moji riješeni tiketi',
          count: _myResolvedCount,
          color: statusColor(TicketStatus.resolved),
        ),
      ],
    );
  }

  // --- Posljednji tiketi ---

  Widget _buildRecentSection() {
    final title = AuthProvider.isAdmin
        ? 'Posljednji tiketi'
        : 'Moji dodijeljeni tiketi';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          if (_recent.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Text(
                'Nema tiketa za prikaz.',
                style: TextStyle(color: AppColors.muted),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 8),
              itemCount: _recent.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: AppColors.border),
              itemBuilder: (context, index) => _buildTile(_recent[index]),
            ),
        ],
      ),
    );
  }

  Widget _buildTile(Ticket ticket) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      onTap: () => setState(() => _openTicketId = ticket.id),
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

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$count',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
