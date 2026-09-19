import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../theme/app_theme.dart';

typedef PagedFetcher<T> =
    Future<PagedResult<T>> Function(int page, int pageSize);

class PagedListView<T> extends StatefulWidget {
  final PagedFetcher<T> fetcher;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyMessage;
  final int initialPageSize;

  const PagedListView({
    super.key,
    required this.fetcher,
    required this.itemBuilder,
    this.emptyMessage = 'Nema podataka.',
    this.initialPageSize = 10,
  });

  @override
  PagedListViewState<T> createState() => PagedListViewState<T>();
}

class PagedListViewState<T> extends State<PagedListView<T>> {
  List<T> _items = [];
  int _page = 1;
  late int _pageSize;
  int? _totalCount;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _pageSize = widget.initialPageSize;
    load();
  }

  /// Pozovi preko GlobalKey nakon dodavanja/izmjene/brisanja.
  Future<void> refresh() => load();

  Future<void> load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final result = await widget.fetcher(_page, _pageSize);
      if (!mounted) return;
      setState(() {
        _items = result.items;
        _totalCount = result.totalCount;
      });
    } on ApiClientException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage = 'Nešto se desilo, molimo pokušajte kasnije.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  int get _totalPages {
    if (_totalCount == null || _totalCount == 0) return 1;
    return (_totalCount! / _pageSize).ceil();
  }

  void _goToPage(int page) {
    if (page < 1 || page > _totalPages) return;
    setState(() => _page = page);
    load();
  }

  void _changePageSize(int size) {
    setState(() {
      _pageSize = size;
      _page = 1;
    });
    load();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: _buildContent(),
          ),
        ),
        const SizedBox(height: 12),
        _buildPaginationBar(),
      ],
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFD64545)),
              ),
              const SizedBox(height: 12),
              TextButton(onPressed: load, child: const Text('Pokušaj ponovo')),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      return Center(
        child: Text(
          widget.emptyMessage,
          style: TextStyle(color: AppColors.muted),
        ),
      );
    }
    return ListView.separated(
      itemCount: _items.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, color: AppColors.border),
      itemBuilder: (context, index) =>
          widget.itemBuilder(context, _items[index]),
    );
  }

  Widget _buildPaginationBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              'Po strani:',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(width: 8),
            DropdownButton<int>(
              value: _pageSize,
              underline: const SizedBox(),
              items: const [10, 20, 50]
                  .map((s) => DropdownMenuItem(value: s, child: Text('$s')))
                  .toList(),
              onChanged: (v) => v == null ? null : _changePageSize(v),
            ),
            if (_totalCount != null) ...[
              const SizedBox(width: 16),
              Text(
                'Ukupno: $_totalCount',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ],
          ],
        ),
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left, size: 20),
              onPressed: _page > 1 ? () => _goToPage(_page - 1) : null,
              tooltip: 'Prethodna',
            ),
            Text(
              'Strana $_page od $_totalPages',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right, size: 20),
              onPressed: _page < _totalPages
                  ? () => _goToPage(_page + 1)
                  : null,
              tooltip: 'Sljedeća',
            ),
          ],
        ),
      ],
    );
  }
}
