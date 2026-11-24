import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../theme/app_theme.dart';

enum _ResetStep { email, reset }

/// Dijalog za reset lozinke (dva koraka). Zatvara se sa `true` kad je lozinka promijenjena.
class ForgotPasswordDialog extends StatefulWidget {
  const ForgotPasswordDialog({super.key});

  @override
  State<ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<ForgotPasswordDialog> {
  // isto kao pauza na backendu (60 s izmedju dva zahtjeva za isti racun)
  static const _resendSeconds = 60;

  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  _ResetStep _step = _ResetStep.email;
  bool _isLoading = false;
  String? _errorMessage;
  String? _infoMessage;

  Timer? _timer;
  int _secondsLeft = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _secondsLeft = _resendSeconds);

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          _secondsLeft = 0;
          t.cancel();
        }
      });
    });
  }

  Future<void> _sendCode({bool isResend = false}) async {
    if (!isResend && !_emailFormKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final email = _emailCtrl.text.trim();
      await AuthProvider().forgotPassword(ForgotPasswordRequest(email: email));

      if (!mounted) return;
      _startCooldown();
      setState(() {
        _step = _ResetStep.reset;
        _infoMessage = isResend
            ? 'Kod je ponovo poslan (ako račun postoji). Vrijedi 15 minuta.'
            : 'Ako račun s adresom $email postoji, poslali smo kod. '
                  'Kod vrijedi 15 minuta.';
      });
    } on ApiClientException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage = 'Nešto se desilo, molimo pokušajte kasnije.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!_resetFormKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await AuthProvider().resetPassword(
        ResetPasswordRequest(
          email: _emailCtrl.text.trim(),
          code: _codeCtrl.text.trim(),
          newPassword: _passwordCtrl.text,
          confirmNewPassword: _confirmCtrl.text,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiClientException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage = 'Nešto se desilo, molimo pokušajte kasnije.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _spinner() => const SizedBox(
    width: 18,
    height: 18,
    child: CircularProgressIndicator(strokeWidth: 2),
  );

  Widget _messageBox(String message, {required bool isError}) {
    final fg = isError ? const Color(0xFFA33333) : const Color(0xFF1F7A52);
    final bg = isError ? const Color(0xFFFDECEC) : const Color(0xFFE3F5EC);
    final br = isError ? const Color(0xFFF3C6C6) : const Color(0xFFBFE3D0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: br),
      ),
      child: Text(message, style: TextStyle(color: fg, fontSize: 13)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Zaboravljena lozinka',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Zatvori',
                    onPressed: _isLoading
                        ? null
                        : () => Navigator.pop(context, false),
                    icon: const Icon(Icons.close, color: AppColors.muted),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _step == _ResetStep.email
                    ? 'Unesite email adresu računa. Poslat ćemo vam 6-cifreni kod.'
                    : 'Unesite kod iz maila i novu lozinku.',
                style: const TextStyle(color: AppColors.muted, fontSize: 14),
              ),
              const SizedBox(height: 24),
              if (_step == _ResetStep.email)
                _buildEmailStep()
              else
                _buildResetStep(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmailStep() {
    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _emailCtrl,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Email'),
            onFieldSubmitted: (_) => _isLoading ? null : _sendCode(),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Obavezno polje';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
                return 'Neispravan email';
              }
              return null;
            },
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            _messageBox(_errorMessage!, isError: true),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _isLoading ? null : _sendCode,
            child: _isLoading ? _spinner() : const Text('Pošalji kod'),
          ),
        ],
      ),
    );
  }

  Widget _buildResetStep() {
    return Form(
      key: _resetFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_infoMessage != null) ...[
            _messageBox(_infoMessage!, isError: false),
            const SizedBox(height: 20),
          ],
          TextFormField(
            controller: _codeCtrl,
            autofocus: true,
            textAlign: TextAlign.center,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: 8,
            ),
            decoration: const InputDecoration(
              labelText: 'Kod iz maila',
              floatingLabelAlignment: FloatingLabelAlignment.center,
              counterText: '',
            ),
            validator: (v) => (v == null || !RegExp(r'^\d{6}$').hasMatch(v))
                ? 'Kod ima 6 cifara'
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Nova lozinka'),
            validator: (v) =>
                (v == null || v.length < 6) ? 'Minimum 6 karaktera' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _confirmCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Potvrda nove lozinke',
            ),
            onFieldSubmitted: (_) => _isLoading ? null : _resetPassword(),
            validator: (v) =>
                v != _passwordCtrl.text ? 'Lozinke se ne poklapaju' : null,
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            _messageBox(_errorMessage!, isError: true),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _isLoading ? null : _resetPassword,
            child: _isLoading ? _spinner() : const Text('Promijeni lozinku'),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: (_isLoading || _secondsLeft > 0)
                    ? null
                    : () => _sendCode(isResend: true),
                child: Text(
                  _secondsLeft > 0
                      ? 'Pošalji ponovo ($_secondsLeft s)'
                      : 'Pošalji kod ponovo',
                ),
              ),
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () => setState(() {
                        _step = _ResetStep.email;
                        _errorMessage = null;
                        _infoMessage = null;
                        _codeCtrl.clear();
                      }),
                style: TextButton.styleFrom(foregroundColor: AppColors.ink),
                child: const Text('Promijeni email'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
