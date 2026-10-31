import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/auth_scaffold.dart' show AuthErrorBox;
import '../../widgets/ticket_badge.dart';

class NewTicketScreen extends StatefulWidget {
  final VoidCallback? onCreated;
  const NewTicketScreen({super.key, this.onCreated});

  @override
  State<NewTicketScreen> createState() => _NewTicketScreenState();
}

class _NewTicketScreenState extends State<NewTicketScreen> {
  static const _maxFileBytes = 10 * 1024 * 1024;
  static const _maxFiles = 5;

  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _ticketProvider = TicketProvider();
  final _categoryProvider = CategoryProvider();
  final _attachmentProvider = TicketAttachmentProvider();

  List<Category> _categories = [];
  bool _categoriesLoading = true;
  String? _categoriesError;
  int? _categoryId;
  TicketPriority _priority = TicketPriority.normal;
  final List<PlatformFile> _files = [];
  bool _isSubmitting = false;
  String? _errorMessage;
  int _resetCount = 0; // mijenja key dropdowna pri resetu forme

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  String _messageFor(Object e) => e is ApiClientException
      ? e.message
      : 'Nešto se desilo, molimo pokušajte kasnije.';

  Future<void> _loadCategories() async {
    setState(() {
      _categoriesLoading = true;
      _categoriesError = null;
    });
    try {
      final result = await _categoryProvider.get(
        filter: {'page': 1, 'pageSize': 100},
      );
      if (mounted) setState(() => _categories = result.items);
    } catch (e) {
      if (mounted) setState(() => _categoriesError = _messageFor(e));
    } finally {
      if (mounted) setState(() => _categoriesLoading = false);
    }
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.pickFiles(
      withData: true,
      allowMultiple: true,
    );
    if (result == null) return;

    var tooLarge = 0;
    var overLimit = 0;
    setState(() {
      for (final f in result.files) {
        if (f.bytes == null) continue;
        if (f.size > _maxFileBytes) {
          tooLarge++;
          continue;
        }
        if (_files.any((x) => x.name == f.name && x.size == f.size)) continue;
        if (_files.length >= _maxFiles) {
          overLimit++;
          continue;
        }
        _files.add(f);
      }
    });

    if (!mounted) return;
    final problems = <String>[
      if (tooLarge > 0) 'Fajlovi veći od 10 MB nisu dodani ($tooLarge).',
      if (overLimit > 0) 'Najviše $_maxFiles priloga po tiketu.',
    ];
    if (problems.isNotEmpty) {
      AppSnackBar.showError(context, problems.join(' '));
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    setState(() {
      _titleCtrl.clear();
      _descCtrl.clear();
      _categoryId = null;
      _priority = TicketPriority.normal;
      _files.clear();
      _errorMessage = null;
      _isSubmitting = false;
      _resetCount++;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final Ticket ticket;
    try {
      ticket = await _ticketProvider.insert(
        TicketInsertRequest(
          title: _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          categoryId: _categoryId!,
          priority: _priority.value,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = _messageFor(e);
          _isSubmitting = false;
        });
      }
      return;
    }

    var failed = 0;
    for (final file in _files) {
      try {
        await _attachmentProvider.upload(
          ticketId: ticket.id,
          bytes: file.bytes!,
          fileName: file.name,
        );
      } catch (_) {
        failed++;
      }
    }

    if (!mounted) return;
    final total = _files.length;
    _resetForm();

    if (failed == 0) {
      AppSnackBar.showSuccess(
        context,
        'Tiket ${ticket.ticketNumber} je kreiran.',
      );
    } else {
      AppSnackBar.showError(
        context,
        'Tiket ${ticket.ticketNumber} je kreiran, ali $failed od $total '
        'priloga nije otpremljeno. Dodajte ih naknadno.',
      );
    }
    widget.onCreated?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Novi tiket')),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleCtrl,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Naslov',
                  prefixIcon: Icon(Icons.title, color: AppColors.muted),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Obavezno polje' : null,
              ),
              const SizedBox(height: 16),
              _buildCategoryField(),
              const SizedBox(height: 20),
              _sectionLabel('Prioritet'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TicketPriority.values
                    .map((p) => _buildPriorityChip(p))
                    .toList(),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _descCtrl,
                minLines: 5,
                maxLines: 10,
                textCapitalization: TextCapitalization.sentences,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  labelText: 'Opis problema',
                  alignLabelWithHint: true,
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Obavezno polje' : null,
              ),
              const SizedBox(height: 20),
              _buildAttachments(),
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                AuthErrorBox(message: _errorMessage!),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.ink,
                        ),
                      )
                    : const Text('Kreiraj tiket'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
    text,
    style: const TextStyle(
      color: AppColors.muted,
      fontWeight: FontWeight.w600,
      fontSize: 13,
    ),
  );

  Widget _buildCategoryField() {
    if (_categoriesLoading) {
      return InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Kategorija',
          prefixIcon: Icon(Icons.folder_outlined, color: AppColors.muted),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text(
              'Učitavam kategorije...',
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      );
    }

    if (_categoriesError != null) {
      return Row(
        children: [
          Expanded(
            child: Text(
              _categoriesError!,
              style: const TextStyle(color: Color(0xFFD64545), fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: _loadCategories,
            child: const Text('Pokušaj ponovo'),
          ),
        ],
      );
    }

    return DropdownButtonFormField<int>(
      key: ValueKey('category-$_resetCount'),
      initialValue: _categoryId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Kategorija',
        prefixIcon: Icon(Icons.folder_outlined, color: AppColors.muted),
      ),
      items: _categories
          .map(
            (c) => DropdownMenuItem<int>(
              value: c.id,
              child: Text(c.name, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (v) => setState(() => _categoryId = v),
      validator: (v) => v == null ? 'Odaberite kategoriju' : null,
    );
  }

  Widget _buildPriorityChip(TicketPriority p) {
    final selected = _priority == p;
    final color = priorityColor(p);
    return ChoiceChip(
      label: Text(p.label),
      selected: selected,
      onSelected: (_) => setState(() => _priority = p),
      showCheckmark: false,
      backgroundColor: AppColors.white,
      selectedColor: color.withValues(alpha: 0.15),
      side: BorderSide(color: selected ? color : AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      labelStyle: TextStyle(
        color: selected ? color : AppColors.muted,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 13,
      ),
    );
  }

  Widget _buildAttachments() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _sectionLabel('Prilozi (opcionalno)')),
            TextButton.icon(
              onPressed: _isSubmitting || _files.length >= _maxFiles
                  ? null
                  : _pickFiles,
              icon: const Icon(Icons.attach_file, size: 18),
              label: const Text('Dodaj fajl'),
              style: TextButton.styleFrom(foregroundColor: AppColors.ink),
            ),
          ],
        ),
        if (_files.isEmpty)
          const Text(
            'Slike, PDF i drugi dokumenti, do 10 MB po fajlu.',
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          )
        else
          ..._files.map(_buildFileTile),
      ],
    );
  }

  Widget _buildFileTile(PlatformFile file) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(_iconFor(file.name), color: AppColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  _formatSize(file.size),
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Ukloni',
            icon: const Icon(Icons.close, size: 20, color: AppColors.muted),
            onPressed: _isSubmitting
                ? null
                : () => setState(() => _files.remove(file)),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String name) {
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    if (['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)) {
      return Icons.image_outlined;
    }
    if (ext == 'pdf') return Icons.picture_as_pdf_outlined;
    return Icons.insert_drive_file_outlined;
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
