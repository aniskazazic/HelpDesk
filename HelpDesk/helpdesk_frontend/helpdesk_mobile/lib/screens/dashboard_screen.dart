import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:helpdesk_mobile/screens/ticket_detail_screen.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/ticket_badge.dart';
import '../../widgets/ticket_card.dart';
import 'statistics_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  final _provider = TicketProvider();

  bool _isLoading = true;
  bool _hasData = false;
  String? _errorMessage;

  // Admin
  TicketStatistics? _stats;
  int _unassignedCount = 0;

  // Agent
  int _myActiveCount = 0;
  int _myResolvedCount = 0;

  // Svi
  List<Ticket> _recent = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Poziva ga AppShell kad korisnik ponovo otvori tab.
  Future<void> refresh() => _load(silent: true);

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      if (AuthProvider.isAdmin) {
        await _loadAdmin();
      } else {
        await _loadAgent();
      }
      if (mounted) {
        setState(() {
          _hasData = true;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      final message = e is ApiClientException
          ? e.message
          : 'Nešto se desilo, molimo pokušajte kasnije.';
      if (_hasData) {
        AppSnackBar.showError(context, message);
      } else {
        setState(() => _errorMessage = message);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadAdmin() async {
    final results = await Future.wait<Object>([
      _provider.getStatistics(),
      _provider.get(filter: {'unassignedOnly': true, 'pageSize': 1}),
      _provider.get(filter: {'pageSize': 5, 'sortBy': 'CreatedAt desc'}),
    ]);
    final stats = results[0] as TicketStatistics;
    final unassigned = results[1] as PagedResult<Ticket>;
    final recent = results[2] as PagedResult<Ticket>;

    if (!mounted) return;
    setState(() {
      _stats = stats;
      _unassignedCount = unassigned.totalCount ?? 0;
      _recent = recent.items;
    });
  }

  Future<void> _loadAgent() async {
    final myId = AuthProvider.currentUserId;

    final results = await Future.wait<PagedResult<Ticket>>([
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
      _provider.get(
        filter: {
          'assignedToId': myId,
          'pageSize': 5,
          'sortBy': 'CreatedAt desc',
        },
      ),
    ]);

    if (!mounted) return;
    setState(() {
      _myActiveCount =
          (results[0].totalCount ?? 0) + (results[1].totalCount ?? 0);
      _myResolvedCount = results[2].totalCount ?? 0;
      _recent = results[3].items;
    });
  }

  Future<void> _openTicket(Ticket ticket) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TicketDetailScreen(ticketId: ticket.id),
      ),
    );
    if (changed == true) _load(silent: true);
  }

  void _openStatistics() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StatisticsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          if (AuthProvider.isAdmin)
            IconButton(
              tooltip: 'Statistika',
              icon: const Icon(Icons.bar_chart_outlined),
              onPressed: _openStatistics,
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_errorMessage != null && !_hasData) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFD64545)),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _load,
                child: const Text('Pokušaj ponovo'),
              ),
            ],
          ),
        ),
      );
    }

    final isAdmin = AuthProvider.isAdmin;

    return RefreshIndicator(
      color: AppColors.ink,
      onRefresh: () => _load(silent: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Dobrodošli, ${AuthProvider.currentUserFirstName ?? ''}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            isAdmin ? 'Pregled svih tiketa' : 'Pregled vaših tiketa',
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          _buildCards(isAdmin),
          if (isAdmin) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _openStatistics,
              icon: const Icon(Icons.bar_chart_outlined),
              label: const Text('Detaljna statistika'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.graphite, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text(
            isAdmin ? 'Posljednji tiketi' : 'Moji dodijeljeni tiketi',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 12),
          if (_recent.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'Nema tiketa za prikaz.',
                style: TextStyle(color: AppColors.muted),
              ),
            )
          else
            for (final ticket in _recent) ...[
              TicketCard(ticket: ticket, onTap: () => _openTicket(ticket)),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildCards(bool isAdmin) {
    final cards = <_StatCard>[];

    if (isAdmin) {
      final byStatus = _stats?.ticketsByStatus ?? {};
      cards.add(
        _StatCard(
          icon: Icons.confirmation_number_outlined,
          label: 'Ukupno tiketa',
          count: _stats?.totalTickets ?? 0,
          color: AppColors.amber,
        ),
      );
      for (final s in TicketStatus.values) {
        cards.add(
          _StatCard(
            icon: Icons.circle,
            label: s.label,
            count: byStatus[s.value] ?? 0,
            color: statusColor(s),
          ),
        );
      }
      cards.add(
        _StatCard(
          icon: Icons.person_off_outlined,
          label: 'Nedodijeljeni',
          count: _unassignedCount,
          color: const Color(0xFFD64545),
        ),
      );
    } else {
      cards.addAll([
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
      ]);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards.map((c) => SizedBox(width: width, child: c)).toList(),
        );
      },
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '$count',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
