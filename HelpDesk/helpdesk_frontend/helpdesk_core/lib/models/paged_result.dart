class PagedResult<T> {
  int? totalCount;
  List<T> items;

  PagedResult({this.totalCount, List<T>? items}) : items = items ?? [];
}