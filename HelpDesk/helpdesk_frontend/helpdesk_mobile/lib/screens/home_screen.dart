import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../providers/session_manager.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _logout(BuildContext context) {
    SessionManager().stopSession();
    AuthProvider().logout();
    Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HelpDesk'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Odjava',
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${AuthProvider.currentUserFirstName ?? ''} '
              '${AuthProvider.currentUserLastName ?? ''}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text('Role: ${AuthProvider.currentUserRoles.join(', ')}'),
            Text('Id: ${AuthProvider.currentUserId}'),
          ],
        ),
      ),
    );
  }
}
