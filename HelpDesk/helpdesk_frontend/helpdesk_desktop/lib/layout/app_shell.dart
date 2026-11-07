import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../theme/app_theme.dart';
import '../widgets/user_avatar.dart';

class NavEntry {
  final IconData icon;
  final String label;
  final Widget page;
  NavEntry({required this.icon, required this.label, required this.page});
}

class NavSection {
  final String title;
  final List<NavEntry> entries;
  NavSection({required this.title, required this.entries});
}

class AppShell extends StatefulWidget {
  final List<NavSection> sections;
  final VoidCallback onLogout;

  const AppShell({super.key, required this.sections, required this.onLogout});

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  User? _currentUser;

  List<NavEntry> get _flatEntries =>
      widget.sections.expand((s) => s.entries).toList();

  void updateProfile(User user, {bool returnToDashboard = false}) {
    setState(() {
      _currentUser = user;
      if (returnToDashboard) {
        final dashboardIndex = _flatEntries.indexWhere(
          (entry) => entry.label == 'Dashboard',
        );
        if (dashboardIndex >= 0) _selectedIndex = dashboardIndex;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final entries = _flatEntries;
    final firstName =
        _currentUser?.firstName ?? AuthProvider.currentUserFirstName ?? '';
    final lastName =
        _currentUser?.lastName ?? AuthProvider.currentUserLastName ?? '';
    final initials =
        (firstName.isEmpty ? '?' : firstName.substring(0, 1)) +
        (lastName.isEmpty ? '' : lastName.substring(0, 1));

    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 240,
            color: AppColors.graphite,
            child: Column(
              children: [
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Text(
                        'HelpDesk',
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      for (final section in widget.sections) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                          child: Text(
                            section.title,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.4),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        for (final entry in section.entries)
                          _NavTile(
                            entry: entry,
                            selected: entries.indexOf(entry) == _selectedIndex,
                            onTap: () => setState(
                              () => _selectedIndex = entries.indexOf(entry),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Colors.white.withOpacity(0.08)),
                    ),
                  ),
                  child: Row(
                    children: [
                      _currentUser?.profilePicture != null &&
                              _currentUser!.profilePicture!.isNotEmpty
                          ? UserAvatar(
                              base64Picture: _currentUser!.profilePicture,
                              name: '$firstName $lastName',
                              radius: 16,
                            )
                          : CircleAvatar(
                              backgroundColor: AppColors.amber,
                              radius: 16,
                              child: Text(
                                initials.toUpperCase(),
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$firstName $lastName',
                              style: const TextStyle(
                                color: AppColors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              (_currentUser?.roles ??
                                      AuthProvider.currentUserRoles)
                                  .join(', '),
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.5),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.logout,
                          color: Colors.white70,
                          size: 18,
                        ),
                        onPressed: widget.onLogout,
                        tooltip: 'Odjava',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              color: AppColors.paper,
              child: entries.isEmpty
                  ? const SizedBox()
                  : entries[_selectedIndex].page,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final NavEntry entry;
  final bool selected;
  final VoidCallback onTap;

  const _NavTile({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: selected ? AppColors.graphiteActive : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: selected
                  ? const Border(
                      left: BorderSide(color: AppColors.amber, width: 3),
                    )
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  entry.icon,
                  size: 18,
                  color: selected
                      ? AppColors.white
                      : Colors.white.withOpacity(0.65),
                ),
                const SizedBox(width: 12),
                Text(
                  entry.label,
                  style: TextStyle(
                    color: selected
                        ? AppColors.white
                        : Colors.white.withOpacity(0.65),
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
