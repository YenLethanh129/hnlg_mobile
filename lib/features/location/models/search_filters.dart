class SearchFilters {
  const SearchFilters({
    this.query = '',
    this.parentCategoryKey,
    this.category,
    this.priceMinVnd,
    this.priceMaxVnd,
  });

  final String query;
  final String? parentCategoryKey;
  final String? category;
  final int? priceMinVnd;
  final int? priceMaxVnd;

  String? get apiCategory {
    if (category != null && category!.trim().isNotEmpty) {
      return category;
    }
    return parentCategoryKey;
  }

  static const SearchFilters empty = SearchFilters();

  SearchFilters copyWith({
    String? query,
    String? parentCategoryKey,
    String? category,
    bool clearCategory = false,
    int? priceMinVnd,
    int? priceMaxVnd,
  }) {
    return SearchFilters(
      query: query ?? this.query,
      parentCategoryKey: parentCategoryKey ?? this.parentCategoryKey,
      category: clearCategory ? null : (category ?? this.category),
      priceMinVnd: priceMinVnd ?? this.priceMinVnd,
      priceMaxVnd: priceMaxVnd ?? this.priceMaxVnd,
    );
  }
}
