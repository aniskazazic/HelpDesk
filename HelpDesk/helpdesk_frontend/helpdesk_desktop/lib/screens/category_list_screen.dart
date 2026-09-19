import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import 'package:helpdesk_desktop/forms/category_form_dialog.dart';
import 'package:helpdesk_desktop/widgets/app_snackbar.dart';
import '../../theme/app_theme.dart';
import '../../widgets/paged_list_view.dart';

class CategoryListScreen extends StatefulWidget {
  const CategoryListScreen({super.key});

  @override
  State<CategoryListScreen> createState() => _CategoryListScreenState();
}

class _CategoryListScreenState extends State<CategoryListScreen> {
  final _categoryProvider = CategoryProvider();
  final _listKey = GlobalKey<PagedListViewState<Category>>();

  @override
  void initState() {
    super.initState();
  }

  Future<void> _openForm({Category? category}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => CategoryFormDialog(category: category),
    );
    if (saved == true) {
      await _listKey.currentState?.refresh();
      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          category == null
              ? 'Nova kategorija je dodata.'
              : 'Kategorija je izmenjena.',
        );
      }
    }
  }

  Future<void> _confirmDelete(Category category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Obriši kategoriju'),
        content: Text(
          'Da li si siguran da želiš obrisati kategoriju: "${category.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Otkaži'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Obriši', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _categoryProvider.delete(category.id);
      await _listKey.currentState?.refresh();
      if (mounted) AppSnackBar.showSuccess(context, 'Kategorija je obrisana.');
    } on ApiClientException catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, e.message);
      }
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
                'Kategorije',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Nova kategorija'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: PagedListView<Category>(
              key: _listKey,
              emptyMessage: 'Nema kategorija.',
              fetcher: (page, pageSize) => _categoryProvider.get(
                filter: {'page': page, 'pageSize': pageSize},
              ),
              itemBuilder: (context, category) => ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 6,
                ),
                title: Text(
                  category.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: category.description != null
                    ? Text(
                        category.description!,
                        style: TextStyle(color: AppColors.muted),
                      )
                    : null,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      onPressed: () => _openForm(category: category),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: Color(0xFFD64545),
                      ),
                      onPressed: () => _confirmDelete(category),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
