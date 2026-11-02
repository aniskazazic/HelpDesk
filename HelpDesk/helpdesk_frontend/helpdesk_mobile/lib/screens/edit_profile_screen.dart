import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/auth_scaffold.dart' show AuthErrorBox;
import '../../widgets/user_avatar.dart';

class EditProfileScreen extends StatefulWidget {
  final User user;
  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static final _dateFormat = DateFormat('dd.MM.yyyy');

  final _formKey = GlobalKey<FormState>();
  final _provider = UserProvider();

  late final TextEditingController _firstNameCtrl;
  late final TextEditingController _lastNameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _phoneCtrl;
  final _birthDateCtrl = TextEditingController();

  DateTime? _birthDate;
  bool _birthDateTouched = false;
  String? _picture; // base64 bez data: prefiksa
  bool _pictureTouched = false;
  bool _isProcessingPicture = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    _firstNameCtrl = TextEditingController(text: u.firstName);
    _lastNameCtrl = TextEditingController(text: u.lastName);
    _emailCtrl = TextEditingController(text: u.email);
    _usernameCtrl = TextEditingController(text: u.username);
    _phoneCtrl = TextEditingController(text: u.phoneNumber ?? '');
    _birthDate = u.birthDate;
    _birthDateCtrl.text = u.birthDate == null
        ? ''
        : _dateFormat.format(u.birthDate!);
    _picture = u.profilePicture;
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
    ]) {
      c.dispose();
    }
    super.dispose();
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

      await _provider.update(widget.user.id, request);
      final fresh = await _provider.getMe(); // sa rolama i svježim podacima

      if (!mounted) return;
      AppSnackBar.showSuccess(context, 'Profil je ažuriran.');
      Navigator.pop(context, fresh);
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

  @override
  Widget build(BuildContext context) {
    final fullName = '${widget.user.firstName} ${widget.user.lastName}';

    return Scaffold(
      appBar: AppBar(title: const Text('Uredi profil')),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: SizedBox(
                  width: 104,
                  height: 104,
                  child: Stack(
                    children: [
                      UserAvatar(
                        base64Picture: _picture,
                        name: fullName,
                        radius: 52,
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
              ),
              if (_picture != null && _picture!.isNotEmpty)
                Center(
                  child: TextButton.icon(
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
                ),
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
                  'Telefon (prazno = ukloni)',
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
                    : const Text('Sačuvaj promjene'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
