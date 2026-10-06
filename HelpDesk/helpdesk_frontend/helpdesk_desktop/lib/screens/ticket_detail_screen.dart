import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:helpdesk_desktop/screens/ticket_comments_screen.dart';
import 'package:helpdesk_desktop/screens/ticket_history_screen.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/ticket_badge.dart';
import 'ticket_attachments_screen.dart';

class TicketDetailScreen extends StatefulWidget {
  final int ticketId;
  final void Function({required bool didChange}) onClose;

  const TicketDetailScreen({
    super.key,
    required this.ticketId,
    required this.onClose,
  });

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  final _ticketProvider = TicketProvider();
  final _userProvider = UserProvider();

  Ticket? _ticket;
  List<User> _assignableUsers = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _didChange = false;
  bool _showComments = false;
  bool _showAttachments = false;
  bool _showHistory = false;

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
    } on ApiClientException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _assign(int? userId) async {
    try {
      final updated = await _ticketProvider.assign(
        widget.ticketId,
        TicketAssignRequest(assignedToId: userId),
      );
      setState(() {
        _ticket = updated;
        _didChange = true;
      });
      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          userId == null ? 'Dodjela je uklonjena.' : 'Tiket je dodijeljen.',
        );
      }
    } on ApiClientException catch (e) {
      if (mounted) AppSnackBar.showError(context, e.message);
    }
  }

  Future<void> _changeStatus(TicketStatus status) async {
    try {
      final updated = await _ticketProvider.changeStatus(
        widget.ticketId,
        TicketStatusChangeRequest(status: status.value),
      );
      setState(() {
        _ticket = updated;
        _didChange = true;
      });
      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          'Status je promijenjen na "${status.label}".',
        );
      }
    } on ApiClientException catch (e) {
      if (mounted) AppSnackBar.showError(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showComments && _ticket != null) {
      return TicketCommentsScreen(
        ticketId: _ticket!.id,
        ticketNumber: _ticket!.ticketNumber,
        ticketTitle: _ticket!.title,
        onClose: () => setState(() => _showComments = false),
      );
    }
    if (_showAttachments && _ticket != null) {
      return TicketAttachmentsScreen(
        ticketId: _ticket!.id,
        ticketNumber: _ticket!.ticketNumber,
        ticketTitle: _ticket!.title,
        onClose: () => setState(() => _showAttachments = false),
      );
    }

    if (_showHistory && _ticket != null) {
      return TicketHistoryScreen(
        ticketId: _ticket!.id,
        ticketNumber: _ticket!.ticketNumber,
        ticketTitle: _ticket!.title,
        onClose: () => setState(() => _showHistory = false),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => widget.onClose(didChange: _didChange),
          tooltip: 'Nazad na tikete',
        ),
        const SizedBox(width: 8),
        Text(
          _ticket == null ? 'Tiket' : _ticket!.ticketNumber,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_errorMessage != null) {
      return Center(
        child: Text(
          _errorMessage!,
          style: const TextStyle(color: Color(0xFFD64545)),
        ),
      );
    }
    final ticket = _ticket!;

    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1500),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoCard(ticket),
            const SizedBox(height: 16),
            _buildAssignCard(ticket),
            const SizedBox(height: 16),
            _buildStatusCard(ticket),
            const SizedBox(height: 16),
            _card(
              child: InkWell(
                onTap: () => setState(() => _showComments = true),
                child: Row(
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 18,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Komentari',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Otvori',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right, size: 18, color: AppColors.muted),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _card(
              child: InkWell(
                onTap: () => setState(() => _showAttachments = true),
                child: Row(
                  children: [
                    Icon(Icons.attach_file, size: 18, color: AppColors.muted),
                    const SizedBox(width: 12),
                    const Text(
                      'Prilozi',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Otvori',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right, size: 18, color: AppColors.muted),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _card(
              child: InkWell(
                onTap: () => setState(() => _showHistory = true),
                child: Row(
                  children: [
                    Icon(Icons.history, size: 18, color: AppColors.muted),
                    const SizedBox(width: 12),
                    const Text(
                      'Historija',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Otvori',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right, size: 18, color: AppColors.muted),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _buildInfoCard(Ticket ticket) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  ticket.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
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
          const SizedBox(height: 12),
          Text(
            ticket.description,
            style: TextStyle(color: AppColors.ink, height: 1.4),
          ),
          const SizedBox(height: 16),
          const Divider(color: AppColors.border),
          const SizedBox(height: 12),
          Wrap(
            spacing: 24,
            runSpacing: 8,
            children: [
              _infoField('Kategorija', ticket.categoryName ?? '-'),
              _infoField('Kreirao', ticket.createdByName ?? '-'),
              _infoField('Kreiran', _formatDate(ticket.createdAt)),
              if (ticket.resolvedAt != null)
                _infoField('Riješen', _formatDate(ticket.resolvedAt!)),
              if (ticket.closedAt != null)
                _infoField('Zatvoren', _formatDate(ticket.closedAt!)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: AppColors.muted, fontSize: 12)),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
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
            const Text(
              'Dodjela',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 12),
            Text('Dodijeljen: ${ticket.assignedToName ?? "Niko"}'),
          ],
        ),
      );
    }
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dodjela',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            value: ticket.assignedToId,
            decoration: const InputDecoration(labelText: 'Dodijeljen agentu'),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Niko')),
              ..._assignableUsers.map(
                (u) => DropdownMenuItem<int?>(
                  value: u.id,
                  child: Text('${u.firstName} ${u.lastName}'),
                ),
              ),
            ],
            onChanged: (v) => _assign(v),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(Ticket ticket) {
    final isLocked = ticket.status == TicketStatus.closed;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Status',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 12),
          if (isLocked)
            Text(
              'Tiket je zatvoren i ne može se vratiti u drugi status.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            )
          else
            Wrap(
              spacing: 8,
              children: TicketStatus.values.map((status) {
                final selected = status == ticket.status;
                return ChoiceChip(
                  label: Text(status.label),
                  selected: selected,
                  onSelected: selected ? null : (_) => _changeStatus(status),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}.';
}
