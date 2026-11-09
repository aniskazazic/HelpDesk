import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/paged_list_view.dart';
import 'category_form_sheet.dart';

class CategoryListScreen extends StatefulWidget {
  const CategoryListScreen({super.key});

  @override
  State<CategoryListScreen> createState() => _CategoryListScreenState();
}

class _CategoryListScreenState extends State<CategoryListScreen> {
  final _provider = CategoryProvider();
  final _listKey = GlobalKey<PagedListViewState<Category>>();

  Future<void> _openForm({Category? category}) async {
    final saved = await CategoryFormSheet.show(context, category: category);
    if (saved == true) {
      await _listKey.currentState?.refresh();
      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          category == null
              ? 'Nova kategorija je dodata.'
              : 'Kategorija je izmijenjena.',
        );
      }
    }
  }

  Future<void> _confirmDelete(Category category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Obriši kategoriju'),
        content: Text('Obrisati kategoriju "${category.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Otkaži'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Obriši',
              style: TextStyle(color: Color(0xFFD64545)),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _provider.delete(category.id);
      await _listKey.currentState?.refresh();
      if (mounted) AppSnackBar.showSuccess(context, 'Kategorija je obrisana.');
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
        title: const Text('Kategorije'),
        actions: [
          IconButton(
            tooltip: 'Nova kategorija',
            icon: const Icon(Icons.add),
            onPressed: () => _openForm(),
          ),
        ],
      ),
      body: PagedListView<Category>(
        key: _listKey,
        emptyMessage: 'Nema kategorija.',
        fetcher: (page, pageSize) =>
            _provider.get(filter: {'page': page, 'pageSize': pageSize}),
        itemBuilder: (context, category) => _buildCard(category),
      ),
    );
  }

  Widget _buildCard(Category category) {
    final hasDescription =
        category.description != null && category.description!.isNotEmpty;

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openForm(category: category),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.graphite,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.category_outlined,
                  color: AppColors.amber,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    if (hasDescription) ...[
                      const SizedBox(height: 2),
                      Text(
                        category.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: AppColors.muted),
                onSelected: (v) => v == 'edit'
                    ? _openForm(category: category)
                    : _confirmDelete(category),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Izmijeni')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Obriši',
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
