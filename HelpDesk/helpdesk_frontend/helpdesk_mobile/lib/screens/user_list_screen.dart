import 'dart:async';
import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/paged_list_view.dart';
import '../../widgets/ticket_badge.dart';
import '../../widgets/user_avatar.dart';
import 'user_form_screen.dart';

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  final _provider = UserProvider();
  final _listKey = GlobalKey<PagedListViewState<User>>();
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<PagedResult<User>> _fetch(int page, int pageSize) {
    final filter = <String, dynamic>{
      'page': page,
      'pageSize': pageSize,
      'isUserRoleIncluded': true,
    };
    if (_query.isNotEmpty) filter['fts'] = _query;
    return _provider.get(filter: filter);
  }

  void _onSearchChanged(String value) {
    setState(() {}); // osvježi dugme za brisanje
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      final q = value.trim();
      if (q == _query) return;
      _query = q;
      _listKey.currentState?.refresh();
    });
  }

  void _clearSearch() {
    _searchCtrl.clear();
    _onSearchChanged('');
  }

  Future<void> _openForm({User? user}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => UserFormScreen(user: user)),
    );
    if (saved == true) {
      await _listKey.currentState?.refresh();
      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          user == null
              ? 'Korisnik je uspješno dodat.'
              : 'Korisnik je uspješno izmijenjen.',
        );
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
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(
          context,
          e is ApiClientException
              ? e.message
              : 'Nešto se desilo, molimo pokušajte kasnije.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Korisnici'),
        actions: [
          IconButton(
            tooltip: 'Dodaj korisnika',
            icon: const Icon(Icons.person_add_alt_1),
            onPressed: () => _openForm(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Pretraži korisnike...',
                isDense: true,
                prefixIcon: const Icon(Icons.search, color: AppColors.muted),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, color: AppColors.muted),
                        onPressed: _clearSearch,
                      ),
              ),
            ),
          ),
          Expanded(
            child: PagedListView<User>(
              key: _listKey,
              emptyMessage: 'Nema korisnika.',
              fetcher: _fetch,
              itemBuilder: (context, user) => _buildCard(user),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(User user) {
    final fullName = '${user.firstName} ${user.lastName}';
    final isSelf = user.id == AuthProvider.currentUserId;

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openForm(user: user),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              UserAvatar(
                base64Picture: user.profilePicture,
                name: fullName,
                radius: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            isSelf ? '$fullName (vi)' : fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (!user.isActive) ...[
                          const SizedBox(width: 8),
                          const TicketBadge(
                            text: 'Neaktivan',
                            color: AppColors.muted,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: user.roles
                          .map(
                            (r) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.graphite.withValues(
                                  alpha: 0.08,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                r,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: AppColors.muted),
                onSelected: (v) => v == 'edit'
                    ? _openForm(user: user)
                    : _confirmDeactivate(user),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Izmijeni')),
                  if (user.isActive && !isSelf)
                    const PopupMenuItem(
                      value: 'deactivate',
                      child: Text(
                        'Deaktiviraj',
                        style: TextStyle(color: Color(0xFFD64545)),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
