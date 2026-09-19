import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:helpdesk_desktop/forms/user_form_dialog.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/paged_list_view.dart';

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  final _provider = UserProvider();
  final _listKey = GlobalKey<PagedListViewState<User>>();

  Future<void> _openCreate() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => const UserFormDialog(),
    );
    if (saved == true) {
      await _listKey.currentState?.refresh();
      if (mounted) {
        AppSnackBar.showSuccess(context, 'Korisnik je uspješno dodat.');
      }
    }
  }

  Future<void> _openEdit(User user) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => UserFormDialog(user: user),
    );
    if (saved == true) {
      await _listKey.currentState?.refresh();
      if (mounted) {
        AppSnackBar.showSuccess(context, 'Korisnik je uspješno izmijenjen.');
      }
    }
  }

  Future<void> _confirmDeactivate(User user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Deaktiviraj korisnika'),
        content: Text('Deaktivirati "${user.firstName} ${user.lastName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Otkaži'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Deaktiviraj',
              style: TextStyle(color: Color(0xFFD64545)),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _provider.delete(user.id);
      await _listKey.currentState?.refresh();
      if (mounted) AppSnackBar.showSuccess(context, 'Korisnik je deaktiviran.');
    } on ApiClientException catch (e) {
      if (mounted) AppSnackBar.showError(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Korisnici',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              ElevatedButton.icon(
                onPressed: _openCreate,
                icon: const Icon(Icons.person_add_alt_1, size: 18),
                label: const Text('Dodaj korisnika'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: PagedListView<User>(
              key: _listKey,
              emptyMessage: 'Nema korisnika.',
              fetcher: (page, pageSize) => _provider.get(
                filter: {
                  'page': page,
                  'pageSize': pageSize,
                  'isUserRoleIncluded': true,
                },
              ),
              itemBuilder: (context, user) => _buildTile(user),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTile(User user) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      leading: _buildAvatar(user),
      title: Text(
        '${user.firstName} ${user.lastName}',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${user.email} · ${user.roles.join(", ")}',
        style: TextStyle(color: AppColors.muted, fontSize: 13),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!user.isActive)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Chip(
                label: Text('Neaktivan', style: TextStyle(fontSize: 11)),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18),
            onPressed: () => _openEdit(user),
            tooltip: 'Izmijeni',
          ),
          IconButton(
            icon: const Icon(Icons.block, size: 18, color: Color(0xFFD64545)),
            onPressed: () => _confirmDeactivate(user),
            tooltip: 'Deaktiviraj',
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(User user) {
    final pic = user.profilePicture;
    if (pic != null && pic.isNotEmpty) {
      return CircleAvatar(backgroundImage: MemoryImage(base64Decode(pic)));
    }
    return CircleAvatar(
      backgroundColor: user.isActive ? AppColors.amber : AppColors.border,
      child: Text(
        '${user.firstName[0]}${user.lastName[0]}'.toUpperCase(),
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}
