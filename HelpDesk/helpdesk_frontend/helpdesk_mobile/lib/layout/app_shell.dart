import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../screens/profile_screen.dart';
import '../theme/app_theme.dart';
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
  late final List<_TabItem> _tabs = _buildTabs();
  int _index = 0;

  List<_TabItem> _buildTabs() {
    const newTicket = _TabItem(
      label: 'Novi tiket',
      icon: Icons.add_circle_outline,
      selectedIcon: Icons.add_circle,
      screen: PlaceholderScreen(
        title: 'Novi tiket',
        icon: Icons.add_circle_outline,
        description: 'Kreiranje tiketa stiže u sljedećem koraku.',
      ),
    );
    const profile = _TabItem(
      label: 'Profil',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
      screen: ProfileScreen(),
    );

    if (AuthProvider.isAdmin) {
      return const [
        _TabItem(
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
          screen: PlaceholderScreen(
            title: 'Tiketi',
            icon: Icons.confirmation_number_outlined,
            description: 'Lista svih tiketa stiže u sljedećem koraku.',
          ),
        ),
        newTicket,
        _TabItem(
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
      return const [
        _TabItem(
          label: 'Dodijeljeni',
          icon: Icons.assignment_ind_outlined,
          selectedIcon: Icons.assignment_ind,
          screen: PlaceholderScreen(
            title: 'Dodijeljeni tiketi',
            icon: Icons.assignment_ind_outlined,
            description: 'Lista dodijeljenih tiketa stiže u sljedećem koraku.',
          ),
        ),
        newTicket,
        profile,
      ];
    }

    return const [
      _TabItem(
        label: 'Moji tiketi',
        icon: Icons.confirmation_number_outlined,
        selectedIcon: Icons.confirmation_number,
        screen: PlaceholderScreen(
          title: 'Moji tiketi',
          icon: Icons.confirmation_number_outlined,
          description: 'Lista vaših tiketa stiže u sljedećem koraku.',
        ),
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
          border: Border(top: BorderSide(color: AppColors.border)),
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
