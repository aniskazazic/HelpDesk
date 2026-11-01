import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/paged_list_view.dart';

class TicketCommentsTab extends StatefulWidget {
  final int ticketId;
  const TicketCommentsTab({super.key, required this.ticketId});

  @override
  State<TicketCommentsTab> createState() => _TicketCommentsTabState();
}

class _TicketCommentsTabState extends State<TicketCommentsTab>
    with AutomaticKeepAliveClientMixin {
  static final _dateFormat = DateFormat('dd.MM.yyyy HH:mm');

  final _provider = TicketCommentProvider();
  final _listKey = GlobalKey<PagedListViewState<TicketComment>>();
  final _newCtrl = TextEditingController();
  final _editCtrl = TextEditingController();

  bool _isPosting = false;
  bool _isSavingEdit = false;
  int? _editingId;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _newCtrl.dispose();
    _editCtrl.dispose();
    super.dispose();
  }

  String _messageFor(Object e) => e is ApiClientException
      ? e.message
      : 'Nešto se desilo, molimo pokušajte kasnije.';

  Future<PagedResult<TicketComment>> _fetch(int page, int pageSize) {
    return _provider.get(
      filter: {'ticketId': widget.ticketId, 'page': page, 'pageSize': pageSize},
    );
  }

  Future<void> _post() async {
    final content = _newCtrl.text.trim();
    if (content.isEmpty || _isPosting) return;

    setState(() => _isPosting = true);
    try {
      await _provider.insert(
        TicketCommentInsertRequest(ticketId: widget.ticketId, content: content),
      );
      _newCtrl.clear();
      await _listKey.currentState?.refresh();
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, _messageFor(e));
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  void _startEdit(TicketComment c) {
    setState(() {
      _editingId = c.id;
      _editCtrl.text = c.content;
    });
  }

  Future<void> _saveEdit(int id) async {
    final content = _editCtrl.text.trim();
    if (content.isEmpty || _isSavingEdit) return;

    setState(() => _isSavingEdit = true);
    try {
      await _provider.update(id, TicketCommentUpdateRequest(content: content));
      if (mounted) setState(() => _editingId = null);
      await _listKey.currentState?.refresh();
      if (mounted) AppSnackBar.showSuccess(context, 'Komentar je izmijenjen.');
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, _messageFor(e));
    } finally {
      if (mounted) setState(() => _isSavingEdit = false);
    }
  }

  Future<void> _delete(TicketComment c) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Obriši komentar'),
        content: const Text('Da li ste sigurni?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Otkaži'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Obriši',
              style: TextStyle(color: Color(0xFFD64545)),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _provider.delete(c.id);
      await _listKey.currentState?.refresh();
      if (mounted) AppSnackBar.showSuccess(context, 'Komentar je obrisan.');
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, _messageFor(e));
    }
  }

  bool _canEdit(TicketComment c) =>
      c.userId == AuthProvider.currentUserId || AuthProvider.isAdmin;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Expanded(
          child: PagedListView<TicketComment>(
            key: _listKey,
            emptyMessage: 'Još nema komentara na ovom tiketu.',
            fetcher: _fetch,
            itemBuilder: (context, comment) => _buildTile(comment),
          ),
        ),
        _buildComposer(),
      ],
    );
  }

  Widget _buildTile(TicketComment c) {
    final isEditing = _editingId == c.id;
    final isMine = c.userId == AuthProvider.currentUserId;
    final name = c.userName ?? 'Nepoznat korisnik';
    final initials = name.trim().isEmpty
        ? '?'
        : name
              .trim()
              .split(RegExp(r'\s+'))
              .take(2)
              .map((p) => p[0])
              .join()
              .toUpperCase();

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: isMine ? AppColors.amber : AppColors.paper,
            child: Text(
              initials,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isMine ? AppColors.ink : AppColors.muted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isMine ? '$name (vi)' : name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '${_dateFormat.format(c.createdAt.toLocal())}'
                            '${c.updatedAt != null ? ' · izmijenjeno' : ''}',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_canEdit(c) && !isEditing)
                      PopupMenuButton<String>(
                        icon: const Icon(
                          Icons.more_vert,
                          size: 20,
                          color: AppColors.muted,
                        ),
                        onSelected: (v) =>
                            v == 'edit' ? _startEdit(c) : _delete(c),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Izmijeni')),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              'Obriši',
                              style: TextStyle(color: Color(0xFFD64545)),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (isEditing)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _editCtrl,
                          minLines: 2,
                          maxLines: 6,
                          autofocus: true,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(isDense: true),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () =>
                                  setState(() => _editingId = null),
                              child: const Text('Otkaži'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: _isSavingEdit
                                  ? null
                                  : () => _saveEdit(c.id),
                              child: const Text('Sačuvaj'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      c.content,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComposer() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _newCtrl,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Napišite komentar...',
                  isDense: true,
                  fillColor: AppColors.paper,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _isPosting ? null : _post,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.amber,
                foregroundColor: AppColors.ink,
                minimumSize: const Size(48, 48),
              ),
              icon: _isPosting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.ink,
                      ),
                    )
                  : const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
