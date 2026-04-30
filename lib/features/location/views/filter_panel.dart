import 'package:flutter/material.dart';

import '../models/search_filters.dart';

class FilterPanel extends StatefulWidget {
  const FilterPanel({
    super.key,
    required this.initial,
    required this.availableCategories,
  });

  final SearchFilters initial;
  final List<String> availableCategories;

  @override
  State<FilterPanel> createState() => _FilterPanelState();
}

class _FilterPanelState extends State<FilterPanel> {
  late final TextEditingController _searchController;
  String? _selectedCategory;
  int _priceTab = 0;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initial.query);
    _selectedCategory = widget.initial.category;
    _priceTab = _resolvePriceTab(widget.initial.priceMinVnd, widget.initial.priceMaxVnd);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _resolvePriceTab(int? min, int? max) {
    if (min == null && max == null) return 0;
    if (min == 0 && max == 50000) return 1;
    if (min == 50000 && max == 150000) return 2;
    if (min == 150000 && max == 1000000) return 3;
    return 0;
  }

  (int?, int?) _priceRangeFromTab(int tab) {
    switch (tab) {
      case 1:
        return (0, 50000);
      case 2:
        return (50000, 150000);
      case 3:
        return (150000, 1000000);
      default:
        return (null, null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search location...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: _selectedCategory == null,
                      onSelected: (_) => setState(() => _selectedCategory = null),
                    ),
                  ),
                  ..._chipCategories().map(
                    (category) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(category),
                        selected: _selectedCategory == category,
                        onSelected: (_) => setState(() => _selectedCategory = category),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            NavigationBar(
              selectedIndex: _priceTab,
              onDestinationSelected: (value) => setState(() => _priceTab = value),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.all_inclusive), label: 'Any'),
                NavigationDestination(icon: Icon(Icons.savings), label: '< 50k'),
                NavigationDestination(icon: Icon(Icons.monetization_on), label: '50k-150k'),
                NavigationDestination(icon: Icon(Icons.workspace_premium), label: '> 150k'),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(
                      SearchFilters(
                        parentCategoryKey: widget.initial.parentCategoryKey,
                      ),
                    ),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      final (priceMin, priceMax) = _priceRangeFromTab(_priceTab);
                      Navigator.of(context).pop(
                        SearchFilters(
                          query: _searchController.text.trim(),
                          parentCategoryKey: widget.initial.parentCategoryKey,
                          category: _selectedCategory,
                          priceMinVnd: priceMin,
                          priceMaxVnd: priceMax,
                        ),
                      );
                    },
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<String> _chipCategories() {
    final parent = widget.initial.parentCategoryKey?.toLowerCase().trim();
    return widget.availableCategories
        .where((category) => category.toLowerCase().trim() != parent)
        .toList(growable: false);
  }
}
