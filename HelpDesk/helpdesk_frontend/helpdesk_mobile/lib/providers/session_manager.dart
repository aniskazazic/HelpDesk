import 'dart:async';
import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../main.dart'; // globalNavigatorKey

class SessionManager with WidgetsBindingObserver {
  static final SessionManager _instance = SessionManager._internal();
  factory SessionManager() => _instance;
  SessionManager._internal();

  Timer? _expirationTimer;
  bool _isPopupShowing = false;
  Completer<bool>? _refreshCompleter;
  bool _isObserving = false;

  final AuthProvider _authProvider = AuthProvider();

  void startSession(String accessToken) {
    if (!_isObserving) {
      WidgetsBinding.instance.addObserver(this);
      _isObserving = true;
    }
    _scheduleExpirationTimer(accessToken);
  }

  void stopSession() {
    if (_isObserving) {
      WidgetsBinding.instance.removeObserver(this);
      _isObserving = false;
    }
    _expirationTimer?.cancel();
  }

  void _scheduleExpirationTimer(String token) {
    _expirationTimer?.cancel();
    try {
      final exp = JwtDecoderHelper.expirationDate(token);
      final wait = exp.difference(DateTime.now()) - const Duration(seconds: 5);
      if (wait.isNegative) {
        triggerSessionExpiredFlow();
      } else {
        _expirationTimer = Timer(wait, triggerSessionExpiredFlow);
      }
    } catch (_) {}
  }

  /// Registruj se kao ApiConfig.onSessionExpired u main.dart.
  Future<bool> triggerSessionExpiredFlow() async {
    if (_isPopupShowing) return _refreshCompleter!.future;

    _isPopupShowing = true;
    _refreshCompleter = Completer<bool>();
    _expirationTimer?.cancel();

    final renewed = await _authProvider.renewSession();

    if (renewed) {
      _isPopupShowing = false;
      _refreshCompleter!.complete(true);
      _scheduleExpirationTimer(AuthProvider.accessToken!);
      return true;
    }

    // Refresh nije uspio (refresh token istekao) → traži ponovnu prijavu.
    final context = globalNavigatorKey.currentContext;
    if (context != null) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Sesija je istekla'),
          content: const Text('Molimo prijavite se ponovo.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _authProvider.logout();
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (r) => false,
                );
              },
              child: const Text('Prijavi se ponovo'),
            ),
          ],
        ),
      );
    }

    _isPopupShowing = false;
    _refreshCompleter!.complete(false);
    return false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final token = AuthProvider.accessToken;
      if (token != null) _scheduleExpirationTimer(token);
    }
  }
}
