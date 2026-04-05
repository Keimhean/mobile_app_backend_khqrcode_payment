import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/catalog_sync_provider.dart';
import '../providers/wishlist_provider.dart';
import '../services/product_service.dart';
import '../widgets/product_card.dart';

enum _SortMode { relevance, priceLowToHigh, priceHighToLow, ratingHighToLow }

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.initialSaleOnly = false,
    this.initialCategoryId,
    this.appBarTitle = 'Search',
  });

  static const routeName = '/search';
  final bool initialSaleOnly;
  final String? initialCategoryId;
  final String appBarTitle;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  final _service = ProductService();

  List<Product> _all = const [];
  List<Product> _filtered = const [];
  List<Category> _categories = const [];
  bool _loading = true;

  Timer? _debounce;
  String _query = '';
  bool _saleOnly = false;
  bool _inStockOnly = false;
  String? _selectedCategoryId;
  _SortMode _sortMode = _SortMode.relevance;
  RangeValues _priceRange = const RangeValues(0, 200);
  RangeValues _priceBounds = const RangeValues(0, 200);
  int _seenCatalogVersion = -1;

  @override
  void initState() {
    super.initState();
    _saleOnly = widget.initialSaleOnly;
    _selectedCategoryId = widget.initialCategoryId;
    _load();
    _controller.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<WishlistProvider>().ensureLoaded();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      _service.getProducts(forceRefresh: true),
      _service.getCategories(),
    ]);
    final items = results[0] as List<Product>;
    final categories = results[1] as List<Category>;

    final prices = items.map((e) => e.price).toList();
    final minPrice = prices.isEmpty ? 0.0 : prices.reduce(math.min);
    final maxPrice = prices.isEmpty ? 200.0 : prices.reduce(math.max);
    final normalizedMax = math.max(maxPrice, minPrice + 1);

    if (!mounted) return;
    setState(() {
      _all = items;
      _categories = categories;
      _priceBounds = RangeValues(minPrice, normalizedMax);
      _priceRange = RangeValues(minPrice, normalizedMax);
      _loading = false;
    });
    _apply();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentVersion = context.watch<CatalogSyncProvider>().version;
    if (_seenCatalogVersion == -1) {
      _seenCatalogVersion = currentVersion;
      return;
    }
    if (currentVersion != _seenCatalogVersion) {
      _seenCatalogVersion = currentVersion;
      _load();
    }
  }

  void _onChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      setState(() => _query = _controller.text.trim().toLowerCase());
      _apply();
    });
  }

  void _apply() {
    final next = _all.where((p) {
      final queryOk = _query.isEmpty
          ? true
          : p.name.toLowerCase().contains(_query) ||
                p.description.toLowerCase().contains(_query);
      final saleOk = _saleOnly ? p.isOnSale : true;
      final stockOk = _inStockOnly ? p.stock > 0 : true;
      final categoryOk =
          _selectedCategoryId == null ? true : p.categoryId == _selectedCategoryId;
      final priceOk =
          p.price >= _priceRange.start && p.price <= _priceRange.end;
      return queryOk && saleOk && stockOk && categoryOk && priceOk;
    }).toList();

    switch (_sortMode) {
      case _SortMode.relevance:
        next.sort((a, b) => b.rating.compareTo(a.rating));
      case _SortMode.priceLowToHigh:
        next.sort((a, b) => a.price.compareTo(b.price));
      case _SortMode.priceHighToLow:
        next.sort((a, b) => b.price.compareTo(a.price));
      case _SortMode.ratingHighToLow:
        next.sort((a, b) => b.rating.compareTo(a.rating));
    }

    setState(() => _filtered = next);
  }

  int get _activeFilterCount {
    var count = 0;
    if (_saleOnly) count++;
    if (_inStockOnly) count++;
    if (_selectedCategoryId != null) count++;
    if (_sortMode != _SortMode.relevance) count++;
    if (_priceRange != _priceBounds) count++;
    return count;
  }

  String _sortLabel(_SortMode mode) {
    switch (mode) {
      case _SortMode.relevance:
        return 'Relevance';
      case _SortMode.priceLowToHigh:
        return 'Price: Low to High';
      case _SortMode.priceHighToLow:
        return 'Price: High to Low';
      case _SortMode.ratingHighToLow:
        return 'Rating';
    }
  }

  Future<void> _openFilterSheet() async {
    var tempSaleOnly = _saleOnly;
    var tempInStockOnly = _inStockOnly;
    var tempCategoryId = _selectedCategoryId;
    var tempSort = _sortMode;
    var tempRange = _priceRange;

    final apply = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Filters',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<_SortMode>(
                        value: tempSort,
                        decoration: const InputDecoration(
                          labelText: 'Sort by',
                        ),
                        items: _SortMode.values
                            .map(
                              (mode) => DropdownMenuItem(
                                value: mode,
                                child: Text(_sortLabel(mode)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setModalState(() => tempSort = value);
                        },
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Category',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: tempCategoryId == null,
                            onSelected: (_) => setModalState(() => tempCategoryId = null),
                          ),
                          ..._categories.map(
                            (c) => ChoiceChip(
                              label: Text(c.name),
                              selected: tempCategoryId == c.id,
                              onSelected: (_) =>
                                  setModalState(() => tempCategoryId = c.id),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Price: \$${tempRange.start.toStringAsFixed(0)} - \$${tempRange.end.toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      RangeSlider(
                        values: tempRange,
                        min: _priceBounds.start,
                        max: _priceBounds.end,
                        divisions: 20,
                        labels: RangeLabels(
                          '\$${tempRange.start.toStringAsFixed(0)}',
                          '\$${tempRange.end.toStringAsFixed(0)}',
                        ),
                        onChanged: (values) => setModalState(() => tempRange = values),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('On sale only'),
                        value: tempSaleOnly,
                        onChanged: (value) => setModalState(() => tempSaleOnly = value),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('In stock only'),
                        value: tempInStockOnly,
                        onChanged: (value) => setModalState(() => tempInStockOnly = value),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setModalState(() {
                                  tempSaleOnly = false;
                                  tempInStockOnly = false;
                                  tempCategoryId = null;
                                  tempSort = _SortMode.relevance;
                                  tempRange = _priceBounds;
                                });
                              },
                              child: const Text('Reset'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Apply'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (apply != true) return;
    setState(() {
      _saleOnly = tempSaleOnly;
      _inStockOnly = tempInStockOnly;
      _selectedCategoryId = tempCategoryId;
      _sortMode = tempSort;
      _priceRange = tempRange;
    });
    _apply();
  }

  @override
  Widget build(BuildContext context) {
    final selectedBg = const Color(0xFFE2DDF6);
    final selectedFg = const Color(0xFF6A54D8);
    final unselectedBg = const Color(0xFFF1F1F1);

    return Scaffold(
      appBar: AppBar(title: Text(widget.appBarTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Search products',
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF9CA0AA)),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _controller.clear();
                          _query = '';
                          _apply();
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE8EAEF)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE8EAEF)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF6A54D8), width: 1.5),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('On sale'),
                  selected: _saleOnly,
                  selectedColor: selectedBg,
                  backgroundColor: unselectedBg,
                  showCheckmark: true,
                  checkmarkColor: selectedFg,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  labelStyle: TextStyle(
                    color: _saleOnly ? selectedFg : const Color(0xFF2C2D33),
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  onSelected: (v) {
                    setState(() => _saleOnly = v);
                    _apply();
                  },
                ),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: const Icon(Icons.tune_rounded, size: 18),
                  label: Text(
                    _activeFilterCount > 0
                        ? 'Filters ($_activeFilterCount)'
                        : 'Filters',
                  ),
                  onPressed: _openFilterSheet,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  '${_filtered.length} result${_filtered.length == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF6A7180),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? const Center(child: Text('No matching products.'))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisExtent: 335,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                      itemCount: _filtered.length,
                      itemBuilder: (_, i) => ProductCard(product: _filtered[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
