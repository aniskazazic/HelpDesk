import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';

class TicketAttachmentsScreen extends StatefulWidget {
  final int ticketId;
  final String ticketNumber;
  final String ticketTitle;
  final VoidCallback onClose;

  const TicketAttachmentsScreen({
    super.key,
    required this.ticketId,
    required this.ticketNumber,
    required this.ticketTitle,
    required this.onClose,
  });

  @override
  State<TicketAttachmentsScreen> createState() =>
      _TicketAttachmentsScreenState();
}

class _TicketAttachmentsScreenState extends State<TicketAttachmentsScreen> {
  final _provider = TicketAttachmentProvider();

  List<TicketAttachment> _attachments = [];
  bool _isLoading = true;
  bool _isUploading = false;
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
      if (mounted) setState(() => _attachments = items);
    } on ApiClientException catch (e) {
      setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _upload() async {
    final result = await FilePicker.pickFiles(withData: true);
    final file = result?.files.single;
    if (file?.bytes == null) return;

    if (file!.size > 10 * 1024 * 1024) {
      if (mounted) {
        AppSnackBar.showError(context, 'Fajl je veći od dozvoljenih 10 MB.');
      }
      return;
    }

    setState(() => _isUploading = true);
    try {
      await _provider.upload(
        ticketId: widget.ticketId,
        bytes: file.bytes!,
        fileName: file.name,
      );
      await _load();
      if (mounted) AppSnackBar.showSuccess(context, 'Fajl je otpremljen.');
    } on ApiClientException catch (e) {
      if (mounted) AppSnackBar.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _download(TicketAttachment attachment) async {
    try {
      final file = await _provider.download(attachment.id);

      final savePath = await FilePicker.saveFile(fileName: file.fileName);
      if (savePath == null) return; // korisnik je otkazao dijalog

      await File(savePath).writeAsBytes(file.bytes);
      if (mounted) {
        AppSnackBar.showSuccess(context, 'Fajl je sačuvan: $savePath');
      }
    } on ApiClientException catch (e) {
      if (mounted) AppSnackBar.showError(context, e.message);
    }
  }

  Future<void> _delete(TicketAttachment attachment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Obriši prilog'),
        content: Text('Obrisati "${attachment.fileName}"?'),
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
      await _provider.delete(attachment.id);
      await _load();
      if (mounted) AppSnackBar.showSuccess(context, 'Prilog je obrisan.');
    } on ApiClientException catch (e) {
      if (mounted) AppSnackBar.showError(context, e.message);
    }
  }

  bool _canDelete(TicketAttachment attachment) =>
      attachment.uploadedById == AuthProvider.currentUserId ||
      AuthProvider.isAdmin;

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
              constraints: const BoxConstraints(maxWidth: 1720),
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
              'Prilozi',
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
        ElevatedButton.icon(
          onPressed: _isUploading ? null : _upload,
          icon: _isUploading
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.upload_outlined, size: 18),
          label: const Text('Otpremi fajl'),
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
    if (_attachments.isEmpty) {
      return Center(
        child: Text(
          'Još nema priloga.',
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
        itemCount: _attachments.length,
        separatorBuilder: (_, __) =>
            const Divider(height: 1, color: AppColors.border),
        itemBuilder: (context, index) => _buildTile(_attachments[index]),
      ),
    );
  }

  Widget _buildTile(TicketAttachment attachment) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      leading: Icon(_iconFor(attachment.contentType), color: AppColors.muted),
      title: Text(
        attachment.fileName,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${_formatSize(attachment.fileSize)} · ${attachment.uploadedByName ?? "-"} · ${_formatDate(attachment.createdAt)}',
        style: TextStyle(color: AppColors.muted, fontSize: 12),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.download_outlined, size: 18),
            onPressed: () => _download(attachment),
            tooltip: 'Preuzmi',
          ),
          if (_canDelete(attachment))
            IconButton(
              icon: const Icon(
                Icons.delete_outline,
                size: 18,
                color: Color(0xFFD64545),
              ),
              onPressed: () => _delete(attachment),
              tooltip: 'Obriši',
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

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}.';
}
