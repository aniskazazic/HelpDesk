import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';

class UserFormDialog extends StatefulWidget {
  final User? user; // null = kreiranje novog korisnika
  const UserFormDialog({super.key, this.user});

  @override
  State<UserFormDialog> createState() => _UserFormDialogState();
}

class _UserFormDialogState extends State<UserFormDialog> {
  static final _dateFormat = DateFormat('dd.MM.yyyy');

  final _formKey = GlobalKey<FormState>();
  final _userProvider = UserProvider();
  final _roleProvider = RoleProvider();

  late final TextEditingController _firstNameCtrl;
  late final TextEditingController _lastNameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _phoneCtrl;
  final _passwordCtrl = TextEditingController();
  final _passwordConfirmCtrl = TextEditingController();

  DateTime? _birthDate;
  bool _birthDateTouched = false;

  String? _profilePicture; // base64, bez data: prefiksa
  bool _pictureTouched = false;

  late bool _isActive;

  List<Role> _allRoles = [];
  Set<int> _selectedRoleIds = {};
  bool _isLoadingRoles = true;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.user != null;

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    _firstNameCtrl = TextEditingController(text: u?.firstName ?? '');
    _lastNameCtrl = TextEditingController(text: u?.lastName ?? '');
    _emailCtrl = TextEditingController(text: u?.email ?? '');
    _usernameCtrl = TextEditingController(text: u?.username ?? '');
    _phoneCtrl = TextEditingController(text: u?.phoneNumber ?? '');
    _birthDate = u?.birthDate;
    _profilePicture = u?.profilePicture;
    _isActive = u?.isActive ?? true;
    _loadRoles();
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _usernameCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _passwordConfirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRoles() async {
    try {
      final result = await _roleProvider.get(filter: {'pageSize': 100});
      if (!mounted) return;
      setState(() {
        _allRoles = result.items;
        if (_isEditing) {
          _selectedRoleIds = _allRoles
              .where((r) => widget.user!.roles.contains(r.name))
              .map((r) => r.id)
              .toSet();
        }
      });
    } finally {
      if (mounted) setState(() => _isLoadingRoles = false);
    }
  }

  Future<void> _pickPicture() async {
    final result = await FilePicker.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final bytes = result?.files.single.bytes;
    if (bytes == null) return;

    setState(() {
      _profilePicture = base64Encode(bytes);
      _pictureTouched = true;
    });
  }

  void _removePicture() {
    setState(() {
      _profilePicture = null;
      _pictureTouched = true;
    });
  }

