import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/ticket_badge.dart';
import 'ticket_attachments_tab.dart';
import 'ticket_comments_tab.dart';
import 'ticket_history_tab.dart';

class TicketDetailScreen extends StatefulWidget {
  final int ticketId;
  const TicketDetailScreen({super.key, required this.ticketId});

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  static final _dateFormat = DateFormat('dd.MM.yyyy');

  final _ticketProvider = TicketProvider();
  final _userProvider = UserProvider();
  final _historyKey = GlobalKey<TicketHistoryTabState>();

  Ticket? _ticket;
  List<User> _assignableUsers = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _didChange = false;
  bool _isBusy = false;
  int _assignResetCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _messageFor(Object e) => e is ApiClientException
      ? e.message
      : 'Nešto se desilo, molimo pokušajte kasnije.';

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final ticket = await _ticketProvider.getById(widget.ticketId);

      var assignable = <User>[];
      if (AuthProvider.isAdmin) {
        final usersResult = await _userProvider.get(
          filter: {'pageSize': 200, 'isUserRoleIncluded': true},
        );
        assignable = usersResult.items
            .where(
              (u) =>
                  u.isActive &&
                  (u.roles.contains('Agent') || u.roles.contains('Admin')),
            )
            .toList();
      }

      if (!mounted) return;
      setState(() {
        _ticket = ticket;
        _assignableUsers = assignable;
      });
    } catch (e) {
      if (mounted) setState(() => _errorMessage = _messageFor(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Pull-to-refresh na tabu Detalji (bez punog spinnera).
  Future<void> _refreshTicket() async {
    try {
      final ticket = await _ticketProvider.getById(widget.ticketId);
      if (mounted) setState(() => _ticket = ticket);
      _historyKey.currentState?.refresh();
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, _messageFor(e));
    }
  }

  bool _canChangeStatus(Ticket ticket) =>
      AuthProvider.isAdmin ||
      (AuthProvider.isAgent &&
          ticket.assignedToId == AuthProvider.currentUserId);

  Future<void> _assign(int? userId) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final updated = await _ticketProvider.assign(
        widget.ticketId,
        TicketAssignRequest(assignedToId: userId),
      );
      if (!mounted) return;
      setState(() {
        _ticket = updated;
        _didChange = true;
      });
      _historyKey.currentState?.refresh();
      AppSnackBar.showSuccess(
        context,
        userId == null ? 'Dodjela je uklonjena.' : 'Tiket je dodijeljen.',
      );
    } catch (e) {
      if (mounted) {
        setState(
          () => _assignResetCount++,
        ); // vrati dropdown na staru vrijednost
        AppSnackBar.showError(context, _messageFor(e));
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _changeStatus(TicketStatus status) async {
    if (_isBusy) return;

    if (status == TicketStatus.closed) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Zatvori tiket'),
          content: const Text(
            'Zatvoren tiket se ne može vratiti u drugi status. Nastaviti?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Otkaži'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Zatvori tiket'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _isBusy = true);
    try {
      final updated = await _ticketProvider.changeStatus(
        widget.ticketId,
        TicketStatusChangeRequest(status: status.value),
      );
      if (!mounted) return;
      setState(() {
        _ticket = updated;
        _didChange = true;
      });
      _historyKey.currentState?.refresh();
      AppSnackBar.showSuccess(
        context,
        'Status je promijenjen na "${status.label}".',
      );
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, _messageFor(e));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ticket = _ticket;

    if (_isLoading || _errorMessage != null || ticket == null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) Navigator.pop(context, _didChange);
        },
        child: Scaffold(
          appBar: AppBar(title: const Text('Tiket')),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _errorMessage ?? 'Tiket nije moguće učitati.',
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
                ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _didChange);
      },
      child: DefaultTabController(
        length: 4,
        child: Scaffold(
          appBar: AppBar(
            title: Text(ticket.ticketNumber),
            bottom: TabBar(
              labelColor: AppColors.white,
              unselectedLabelColor: Colors.white.withValues(alpha: 0.6),
              indicatorColor: AppColors.amber,
              indicatorWeight: 3,
              dividerColor: Colors.transparent,
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: const TextStyle(fontSize: 13),
              tabs: const [
                Tab(text: 'Detalji'),
                Tab(text: 'Komentari'),
                Tab(text: 'Prilozi'),
                Tab(text: 'Historija'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _buildInfoTab(ticket),
              TicketCommentsTab(ticketId: ticket.id),
              TicketAttachmentsTab(ticketId: ticket.id),
              TicketHistoryTab(key: _historyKey, ticketId: ticket.id),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- Detalji

  Widget _buildInfoTab(Ticket ticket) {
    return RefreshIndicator(
      color: AppColors.ink,
      onRefresh: _refreshTicket,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _buildInfoCard(ticket),
          const SizedBox(height: 12),
          _buildAssignCard(ticket),
          const SizedBox(height: 12),
          _buildStatusCard(ticket),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _cardTitle(String text) => Text(
    text,
    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
  );

  Widget _buildInfoCard(Ticket ticket) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ticket.title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              TicketBadge(
                text: ticket.status.label,
                color: statusColor(ticket.status),
              ),
              TicketBadge(
                text: ticket.priority.label,
                color: priorityColor(ticket.priority),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            ticket.description,
            style: const TextStyle(color: AppColors.ink, height: 1.45),
          ),
          const SizedBox(height: 16),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 14),
          Wrap(
            spacing: 28,
            runSpacing: 12,
            children: [
              _infoField('Kategorija', ticket.categoryName ?? '-'),
              _infoField('Kreirao', ticket.createdByName ?? '-'),
              _infoField(
                'Kreiran',
                _dateFormat.format(ticket.createdAt.toLocal()),
              ),
              if (ticket.resolvedAt != null)
                _infoField(
                  'Riješen',
                  _dateFormat.format(ticket.resolvedAt!.toLocal()),
                ),
              if (ticket.closedAt != null)
                _infoField(
                  'Zatvoren',
                  _dateFormat.format(ticket.closedAt!.toLocal()),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildAssignCard(Ticket ticket) {
    if (!AuthProvider.isAdmin) {
      return _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cardTitle('Dodjela'),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  size: 18,
                  color: AppColors.muted,
                ),
                const SizedBox(width: 8),
                Text(ticket.assignedToName ?? 'Nedodijeljen'),
              ],
            ),
          ],
        ),
      );
    }

    final items = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(value: null, child: Text('Niko')),
      ..._assignableUsers.map(
        (u) => DropdownMenuItem<int?>(
          value: u.id,
          child: Text('${u.firstName} ${u.lastName}'),
        ),
      ),
    ];
    // Dodijeljeni korisnik koji više nije na listi (npr. deaktiviran).
    if (ticket.assignedToId != null &&
        !_assignableUsers.any((u) => u.id == ticket.assignedToId)) {
      items.add(
        DropdownMenuItem<int?>(
          value: ticket.assignedToId,
          child: Text(ticket.assignedToName ?? 'Nepoznat korisnik'),
        ),
      );
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Dodjela'),
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            key: ValueKey('assign-${ticket.assignedToId}-$_assignResetCount'),
            initialValue: ticket.assignedToId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Dodijeljen agentu',
              prefixIcon: Icon(Icons.person_outline, color: AppColors.muted),
            ),
            items: items,
            onChanged: _isBusy ? null : _assign,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(Ticket ticket) {
    final isClosed = ticket.status == TicketStatus.closed;
    final canChange = _canChangeStatus(ticket);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Status'),
          const SizedBox(height: 12),
          if (isClosed)
            const Text(
              'Tiket je zatvoren i ne može se vratiti u drugi status.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            )
          else if (canChange)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: TicketStatus.values.map((status) {
                final selected = status == ticket.status;
                final color = statusColor(status);
                return ChoiceChip(
                  label: Text(status.label),
                  selected: selected,
                  onSelected: (selected || _isBusy)
                      ? null
                      : (_) => _changeStatus(status),
                  showCheckmark: false,
                  backgroundColor: AppColors.white,
                  selectedColor: color.withValues(alpha: 0.15),
                  side: BorderSide(color: selected ? color : AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  labelStyle: TextStyle(
                    color: selected ? color : AppColors.muted,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13,
                  ),
                );
              }).toList(),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TicketBadge(
                  text: ticket.status.label,
                  color: statusColor(ticket.status),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Status mogu mijenjati administrator i agent kojem je tiket dodijeljen.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
