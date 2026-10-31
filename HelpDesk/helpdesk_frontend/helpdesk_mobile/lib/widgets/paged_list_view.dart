import 'package:flutter/material.dart';
import 'package:helpdesk_core/helpdesk_core.dart';
import '../theme/app_theme.dart';

typedef PagedFetcher<T> =
    Future<PagedResult<T>> Function(int page, int pageSize);

class PagedListView<T> extends StatefulWidget {
  final PagedFetcher<T> fetcher;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyMessage;
  final int pageSize;

  const PagedListView({
    super.key,
    required this.fetcher,
    required this.itemBuilder,
    this.emptyMessage = 'Nema podataka.',
    this.pageSize = 20,
  });

  @override
  PagedListViewState<T> createState() => PagedListViewState<T>();
}

class PagedListViewState<T> extends State<PagedListView<T>> {
  final _scrollCtrl = ScrollController();
  final List<T> _items = [];
  int _page = 1;
  int _totalCount = 0;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;
  String? _moreError;
  int _generation = 0;

  bool get _hasMore =>
      _totalCount == null || _items.length < _totalCount!.toInt();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _loadFirstPage(showSpinner: true);
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  /// Pozovi preko GlobalKey nakon promjene filtera ili dodavanja/izmjene.
  Future<void> refresh() => _loadFirstPage(showSpinner: true);

  Future<void> _pullToRefresh() => _loadFirstPage(showSpinner: false);

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final pos = _scrollCtrl.position;
    if (pos.pixels >= pos.maxScrollExtent - 240) _loadMore();
  }

  String _messageFor(Object e) => e is ApiClientException
      ? e.message
      : 'Nešto se desilo, molimo pokušajte kasnije.';

  Future<void> _loadFirstPage({required bool showSpinner}) async {
    final gen = ++_generation;
    setState(() {
      _isLoadingMore = false;
      _moreError = null;
      _errorMessage = null;
      if (showSpinner) {
        _isLoading = true;
        _items.clear();
        _totalCount = 0;
        _page = 1;
      }
    });

    try {
      final result = await widget.fetcher(1, widget.pageSize);
      if (!mounted || gen != _generation) return;
      setState(() {
        _items
          ..clear()
          ..addAll(result.items);
        _totalCount = result.totalCount ?? result.items.length;
        _page = 1;
      });
    } catch (e) {
      if (!mounted || gen != _generation) return;
      final message = _messageFor(e);
      if (_items.isEmpty) {
        setState(() => _errorMessage = message);
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted && gen == _generation) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasMore) return;
    final gen = _generation;
    setState(() {
      _isLoadingMore = true;
      _moreError = null;
    });

    try {
      final result = await widget.fetcher(_page + 1, widget.pageSize);
      if (!mounted || gen != _generation) return;
      setState(() {
        _items.addAll(result.items);
        _page++;
        // Zaštita od beskonačne petlje ako server vrati praznu stranu.
        _totalCount = result.items.isEmpty
            ? _items.length
            : (result.totalCount ?? _items.length);
      });
    } catch (e) {
      if (mounted && gen == _generation) {
        setState(() => _moreError = _messageFor(e));
      }
    } finally {
      if (mounted && gen == _generation) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) return _buildError();

    return RefreshIndicator(
      color: AppColors.ink,
      onRefresh: _pullToRefresh,
      child: _items.isEmpty ? _buildEmpty() : _buildList(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 40,
              color: AppColors.muted,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFD64545)),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => _loadFirstPage(showSpinner: true),
              child: const Text('Pokušaj ponovo'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        const Icon(Icons.inbox_outlined, size: 44, color: AppColors.muted),
        const SizedBox(height: 12),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              widget.emptyMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildList() {
    final showFooter = _isLoadingMore || _moreError != null;

    return ListView.separated(
      controller: _scrollCtrl,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: _items.length + (showFooter ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index >= _items.length) return _buildFooter();
        return widget.itemBuilder(context, _items[index]);
      },
    );
  }

  Widget _buildFooter() {
    if (_moreError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Text(
              _moreError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFD64545), fontSize: 13),
            ),
            TextButton(
              onPressed: _loadMore,
              child: const Text('Pokušaj ponovo'),
            ),
          ],
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
