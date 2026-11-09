import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/auth_scaffold.dart' show AuthErrorBox;
import '../../widgets/user_avatar.dart';

class UserFormScreen extends StatefulWidget {
  final User? user; // null = novi korisnik
  const UserFormScreen({super.key, this.user});

  @override
  State<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<UserFormScreen> {
  static final _dateFormat = DateFormat('dd.MM.yyyy');

  final _formKey = GlobalKey<FormState>();
  final _provider = UserProvider();
  final _roleProvider = RoleProvider();

  late final TextEditingController _firstNameCtrl;
  late final TextEditingController _lastNameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _phoneCtrl;
  final _birthDateCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  DateTime? _birthDate;
  bool _birthDateTouched = false;
  String? _picture;
  bool _pictureTouched = false;
  bool _isProcessingPicture = false;
  late bool _isActive;

  List<Role> _allRoles = [];
  Set<int> _selectedRoleIds = {};
  bool _isLoadingRoles = true;
  bool _rolesLoaded = false;
  String? _rolesError;

  bool _obscure = true;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.user != null;
  bool get _isSelf =>
      _isEditing && widget.user!.id == AuthProvider.currentUserId;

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
    _birthDateCtrl.text = u?.birthDate == null
        ? ''
        : _dateFormat.format(u!.birthDate!);
    _picture = u?.profilePicture;
    _isActive = u?.isActive ?? true;
    _loadRoles();
  }

