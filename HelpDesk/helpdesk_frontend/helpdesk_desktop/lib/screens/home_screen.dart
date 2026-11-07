import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:helpdesk_desktop/screens/dashboard_screen.dart';
import 'package:helpdesk_desktop/screens/ticket_list_screen.dart';
import 'package:helpdesk_desktop/screens/category_list_screen.dart';
import 'package:helpdesk_desktop/screens/user_list_screen.dart';
import 'package:helpdesk_desktop/screens/statistics_screen.dart';
import 'package:helpdesk_desktop/screens/profile_screen.dart';
import '../layout/app_shell.dart';
import '../providers/session_manager.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _appShellKey = GlobalKey<AppShellState>();

  @override
  Widget build(BuildContext context) {
    final isAdmin = AuthProvider.isAdmin;

    final sections = <NavSection>[
      NavSection(
        title: 'Pregled',
        entries: [
          NavEntry(
            icon: Icons.dashboard_outlined,
            label: 'Dashboard',
            page: const DashboardScreen(),
          ),
          NavEntry(
            icon: Icons.confirmation_number_outlined,
            label: 'Tiketi',
            page: const TicketListScreen(),
          ),
        ],
      ),
      // Category i User endpoint-i su Admin-only na backendu — Agent ih ne vidi u navigaciji.
      if (isAdmin)
        NavSection(
          title: 'Administracija',
          entries: [
            NavEntry(
              icon: Icons.category_outlined,
              label: 'Kategorije',
              page: const CategoryListScreen(),
            ),
            NavEntry(
              icon: Icons.people_outline,
              label: 'Korisnici',
              page: const UserListScreen(),
            ),
            NavEntry(
              icon: Icons.bar_chart_outlined,
              label: 'Statistika',
              page: const StatisticsScreen(),
            ),
          ],
        ),
      NavSection(
        title: 'Račun',
        entries: [
          NavEntry(
            icon: Icons.person_outline,
            label: 'Moj profil',
            page: ProfileScreen(
              onUserLoaded: (user) =>
                  _appShellKey.currentState?.updateProfile(user),
              onProfileSaved: (user) => _appShellKey.currentState
                  ?.updateProfile(user, returnToDashboard: true),
            ),
          ),
        ],
      ),
    ];

    return AppShell(
      key: _appShellKey,
      sections: sections,
      onLogout: () {
        SessionManager().stopSession();
        AuthProvider().logout();
        Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
      },
    );
  }
}
