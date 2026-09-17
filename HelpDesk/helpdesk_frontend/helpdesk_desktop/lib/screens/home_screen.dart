import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:helpdesk_desktop/screens/dashboard_screen.dart';
import 'package:helpdesk_desktop/screens/ticket_list_screen.dart';
import 'package:helpdesk_desktop/screens/category_list_screen.dart';
import 'package:helpdesk_desktop/screens/user_list_screen.dart';
import 'package:helpdesk_desktop/screens/statistics_screen.dart';
import '../layout/app_shell.dart';
/*
import 'dashboard/dashboard_screen.dart';
import 'tickets/ticket_list_screen.dart';
import 'categories/category_list_screen.dart';
import 'users/user_list_screen.dart';
import 'statistics/statistics_screen.dart';
*/

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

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
    ];

    return AppShell(
      sections: sections,
      onLogout: () {
        AuthProvider().logout();
        Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
      },
    );
  }
}