  Future<void> _pickBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(2000),
      firstDate: DateTime(1900, 1, 2),
      lastDate: DateTime.now().subtract(const Duration(days: 1)),
    );
    if (picked == null) return;
    setState(() {
      _birthDate = picked;
      _birthDateTouched = true;
    });
  }

  void _clearBirthDate() {
    setState(() {
      _birthDate = null;
      _birthDateTouched = true;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      if (_isEditing) {
        final request = <String, dynamic>{
          'firstName': _firstNameCtrl.text.trim(),
          'lastName': _lastNameCtrl.text.trim(),
          'email': _emailCtrl.text.trim(),
          'username': _usernameCtrl.text.trim(),
          // prazan string = obriši telefon
          'phoneNumber': _phoneCtrl.text.trim(),
          'isActive': _isActive,
          'roleIds': _selectedRoleIds.toList(),
        };

        if (_pictureTouched) {
          // prazan string = obriši sliku
          request['profilePicture'] = _profilePicture ?? '';
        }
        if (_birthDateTouched) {
          if (_birthDate == null) {
            request['clearBirthDate'] = true;
          } else {
            request['birthDate'] = _birthDate!.toIso8601String();
          }
        }
        if (_passwordCtrl.text.isNotEmpty) {
          request['password'] = _passwordCtrl.text;
          request['passwordConfirmation'] = _passwordConfirmCtrl.text;
        }

        await _userProvider.update(widget.user!.id, request);
      } else {
        final request = <String, dynamic>{
          'firstName': _firstNameCtrl.text.trim(),
          'lastName': _lastNameCtrl.text.trim(),
          'email': _emailCtrl.text.trim(),
          'username': _usernameCtrl.text.trim(),
          'password': _passwordCtrl.text,
          'passwordConfirmation': _passwordConfirmCtrl.text,
          'roleIds': _selectedRoleIds.toList(),
        };
        if (_phoneCtrl.text.trim().isNotEmpty) {
          request['phoneNumber'] = _phoneCtrl.text.trim();
        }
        if (_birthDate != null) {
          request['birthDate'] = _birthDate!.toIso8601String();
        }
        if (_profilePicture != null) {
          request['profilePicture'] = _profilePicture;
        }

        await _userProvider.insert(request);
      }

      if (mounted) Navigator.pop(context, true);
    } on ApiClientException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (_) {
      setState(
        () => _errorMessage = 'Nešto se desilo, molimo pokušajte kasnije.',
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Izmijeni korisnika' : 'Novi korisnik'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildPictureRow(),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _firstNameCtrl,
                  decoration: const InputDecoration(labelText: 'Ime'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Obavezno' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _lastNameCtrl,
                  decoration: const InputDecoration(labelText: 'Prezime'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Obavezno' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Obavezno';
                    if (!v.contains('@')) return 'Neispravan email';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _usernameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Korisničko ime',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Obavezno';
                    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(v.trim())) {
                      return 'Samo slova, brojevi i _';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Telefon (ostavi prazno da obrišeš)',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    if (!RegExp(r'^\+?[0-9\s\-]+$').hasMatch(v.trim())) {
                      return 'Neispravan format broja';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _buildBirthDateRow(),
                const SizedBox(height: 16),
                _buildPasswordSection(),
                if (_isEditing) ...[
                  const SizedBox(height: 4),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Aktivan'),
                    value: _isActive,
                    onChanged: (v) => setState(() => _isActive = v),
                  ),
                ],
                const SizedBox(height: 8),
                const Text(
                  'Role',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                if (_isLoadingRoles)
                  const LinearProgressIndicator()
                else
                  Wrap(
                    spacing: 8,
                    children: _allRoles.map((role) {
                      final selected = _selectedRoleIds.contains(role.id);
                      return FilterChip(
                        label: Text(role.name),
                        selected: selected,
                        onSelected: (v) => setState(() {
                          if (v) {
                            _selectedRoleIds.add(role.id);
                          } else {
                            _selectedRoleIds.remove(role.id);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: Color(0xFFD64545),
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Otkaži'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Sačuvaj'),
        ),
      ],
    );
  }

  Widget _buildPictureRow() {
    return Row(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: _profilePicture == null || _profilePicture!.isEmpty
              ? Icon(Icons.person_outline, color: AppColors.muted, size: 32)
              : Image.memory(base64Decode(_profilePicture!), fit: BoxFit.cover),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OutlinedButton.icon(
              onPressed: _pickPicture,
              icon: const Icon(Icons.upload_outlined, size: 16),
              label: Text(
                _profilePicture == null ? 'Dodaj sliku' : 'Promijeni sliku',
              ),
            ),
            if (_profilePicture != null)
              TextButton.icon(
                onPressed: _removePicture,
                icon: const Icon(
                  Icons.delete_outline,
                  size: 16,
                  color: Color(0xFFD64545),
                ),
                label: const Text(
                  'Ukloni sliku',
                  style: TextStyle(color: Color(0xFFD64545)),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildBirthDateRow() {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: _pickBirthDate,
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'Datum rođenja'),
              child: Text(
                _birthDate == null
                    ? 'Nije postavljen'
                    : _dateFormat.format(_birthDate!),
                style: TextStyle(
                  color: _birthDate == null ? AppColors.muted : AppColors.ink,
                ),
              ),
            ),
          ),
        ),
        if (_birthDate != null)
          IconButton(
            icon: const Icon(Icons.clear, size: 18),
            onPressed: _clearBirthDate,
            tooltip: 'Obriši datum',
          ),
      ],
    );
  }

  Widget _buildPasswordSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _isEditing
              ? 'Nova lozinka (ostavi prazno da ne mijenjaš)'
              : 'Lozinka',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _passwordCtrl,
          obscureText: true,
          decoration: InputDecoration(
            labelText: _isEditing ? 'Nova lozinka' : 'Lozinka',
          ),
          validator: (v) {
            if (!_isEditing) {
              return (v == null || v.length < 6) ? 'Minimum 6 karaktera' : null;
            }
            if (v != null && v.isNotEmpty && v.length < 6) {
              return 'Minimum 6 karaktera';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _passwordConfirmCtrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Potvrda lozinke'),
          validator: (v) {
            if (!_isEditing || _passwordCtrl.text.isNotEmpty) {
              if (v != _passwordCtrl.text) return 'Lozinke se ne poklapaju';
            }
            return null;
          },
        ),
      ],
    );
  }
}
