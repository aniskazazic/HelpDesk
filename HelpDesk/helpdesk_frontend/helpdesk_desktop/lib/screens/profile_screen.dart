import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/user_avatar.dart';

class ProfileScreen extends StatefulWidget {
  final ValueChanged<User>? onUserLoaded;
  final ValueChanged<User>? onProfileSaved;

  const ProfileScreen({super.key, this.onUserLoaded, this.onProfileSaved});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static final _dateFormat = DateFormat('dd.MM.yyyy');

  final _provider = UserProvider();
  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _currentPwCtrl = TextEditingController();
  final _newPwCtrl = TextEditingController();
  final _confirmPwCtrl = TextEditingController();

  User? _user;
  bool _isLoading = true;
  String? _loadError;

  DateTime? _birthDate;
  bool _birthDateTouched = false;
  String? _picture;
  bool _pictureTouched = false;
  bool _isProcessingPicture = false;
  bool _isSavingProfile = false;
  String? _profileError;

  bool _isChangingPassword = false;
  String? _passwordError;
  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _firstNameCtrl,
      _lastNameCtrl,
      _emailCtrl,
      _usernameCtrl,
      _phoneCtrl,
      _currentPwCtrl,
      _newPwCtrl,
      _confirmPwCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String _messageFor(Object e) => e is ApiClientException
      ? e.message
      : 'Nešto se desilo, molimo pokušajte kasnije.';

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final user = await _provider.getMe();
      if (mounted) {
        _fillFrom(user);
        widget.onUserLoaded?.call(user);
      }
    } catch (e) {
      if (mounted) setState(() => _loadError = _messageFor(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _fillFrom(User user) {
    setState(() {
      _user = user;
      _firstNameCtrl.text = user.firstName;
      _lastNameCtrl.text = user.lastName;
      _emailCtrl.text = user.email;
      _usernameCtrl.text = user.username;
      _phoneCtrl.text = user.phoneNumber ?? '';
      _birthDate = user.birthDate;
      _birthDateTouched = false;
      _picture = user.profilePicture;
      _pictureTouched = false;
      _profileError = null;
    });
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

  Future<void> _saveProfile() async {
    if (!_profileFormKey.currentState!.validate()) return;

    setState(() {
      _isSavingProfile = true;
      _profileError = null;
    });

    try {
      final request = <String, dynamic>{
        'firstName': _firstNameCtrl.text.trim(),
        'lastName': _lastNameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'username': _usernameCtrl.text.trim(),
        // prazan string = obriši telefon
        'phoneNumber': _phoneCtrl.text.trim(),
      };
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

      await _provider.update(_user!.id, request);
      final fresh = await _provider.getMe();
      if (!mounted) return;
      _fillFrom(fresh);
      AppSnackBar.showSuccess(context, 'Profil je ažuriran.');
      widget.onProfileSaved?.call(fresh);
    } catch (e) {
      if (mounted) setState(() => _profileError = _messageFor(e));
    } finally {
      if (mounted) setState(() => _isSavingProfile = false);
    }
  }

  Future<void> _changePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;

    setState(() {
      _isChangingPassword = true;
      _passwordError = null;
    });

    try {
      await _provider.changePassword(
        UserPasswordChangeRequest(
          password: _currentPwCtrl.text,
          newPassword: _newPwCtrl.text,
          confirmNewPassword: _confirmPwCtrl.text,
        ),
      );
      if (!mounted) return;
      _currentPwCtrl.clear();
      _newPwCtrl.clear();
      _confirmPwCtrl.clear();
      _passwordFormKey.currentState?.reset();
      AppSnackBar.showSuccess(context, 'Lozinka je promijenjena.');
    } catch (e) {
      if (mounted) setState(() => _passwordError = _messageFor(e));
    } finally {
      if (mounted) setState(() => _isChangingPassword = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_user == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _loadError ?? 'Profil nije moguće učitati.',
              style: const TextStyle(color: Color(0xFFD64545)),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _load,
              child: const Text('Pokušaj ponovo'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Moj profil',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: SingleChildScrollView(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    children: [
                      _buildProfileCard(),
                      const SizedBox(height: 24),
                      _buildPasswordCard(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _buildProfileCard() {
    final user = _user!;
    final fullName = '${user.firstName} ${user.lastName}';

    return _card(
      child: Form(
        key: _profileFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Stack(
                  children: [
                    UserAvatar(
                      base64Picture: _picture,
                      name: fullName,
                      radius: 40,
                    ),
                    if (_isProcessingPicture)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.35),
                          ),
                          child: const Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fullName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '@${user.username} · ${user.roles.join(', ')}',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: _isProcessingPicture
                                ? null
                                : _pickPicture,
                            icon: const Icon(Icons.upload_outlined, size: 16),
                            label: Text(
                              (_picture == null || _picture!.isEmpty)
                                  ? 'Dodaj sliku'
                                  : 'Promijeni sliku',
                            ),
                          ),
                          if (_picture != null && _picture!.isNotEmpty)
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
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _firstNameCtrl,
                    decoration: const InputDecoration(labelText: 'Ime'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Obavezno' : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _lastNameCtrl,
                    decoration: const InputDecoration(labelText: 'Prezime'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Obavezno' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _emailCtrl,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Obavezno';
                      if (!v.contains('@')) return 'Neispravan email';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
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
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _phoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Telefon (prazno = ukloni)',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      if (!RegExp(r'^\+?[0-9\s\-]+$').hasMatch(v.trim())) {
                        return 'Neispravan format broja';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(child: _buildBirthDateField()),
              ],
            ),
            if (_profileError != null) ...[
              const SizedBox(height: 16),
              Text(
                _profileError!,
                style: const TextStyle(color: Color(0xFFD64545), fontSize: 13),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _isSavingProfile ? null : () => _fillFrom(_user!),
                  child: const Text('Poništi izmjene'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: (_isSavingProfile || _isProcessingPicture)
                      ? null
                      : _saveProfile,
                  child: _isSavingProfile
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Sačuvaj promjene'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBirthDateField() {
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

  Widget _buildPasswordCard() {
    return _card(
      child: Form(
        key: _passwordFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Promjena lozinke',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _currentPwCtrl,
                    obscureText: _obscureCurrentPassword,
                    decoration: _passwordDecoration(
                      'Trenutna lozinka',
                      _obscureCurrentPassword,
                      () => setState(
                        () =>
                            _obscureCurrentPassword = !_obscureCurrentPassword,
                      ),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Obavezno' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _newPwCtrl,
                    obscureText: _obscureNewPassword,
                    decoration: _passwordDecoration(
                      'Nova lozinka',
                      _obscureNewPassword,
                      () => setState(
                        () => _obscureNewPassword = !_obscureNewPassword,
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 6)
                        ? 'Minimum 6 karaktera'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirmPwCtrl,
                    obscureText: _obscureConfirmPassword,
                    decoration: _passwordDecoration(
                      'Potvrda nove lozinke',
                      _obscureConfirmPassword,
                      () => setState(
                        () =>
                            _obscureConfirmPassword = !_obscureConfirmPassword,
                      ),
                    ),
                    validator: (v) =>
                        v != _newPwCtrl.text ? 'Lozinke se ne poklapaju' : null,
                  ),
                ],
              ),
            ),
            if (_passwordError != null) ...[
              const SizedBox(height: 16),
              Text(
                _passwordError!,
                style: const TextStyle(color: Color(0xFFD64545), fontSize: 13),
              ),
            ],
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: _isChangingPassword ? null : _changePassword,
                child: _isChangingPassword
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Promijeni lozinku'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _passwordDecoration(
    String label,
    bool obscure,
    VoidCallback onToggle,
  ) => InputDecoration(
    labelText: label,
    suffixIcon: IconButton(
      tooltip: obscure ? 'Prikaži lozinku' : 'Sakrij lozinku',
      onPressed: onToggle,
      icon: Icon(
        obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
    ),
  );
}
