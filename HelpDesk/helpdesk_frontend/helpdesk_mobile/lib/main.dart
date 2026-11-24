import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:helpdesk_mobile/layout/app_shell.dart';
import 'providers/session_manager.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';
import 'screens/register_screen.dart';
import 'screens/forgot_password_screen.dart';

final GlobalKey<NavigatorState> globalNavigatorKey =
    GlobalKey<NavigatorState>();

void main() {
  ApiConfig.baseUrl = const String.fromEnvironment(
    "BASE_URL",
    defaultValue: "http://10.0.2.2:5253",
  );
  ApiConfig.onSessionExpired = () =>
      SessionManager().triggerSessionExpiredFlow();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: globalNavigatorKey,
      title: 'HelpDesk',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: '/login',
      routes: {
        '/login': (_) => const LoginScreen(),
        '/home': (_) => const AppShell(),
        '/register': (_) => const RegisterScreen(),
        '/forgot-password': (_) => const ForgotPasswordScreen(),
      },
    );
  }
}
