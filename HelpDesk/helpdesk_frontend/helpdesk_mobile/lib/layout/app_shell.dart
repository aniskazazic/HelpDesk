import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../screens/profile_screen.dart';
import '../screens/new_ticket_screen.dart';
import '../screens/ticket_list_screen.dart';
import '../widgets/placeholder_screen.dart';

class _TabItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget screen;

  const _TabItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.screen,
  });
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _ticketListKey = GlobalKey<TicketListScreenState>();
  late final List<_TabItem> _tabs = _buildTabs();
  late final int _ticketsTabIndex = AuthProvider.isAdmin ? 1 : 0;
  int _index = 0;

  void _onTicketCreated() {
    setState(() => _index = _ticketsTabIndex);
    _ticketListKey.currentState?.refresh();
  }

  void _returnToDashboard() {
    final dashboardIndex = _tabs.indexWhere((tab) => tab.label == 'Dashboard');
    if (dashboardIndex >= 0) setState(() => _index = dashboardIndex);
  }

  List<_TabItem> _buildTabs() {
    final newTicket = _TabItem(
      label: 'Novi tiket',
      icon: Icons.add_circle_outline,
      selectedIcon: Icons.add_circle,
      screen: NewTicketScreen(onCreated: _onTicketCreated),
    );
    final profile = _TabItem(
      label: 'Profil',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      screen: ProfileScreen(onProfileSaved: _returnToDashboard),
    );

    if (AuthProvider.isAdmin) {
      return [
        const _TabItem(
          label: 'Dashboard',
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard,
          screen: PlaceholderScreen(
            title: 'Dashboard',
            icon: Icons.dashboard_outlined,
            description: 'Statistika tiketa stiže u kasnijem koraku.',
          ),
        ),
        _TabItem(
          label: 'Tiketi',
          icon: Icons.confirmation_number_outlined,
          selectedIcon: Icons.confirmation_number,
          screen: TicketListScreen(key: _ticketListKey, title: 'Tiketi'),
        ),
        newTicket,
        const _TabItem(
          label: 'Korisnici',
          icon: Icons.group_outlined,
          selectedIcon: Icons.group,
          screen: PlaceholderScreen(
            title: 'Korisnici',
            icon: Icons.group_outlined,
            description: 'Upravljanje korisnicima stiže u kasnijem koraku.',
          ),
        ),
        profile,
      ];
    }

    if (AuthProvider.isAgent) {
      return [
        _TabItem(
          label: 'Dodijeljeni',
          icon: Icons.assignment_ind_outlined,
          selectedIcon: Icons.assignment_ind,
          screen: TicketListScreen(
            key: _ticketListKey,
            title: 'Dodijeljeni tiketi',
          ),
        ),
        newTicket,
        profile,
      ];
    }

    return [
      _TabItem(
        label: 'Moji tiketi',
        icon: Icons.confirmation_number_outlined,
        selectedIcon: Icons.confirmation_number,
        screen: TicketListScreen(key: _ticketListKey, title: 'Moji tiketi'),
      ),
      newTicket,
      profile,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: _tabs.map((t) => t.screen).toList(),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFE3E6EB))),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: _tabs
              .map(
                (t) => NavigationDestination(
                  icon: Icon(t.icon),
                  selectedIcon: Icon(t.selectedIcon),
                  label: t.label,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
