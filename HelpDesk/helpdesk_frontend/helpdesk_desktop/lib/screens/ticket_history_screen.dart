import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../../theme/app_theme.dart';

class TicketHistoryScreen extends StatefulWidget {
  final int ticketId;
  final String ticketNumber;
  final String ticketTitle;
  final VoidCallback onClose;

  const TicketHistoryScreen({
    super.key,
    required this.ticketId,
    required this.ticketNumber,
    required this.ticketTitle,
    required this.onClose,
  });

  @override
  State<TicketHistoryScreen> createState() => _TicketHistoryScreenState();
}

class _TicketHistoryScreenState extends State<TicketHistoryScreen> {
  final _provider = TicketHistoryProvider();

  List<TicketHistory> _items = [];
  bool _isLoading = true;
  String? _errorMessage;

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
      final items = await _provider.getByTicketId(widget.ticketId);
      if (!mounted) return;
      setState(() => _items = items);
    } on ApiClientException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1500),
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onClose,
          tooltip: 'Nazad na tiket',
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Historija',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              '${widget.ticketNumber} — ${widget.ticketTitle}',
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
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_errorMessage != null) {
      return Center(
        child: Text(
          _errorMessage!,
          style: const TextStyle(color: Color(0xFFD64545)),
        ),
      );
    }
    if (_items.isEmpty) {
      return Center(
        child: Text(
          'Još nema zabilježenih promjena na ovom tiketu.',
          style: TextStyle(color: AppColors.muted),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _items.length,
        separatorBuilder: (_, __) =>
            const Divider(height: 1, color: AppColors.border),
        itemBuilder: (context, index) => _buildEntry(_items[index]),
      ),
    );
  }

  Widget _buildEntry(TicketHistory item) {
    final view = _describe(item);
    final who = item.changedByName ?? 'Nepoznat korisnik';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: view.color.withOpacity(0.12),
            child: Icon(view.icon, size: 18, color: view.color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  view.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                if (view.detail != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    view.detail!,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: AppColors.ink,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  '$who · ${_formatDate(item.createdAt)}',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Prevodi sirove Action/OldValue/NewValue vrijednosti u čitljiv prikaz.
  _HistoryView _describe(TicketHistory item) {
    switch (item.action) {
      case 'Created':
        return _HistoryView(
          icon: Icons.add_circle_outline,
          color: const Color(0xFF2E9E6B),
          title: 'Tiket je kreiran',
          detail: item.newValue,
        );

      case 'StatusChanged':
        final oldLabel = _statusLabel(item.oldValue);
        final newLabel = _statusLabel(item.newValue);
        return _HistoryView(
          icon: Icons.swap_horiz,
          color: AppColors.amber,
          title: 'Status promijenjen',
          detail: '$oldLabel → $newLabel',
        );

      case 'Assigned':
        final oldName = item.oldValue ?? 'Niko';
        final newName = item.newValue ?? 'Niko';
        return _HistoryView(
          icon: Icons.person_outline,
          color: const Color(0xFF3B6FD6),
          title: item.newValue == null
              ? 'Dodjela uklonjena'
              : 'Tiket dodijeljen',
          detail: '$oldName → $newName',
        );

      case 'PriorityChanged':
        return _HistoryView(
          icon: Icons.flag_outlined,
          color: const Color(0xFFE07B39),
          title: 'Prioritet promijenjen',
          detail:
              '${_priorityLabel(item.oldValue)} → ${_priorityLabel(item.newValue)}',
        );

      default:
        // Nepoznata akcija: prikaži sirovo da ništa ne ostane skriveno.
        final hasValues = item.oldValue != null || item.newValue != null;
        return _HistoryView(
          icon: Icons.history,
          color: AppColors.muted,
          title: item.action,
          detail: hasValues
              ? '${item.oldValue ?? '-'} → ${item.newValue ?? '-'}'
              : null,
        );
    }
  }

  String _statusLabel(String? raw) {
    final value = int.tryParse(raw ?? '');
    if (value == null) return raw ?? '-';
    return TicketStatus.fromValue(value).label;
  }

  String _priorityLabel(String? raw) {
    final value = int.tryParse(raw ?? '');
    if (value == null) return raw ?? '-';
    return TicketPriority.fromValue(value).label;
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}. '
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

class _HistoryView {
  final IconData icon;
  final Color color;
  final String title;
  final String? detail;

  const _HistoryView({
    required this.icon,
    required this.color,
    required this.title,
    this.detail,
  });
}
