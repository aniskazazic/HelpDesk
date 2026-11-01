import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';

class TicketAttachmentsTab extends StatefulWidget {
  final int ticketId;
  const TicketAttachmentsTab({super.key, required this.ticketId});

  @override
  State<TicketAttachmentsTab> createState() => _TicketAttachmentsTabState();
}

class _TicketAttachmentsTabState extends State<TicketAttachmentsTab>
    with AutomaticKeepAliveClientMixin {
  static const _maxBytes = 10 * 1024 * 1024;
  static final _dateFormat = DateFormat('dd.MM.yyyy HH:mm');

  final _provider = TicketAttachmentProvider();

  List<TicketAttachment> _items = [];
  bool _isLoading = true;
  bool _isUploading = false;
  String? _errorMessage;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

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
      if (!mounted) return;
      if (silent && _items.isNotEmpty) {
        AppSnackBar.showError(context, _messageFor(e));
      } else {
        setState(() => _errorMessage = _messageFor(e));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _upload() async {
    final result = await FilePicker.pickFiles(
      withData: true,
      allowMultiple: true,
    );
    if (result == null) return;

    final files = result.files.where((f) => f.bytes != null).toList();
    if (files.isEmpty) return;

    final valid = files.where((f) => f.size <= _maxBytes).toList();
    final tooLarge = files.length - valid.length;
    if (valid.isEmpty) {
      if (mounted) {
        AppSnackBar.showError(context, 'Fajl je veći od dozvoljenih 10 MB.');
      }
      return;
    }

    setState(() => _isUploading = true);
    var failed = 0;
    String? lastError;
    for (final f in valid) {
      try {
        await _provider.upload(
          ticketId: widget.ticketId,
          bytes: f.bytes!,
          fileName: f.name,
        );
      } catch (e) {
        failed++;
        lastError = e is ApiClientException ? e.message : null;
      }
    }
    await _load(silent: true);
    if (!mounted) return;
    setState(() => _isUploading = false);

    final problems = <String>[
      if (tooLarge > 0) 'Fajlovi veći od 10 MB nisu otpremljeni ($tooLarge).',
      if (failed > 0) lastError ?? '$failed fajl(ova) nije otpremljeno.',
    ];
    if (problems.isEmpty) {
      AppSnackBar.showSuccess(
        context,
        valid.length == 1 ? 'Fajl je otpremljen.' : 'Fajlovi su otpremljeni.',
      );
    } else {
      AppSnackBar.showError(context, problems.join(' '));
    }
  }

  Future<void> _download(TicketAttachment a) async {
    try {
      final file = await _provider.download(a.id);
      final path = await FilePicker.saveFile(
        fileName: file.fileName,
        bytes: Uint8List.fromList(file.bytes),
      );
      if (path == null) return; // korisnik je otkazao
      if (mounted) AppSnackBar.showSuccess(context, 'Fajl je sačuvan.');
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, _messageFor(e));
    }
  }

  Future<void> _delete(TicketAttachment a) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Obriši prilog'),
        content: Text('Obrisati "${a.fileName}"?'),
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
      await _provider.delete(a.id);
      await _load(silent: true);
      if (mounted) AppSnackBar.showSuccess(context, 'Prilog je obrisan.');
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, _messageFor(e));
    }
  }

  bool _canDelete(TicketAttachment a) =>
      a.uploadedById == AuthProvider.currentUserId || AuthProvider.isAdmin;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isUploading ? null : _upload,
        backgroundColor: AppColors.amber,
        foregroundColor: AppColors.ink,
        elevation: 2,
        icon: _isUploading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.ink,
                ),
              )
            : const Icon(Icons.upload_outlined),
        label: const Text('Dodaj fajl'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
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
                Icon(Icons.attach_file, size: 44, color: AppColors.muted),
                SizedBox(height: 12),
                Center(
                  child: Text(
                    'Još nema priloga.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _buildTile(_items[i]),
            ),
    );
  }

  Widget _buildTile(TicketAttachment a) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.paper,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_iconFor(a.contentType), color: AppColors.muted),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.fileName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_formatSize(a.fileSize)} · ${a.uploadedByName ?? "-"}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                Text(
                  _dateFormat.format(a.createdAt.toLocal()),
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Preuzmi',
            onPressed: () => _download(a),
          ),
          if (_canDelete(a))
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Color(0xFFD64545)),
              tooltip: 'Obriši',
              onPressed: () => _delete(a),
            ),
        ],
      ),
    );
  }

  IconData _iconFor(String contentType) {
    if (contentType.startsWith('image/')) return Icons.image_outlined;
    if (contentType == 'application/pdf') return Icons.picture_as_pdf_outlined;
    return Icons.insert_drive_file_outlined;
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