  @override
  void dispose() {
    for (final c in [
      _firstNameCtrl,
      _lastNameCtrl,
      _emailCtrl,
      _usernameCtrl,
      _phoneCtrl,
      _birthDateCtrl,
      _passwordCtrl,
      _confirmCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadRoles() async {
    setState(() {
      _isLoadingRoles = true;
      _rolesError = null;
    });
    try {
      final result = await _roleProvider.get(filter: {'pageSize': 100});
      if (!mounted) return;
      setState(() {
        _allRoles = result.items;
        _rolesLoaded = true;
        if (_isEditing) {
          _selectedRoleIds = _allRoles
              .where((r) => widget.user!.roles.contains(r.name))
              .map((r) => r.id)
              .toSet();
        }
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _rolesError = e is ApiClientException
              ? e.message
              : 'Role nije moguće učitati.',
        );
      }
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

    setState(() => _isProcessingPicture = true);
    try {
      final base64 = await ImageHelper.toAvatarBase64(bytes);
      if (!mounted) return;
      setState(() {
        _picture = base64;
        _pictureTouched = true;
      });
    } on FormatException catch (e) {
      if (mounted) AppSnackBar.showError(context, e.message);
    } catch (_) {
      if (mounted) AppSnackBar.showError(context, 'Slika se ne može obraditi.');
    } finally {
      if (mounted) setState(() => _isProcessingPicture = false);
    }
  }

  void _removePicture() {
    setState(() {
      _picture = null;
      _pictureTouched = true;
    });
  }

  Future<void> _pickBirthDate() async {
    FocusScope.of(context).unfocus();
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
      _birthDateCtrl.text = _dateFormat.format(picked);
    });
  }

  void _clearBirthDate() {
    setState(() {
      _birthDate = null;
      _birthDateTouched = true;
      _birthDateCtrl.clear();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final request = <String, dynamic>{
        'firstName': _firstNameCtrl.text.trim(),
        'lastName': _lastNameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'username': _usernameCtrl.text.trim(),
      };
      // Role šaljemo samo ako su uspješno učitane: prazna lista bi na
      // backendu obrisala sve role korisnika.
      if (_rolesLoaded) request['roleIds'] = _selectedRoleIds.toList();

      if (_isEditing) {
        // prazan string = obriši telefon
        request['phoneNumber'] = _phoneCtrl.text.trim();
        request['isActive'] = _isActive;
        if (_pictureTouched) {
          // prazan string = obriši sliku
          request['profilePicture'] = _picture ?? '';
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
          request['passwordConfirmation'] = _confirmCtrl.text;
        }
        await _provider.update(widget.user!.id, request);
      } else {
        request['password'] = _passwordCtrl.text;
        request['passwordConfirmation'] = _confirmCtrl.text;
        if (_phoneCtrl.text.trim().isNotEmpty) {
          request['phoneNumber'] = _phoneCtrl.text.trim();
        }
        if (_birthDate != null) {
          request['birthDate'] = _birthDate!.toIso8601String();
        }
        if (_picture != null) request['profilePicture'] = _picture;
        await _provider.insert(request);
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e is ApiClientException
              ? e.message
              : 'Nešto se desilo, molimo pokušajte kasnije.';
        });
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  InputDecoration _dec(String label, IconData icon, {Widget? suffix}) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.muted),
        suffixIcon: suffix,
      );

  Widget _visibilityToggle() => IconButton(
    icon: Icon(
      _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      color: AppColors.muted,
    ),
    onPressed: () => setState(() => _obscure = !_obscure),
  );

  @override
  Widget build(BuildContext context) {
    final fullName =
        '${widget.user?.firstName ?? ''} ${widget.user?.lastName ?? ''}';

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Izmijeni korisnika' : 'Novi korisnik'),
      ),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildPicture(fullName),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _firstNameCtrl,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _dec('Ime', Icons.person_outline),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Obavezno' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _lastNameCtrl,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _dec('Prezime', Icons.badge_outlined),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Obavezno' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: _dec('Email', Icons.mail_outline),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Obavezno polje';
                  if (!RegExp(
                    r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                  ).hasMatch(v.trim())) {
                    return 'Neispravan email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _usernameCtrl,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: _dec(
                  'Korisničko ime',
                  Icons.alternate_email_outlined,
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Obavezno polje';
                  if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(v.trim())) {
                    return 'Samo slova, brojevi i _';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: _dec(
                  _isEditing
                      ? 'Telefon (prazno = ukloni)'
                      : 'Telefon (opcionalno)',
                  Icons.phone_outlined,
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  if (!RegExp(r'^\+?[0-9\s\-]+$').hasMatch(v.trim())) {
                    return 'Neispravan format broja';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _birthDateCtrl,
                readOnly: true,
                onTap: _pickBirthDate,
                decoration: _dec(
                  'Datum rođenja',
                  Icons.cake_outlined,
                  suffix: _birthDate == null
                      ? const Icon(
                          Icons.calendar_today_outlined,
                          color: AppColors.muted,
                          size: 20,
                        )
                      : IconButton(
                          icon: const Icon(Icons.close, color: AppColors.muted),
                          onPressed: _clearBirthDate,
                        ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _isEditing
                    ? 'Nova lozinka (ostavite prazno da ne mijenjate)'
                    : 'Lozinka',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: _obscure,
                textInputAction: TextInputAction.next,
                decoration: _dec(
                  _isEditing ? 'Nova lozinka' : 'Lozinka',
                  Icons.lock_outline,
                  suffix: _visibilityToggle(),
                ),
                validator: (v) {
                  if (!_isEditing) {
                    return (v == null || v.length < 6)
                        ? 'Minimum 6 karaktera'
                        : null;
                  }
                  if (v != null && v.isNotEmpty && v.length < 6) {
                    return 'Minimum 6 karaktera';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirmCtrl,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                decoration: _dec('Potvrda lozinke', Icons.lock_reset_outlined),
                validator: (v) {
                  if (!_isEditing || _passwordCtrl.text.isNotEmpty) {
                    if (v != _passwordCtrl.text) {
                      return 'Lozinke se ne poklapaju';
                    }
                  }
                  return null;
                },
              ),
              if (_isEditing) ...[
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Aktivan'),
                  value: _isActive,
                  activeThumbColor: AppColors.ink,
                  activeTrackColor: AppColors.amber,
                  onChanged: _isSelf
                      ? null
                      : (v) => setState(() => _isActive = v),
                ),
              ],
              const SizedBox(height: 12),
              const Text('Role', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              _buildRoles(),
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                AuthErrorBox(message: _errorMessage!),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: (_isSaving || _isProcessingPicture) ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.ink,
                        ),
                      )
                    : Text(_isEditing ? 'Sačuvaj promjene' : 'Dodaj korisnika'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPicture(String fullName) {
    return Column(
      children: [
        SizedBox(
          width: 104,
          height: 104,
          child: Stack(
            children: [
              UserAvatar(base64Picture: _picture, name: fullName, radius: 52),
              if (_isProcessingPicture)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.35),
                    ),
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Material(
                  color: AppColors.amber,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _isProcessingPicture ? null : _pickPicture,
                    child: const Padding(
                      padding: EdgeInsets.all(9),
                      child: Icon(
                        Icons.photo_camera_outlined,
                        size: 20,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_picture != null && _picture!.isNotEmpty)
          TextButton.icon(
            onPressed: _removePicture,
            icon: const Icon(
              Icons.delete_outline,
              size: 18,
              color: Color(0xFFD64545),
            ),
            label: const Text(
              'Ukloni sliku',
              style: TextStyle(color: Color(0xFFD64545)),
            ),
          ),
      ],
    );
  }

  Widget _buildRoles() {
    if (_isLoadingRoles) return const LinearProgressIndicator();

    if (_rolesError != null) {
      return Row(
        children: [
          Expanded(
            child: Text(
              _rolesError!,
              style: const TextStyle(color: Color(0xFFD64545), fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: _loadRoles,
            child: const Text('Pokušaj ponovo'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _allRoles.map((role) {
            final selected = _selectedRoleIds.contains(role.id);
            return FilterChip(
              label: Text(role.name),
              selected: selected,
              showCheckmark: false,
              backgroundColor: AppColors.white,
              selectedColor: AppColors.amber.withValues(alpha: 0.25),
              side: BorderSide(
                color: selected ? AppColors.amber : AppColors.border,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              labelStyle: TextStyle(
                color: selected ? AppColors.ink : AppColors.muted,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
              onSelected: _isSelf
                  ? null
                  : (v) => setState(() {
                      if (v) {
                        _selectedRoleIds.add(role.id);
                      } else {
                        _selectedRoleIds.remove(role.id);
                      }
                    }),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Text(
          _isSelf
              ? 'Ne možete mijenjati vlastite role ni status aktivnosti.'
              : 'Ako ne odaberete nijednu rolu, korisnik dobija rolu User.',
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    );
  }
}
