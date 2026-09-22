import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/paged_list_view.dart';

class TicketCommentsScreen extends StatefulWidget {
  final int ticketId;
  final String ticketNumber;
  final String ticketTitle;
  final VoidCallback onClose;

  const TicketCommentsScreen({
    super.key,
    required this.ticketId,
    required this.ticketNumber,
    required this.ticketTitle,
    required this.onClose,
  });

  @override
  State<TicketCommentsScreen> createState() => _TicketCommentsScreenState();
}

class _TicketCommentsScreenState extends State<TicketCommentsScreen> {
  final _provider = TicketCommentProvider();
  final _listKey = GlobalKey<PagedListViewState<TicketComment>>();
  final _newCommentCtrl = TextEditingController();

  bool _isPosting = false;
  int? _editingCommentId;
  final _editCtrl = TextEditingController();

  @override
  void dispose() {
    _newCommentCtrl.dispose();
    _editCtrl.dispose();
    super.dispose();
  }

  Future<PagedResult<TicketComment>> _fetch(int page, int pageSize) {
    return _provider.get(
      filter: {'ticketId': widget.ticketId, 'page': page, 'pageSize': pageSize},
    );
  }

  Future<void> _post() async {
    final content = _newCommentCtrl.text.trim();
    if (content.isEmpty) return;

    setState(() => _isPosting = true);
    try {
      await _provider.insert(
        TicketCommentInsertRequest(ticketId: widget.ticketId, content: content),
      );
      _newCommentCtrl.clear();
      await _listKey.currentState?.refresh();
      if (mounted) AppSnackBar.showSuccess(context, 'Komentar je dodat.');
    } on ApiClientException catch (e) {
      if (mounted) AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  void _startEdit(TicketComment comment) {
    setState(() {
      _editingCommentId = comment.id;
      _editCtrl.text = comment.content;
    });
  }

  void _cancelEdit() => setState(() => _editingCommentId = null);

  Future<void> _saveEdit(int commentId) async {
    final content = _editCtrl.text.trim();
    if (content.isEmpty) return;

    try {
      await _provider.update(
        commentId,
        TicketCommentUpdateRequest(content: content),
      );
      setState(() => _editingCommentId = null);
      await _listKey.currentState?.refresh();
      if (mounted) AppSnackBar.showSuccess(context, 'Komentar je izmijenjen.');
    } on ApiClientException catch (e) {
      if (mounted) AppSnackBar.showError(context, e.message);
    }
  }

  Future<void> _delete(TicketComment comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Obriši komentar'),
        content: const Text('Da li si siguran?'),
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
      await _provider.delete(comment.id);
      await _listKey.currentState?.refresh();
      if (mounted) AppSnackBar.showSuccess(context, 'Komentar je obrisan.');
    } on ApiClientException catch (e) {
      if (mounted) AppSnackBar.showError(context, e.message);
    }
  }

  bool _canEdit(TicketComment comment) =>
      comment.userId == AuthProvider.currentUserId || AuthProvider.isAdmin;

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
              child: Column(
                children: [
                  Expanded(
                    child: PagedListView<TicketComment>(
                      key: _listKey,
                      emptyMessage: 'Još nema komentara na ovom tiketu.',
                      fetcher: _fetch,
                      itemBuilder: (context, comment) =>
                          _buildCommentTile(comment),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildComposer(),
                ],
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
              'Komentari',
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
      ],
    );
  }

  Widget _buildCommentTile(TicketComment comment) {
    final isEditing = _editingCommentId == comment.id;
    final isMine = comment.userId == AuthProvider.currentUserId;
    final name = comment.userName ?? 'Nepoznat korisnik';
    final initials = name.trim().isEmpty
        ? '?'
        : name
              .trim()
              .split(RegExp(r'\s+'))
              .take(2)
              .map((p) => p[0])
              .join()
              .toUpperCase();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    if (isMine) ...[
                      const SizedBox(width: 6),
                      Text(
                        '(ti)',
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                    ],
                    const SizedBox(width: 10),
                    Text(
                      _formatDate(comment.createdAt),
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                    if (comment.updatedAt != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '· izmijenjeno',
                        style: TextStyle(color: AppColors.muted, fontSize: 11),
                      ),
                    ],
                    const Spacer(),
                    if (_canEdit(comment) && !isEditing) ...[
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        color: AppColors.muted,
                        onPressed: () => _startEdit(comment),
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Izmijeni',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 16),
                        color: const Color(0xFFD64545),
                        onPressed: () => _delete(comment),
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Obriši',
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                if (isEditing)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _editCtrl,
                        maxLines: null,
                        minLines: 2,
                        autofocus: true,
                        decoration: const InputDecoration(isDense: true),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          TextButton(
                            onPressed: _cancelEdit,
                            child: const Text('Otkaži'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () => _saveEdit(comment.id),
                            child: const Text('Sačuvaj'),
                          ),
                        ],
                      ),
                    ],
                  )
                else
                  Text(
                    comment.content,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: AppColors.ink,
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _newCommentCtrl,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Napiši komentar...',
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: _isPosting ? null : _post,
            icon: _isPosting
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send, size: 16),
            label: const Text('Pošalji'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}. '
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}
