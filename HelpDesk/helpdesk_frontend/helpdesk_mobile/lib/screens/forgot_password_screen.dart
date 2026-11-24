import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_scaffold.dart';

enum _ResetStep { email, reset }

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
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
  bool _obscure = true;
  bool _obscureConfirm = true;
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
    FocusScope.of(context).unfocus();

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
          () => _errorMessage =
              'Nije moguće spojiti se na server. Provjerite vezu i pokušajte ponovo.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!_resetFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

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
      if (mounted) await _showSuccessDialog();
    } on ApiClientException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Nije moguće spojiti se na server. Provjerite vezu i pokušajte ponovo.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showSuccessDialog() {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: Color(0xFFE3F5EC),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Color(0xFF2E9E6B),
                size: 36,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Lozinka je promijenjena',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sada se možete prijaviti novom lozinkom.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (r) => false,
                );
              },
              child: const Text('Idi na prijavu'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _spinner() => const SizedBox(
    width: 20,
    height: 20,
    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.ink),
  );

  @override
  Widget build(BuildContext context) {
    final isEmailStep = _step == _ResetStep.email;

    return AuthScaffold(
      title: 'Zaboravljena lozinka',
      subtitle: isEmailStep
          ? 'Poslat ćemo vam kod za reset'
          : 'Unesite kod iz maila i novu lozinku',
      compact: true,
      showBack: true,
      child: isEmailStep ? _buildEmailStep() : _buildResetStep(),
    );
  }

  // ---------------------------------------------------------------- korak 1

  Widget _buildEmailStep() {
    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Reset lozinke',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Unesite email adresu računa. Poslat ćemo vam 6-cifreni kod '
            'za promjenu lozinke.',
            style: TextStyle(color: AppColors.muted, fontSize: 14),
          ),
          const SizedBox(height: 28),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            onFieldSubmitted: (_) => _isLoading ? null : _sendCode(),
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.mail_outline, color: AppColors.muted),
            ),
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
            AuthErrorBox(message: _errorMessage!),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _isLoading ? null : _sendCode,
            child: _isLoading ? _spinner() : const Text('Pošalji kod'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _isLoading ? null : () => Navigator.pop(context),
            child: const Text(
              'Nazad na prijavu',
              style: TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- korak 2

  Widget _buildResetStep() {
    return Form(
      key: _resetFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_infoMessage != null) ...[
            _InfoBox(message: _infoMessage!),
            const SizedBox(height: 20),
          ],
          TextFormField(
            controller: _codeCtrl,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            textAlign: TextAlign.center,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
              fontSize: 24,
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
            obscureText: _obscure,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Nova lozinka',
              prefixIcon: const Icon(Icons.lock_outline, color: AppColors.muted),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.muted,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) =>
                (v == null || v.length < 6) ? 'Minimum 6 karaktera' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _confirmCtrl,
            obscureText: _obscureConfirm,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _isLoading ? null : _resetPassword(),
            decoration: InputDecoration(
              labelText: 'Potvrda nove lozinke',
              prefixIcon: const Icon(Icons.lock_outline, color: AppColors.muted),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.muted,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            validator: (v) =>
                v != _passwordCtrl.text ? 'Lozinke se ne poklapaju' : null,
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            AuthErrorBox(message: _errorMessage!),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _isLoading ? null : _resetPassword,
            child: _isLoading ? _spinner() : const Text('Promijeni lozinku'),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton(
                onPressed: (_isLoading || _secondsLeft > 0)
                    ? null
                    : () => _sendCode(isResend: true),
                child: Text(
                  _secondsLeft > 0
                      ? 'Pošalji ponovo ($_secondsLeft s)'
                      : 'Pošalji kod ponovo',
                  style: const TextStyle(fontWeight: FontWeight.w600),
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
                child: const Text(
                  'Promijeni email',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String message;
  const _InfoBox({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F5EC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFBFE3D0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.mark_email_read_outlined,
            color: Color(0xFF1F7A52),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFF1F7A52), fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
