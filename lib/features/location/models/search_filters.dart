class SearchFilters {
  const SearchFilters({
    this.query = '',
    this.attribute,
    this.category,
    this.priceMinVnd,
    this.priceMaxVnd,
  });

  final String query;
  final String? attribute;
  final String? category;
  final int? priceMinVnd;
  final int? priceMaxVnd;

  String? get apiCategory {
    if (category != null && category!.trim().isNotEmpty) {
      return category;
    }
    return attribute;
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
      attribute: parentCategoryKey ?? this.attribute,
      category: clearCategory ? null : (category ?? this.category),
      priceMinVnd: priceMinVnd ?? this.priceMinVnd,
      priceMaxVnd: priceMaxVnd ?? this.priceMaxVnd,
    );
  }
}
