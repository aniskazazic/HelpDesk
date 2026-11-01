import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';

class TicketHistoryTab extends StatefulWidget {
  final int ticketId;
  const TicketHistoryTab({super.key, required this.ticketId});

  @override
  State<TicketHistoryTab> createState() => TicketHistoryTabState();
}

class TicketHistoryTabState extends State<TicketHistoryTab>
    with AutomaticKeepAliveClientMixin {
  static final _dateFormat = DateFormat('dd.MM.yyyy HH:mm');

  final _provider = TicketHistoryProvider();

  List<TicketHistory> _items = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Poziva ga ekran detalja nakon promjene statusa ili dodjele.
  Future<void> refresh() => _load(silent: true);

  String _messageFor(Object e) => e is ApiClientException
      ? e.message
      : 'Nešto se desilo, molimo pokušajte kasnije.';

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final items = await _provider.getByTicketId(widget.ticketId);
      if (mounted) {
        setState(() {
          _items = items;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted && !(silent && _items.isNotEmpty)) {
        setState(() => _errorMessage = _messageFor(e));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_errorMessage != null) {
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

    return RefreshIndicator(
      color: AppColors.ink,
      onRefresh: () => _load(silent: true),
      child: _items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 120),
                Icon(Icons.history, size: 44, color: AppColors.muted),
                SizedBox(height: 12),
                Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      'Još nema zabilježenih promjena na ovom tiketu.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                ),
              ],
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < _items.length; i++)
                        _buildEntry(_items[i], isLast: i == _items.length - 1),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildEntry(TicketHistory item, {required bool isLast}) {
    final view = _describe(item);
    final who = item.changedByName ?? 'Nepoznat korisnik';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: view.color.withValues(alpha: 0.12),
                  child: Icon(view.icon, size: 18, color: view.color),
                ),
                if (!isLast)
                  Expanded(child: Container(width: 2, color: AppColors.border)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 20, top: 2),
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
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '$who · ${_dateFormat.format(item.createdAt.toLocal())}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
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
        return _HistoryView(
          icon: Icons.swap_horiz,
          color: AppColors.amber,
          title: 'Status promijenjen',
          detail:
              '${_statusLabel(item.oldValue)} → ${_statusLabel(item.newValue)}',
        );

      case 'Assigned':
        return _HistoryView(
          icon: Icons.person_outline,
          color: const Color(0xFF3B6FD6),
          title: item.newValue == null
              ? 'Dodjela uklonjena'
              : 'Tiket dodijeljen',
          detail: '${item.oldValue ?? 'Niko'} → ${item.newValue ?? 'Niko'}',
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
