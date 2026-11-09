import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:helpdesk_mobile/screens/admin_screen.dart';
import 'package:helpdesk_mobile/screens/dashboard_screen.dart';
import 'package:helpdesk_mobile/screens/new_ticket_screen.dart';
import 'package:helpdesk_mobile/screens/ticket_list_screen.dart';
import '../screens/profile_screen.dart';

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
  final _dashboardKey = GlobalKey<DashboardScreenState>();

  late final bool _hasDashboard = AuthProvider.isAdmin || AuthProvider.isAgent;
  late final List<_TabItem> _tabs = _buildTabs();
  // Dashboard (ako postoji) je uvijek prvi tab, a tiketi odmah iza njega.
  late final int _ticketsTabIndex = _hasDashboard ? 1 : 0;
  int _index = 0;

  void _onTicketCreated() {
    setState(() => _index = _ticketsTabIndex);
    _ticketListKey.currentState?.refresh();
  }

  void _onTabSelected(int i) {
    setState(() => _index = i);
    if (_hasDashboard && i == 0) _dashboardKey.currentState?.refresh();
  }

  Future<void> _onBack() async {
    if (_index != 0) {
      _onTabSelected(0);
      return;
    }
    final exit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Izlaz'),
        content: const Text('Želite li zatvoriti aplikaciju?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Odustani'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Izađi'),
          ),
        ],
      ),
    );
    if (exit == true) SystemNavigator.pop();
  }

  List<_TabItem> _buildTabs() {
    final dashboard = _TabItem(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
      screen: DashboardScreen(key: _dashboardKey),
    );
    final newTicket = _TabItem(
      label: 'Novi tiket',
      icon: Icons.add_circle_outline,
      selectedIcon: Icons.add_circle,
      screen: NewTicketScreen(onCreated: _onTicketCreated),
    );
    const profile = _TabItem(
      label: 'Profil',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      screen: ProfileScreen(),
    );

    if (AuthProvider.isAdmin) {
      return [
        dashboard,
        _TabItem(
          label: 'Tiketi',
          icon: Icons.confirmation_number_outlined,
          selectedIcon: Icons.confirmation_number,
          screen: TicketListScreen(key: _ticketListKey, title: 'Tiketi'),
        ),
        newTicket,
        const _TabItem(
          label: 'Admin',
          icon: Icons.admin_panel_settings_outlined,
          selectedIcon: Icons.admin_panel_settings,
          screen: AdminScreen(),
        ),
        profile,
      ];
    }

    if (AuthProvider.isAgent) {
      return [
        dashboard,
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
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
            onDestinationSelected: _onTabSelected,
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
      ),
    );
  }
}
