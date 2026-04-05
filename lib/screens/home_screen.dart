import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../models/models.dart';
import '../providers/catalog_sync_provider.dart';
import '../providers/wishlist_provider.dart';
import '../config/api_config.dart';
import '../services/product_service.dart';
import '../widgets/category_chips.dart';
import '../widgets/featured_banner.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const routeName = '/home';

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ProductService _productService = ProductService();

  List<Product> _products = [];
  List<Category> _categories = [];
  List<BannerSlide> _banners = const [
    BannerSlide(
      title: 'Weekend Drop',
      subtitle: 'Up to 35% off selected essentials.',
      imageUrl: '',
    ),
  ];
  String? _selectedCategory;
  bool _loading = true;
  int _seenCatalogVersion = -1;
  io.Socket? _bannerSocket;

  @override
  void initState() {
    super.initState();
    _load();
    _connectBannerRealtime();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<WishlistProvider>().ensureLoaded();
    });
  }

  @override
  void dispose() {
    _bannerSocket?.dispose();
    super.dispose();
  }

  List<BannerSlide> _toSlides(List<Map<String, dynamic>> raw) {
    if (raw.isEmpty) {
      return const [
        BannerSlide(
          title: 'Weekend Drop',
          subtitle: 'Up to 35% off selected essentials.',
          imageUrl: '',
          actionType: 'sale',
          actionValue: 'open-sale',
        ),
      ];
    }
    return raw
        .map(
          (item) => BannerSlide(
            title: item['title'] ?? 'Weekend Drop',
            subtitle: item['subtitle'] ?? 'Up to 35% off selected essentials.',
            imageUrl: item['imageUrl'] ?? '',
            actionType: item['actionType']?.toString() ?? '',
            actionValue: item['actionValue']?.toString() ?? '',
          ),
        )
        .toList();
  }

  List<BannerSlide> _parseSocketSlides(dynamic payload) {
    if (payload is! Map) return const [];
    final list = payload['banners'];
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map(
          (item) => BannerSlide(
            title: (item['title'] ?? 'Weekend Drop').toString(),
            subtitle: (item['subtitle'] ?? 'Up to 35% off selected essentials.')
                .toString(),
            imageUrl: (item['imageUrl'] ?? '').toString(),
            actionType: (item['actionType'] ?? '').toString(),
            actionValue: (item['actionValue'] ?? '').toString(),
          ),
        )
        .toList();
  }

  bool _isDiscountBanner(BannerSlide banner) {
    final actionType = banner.actionType.toLowerCase().trim();
    final actionValue = banner.actionValue.toLowerCase().trim();
    final text = '${banner.title} ${banner.subtitle}'.toLowerCase();

    if (actionType == 'sale' || actionType == 'discount') return true;
    if (actionValue.contains('sale') || actionValue.contains('discount')) {
      return true;
    }
    return text.contains('sale') ||
        text.contains('discount') ||
        text.contains('off') ||
        text.contains('deal') ||
        text.contains('promo');
  }

  void _openSaleProducts() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SearchScreen(
          initialSaleOnly: true,
          appBarTitle: 'Open Sale',
        ),
      ),
    );
  }

  void _openCategoryProducts({
    required String categoryId,
    required String title,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SearchScreen(
          initialCategoryId: categoryId,
          appBarTitle: title.isEmpty ? 'Category Products' : title,
        ),
      ),
    );
  }

  void _onBannerTap(BannerSlide banner) {
    final actionType = banner.actionType.toLowerCase().trim();
    final actionValue = banner.actionValue.trim();

    if (actionType == 'category' && actionValue.isNotEmpty) {
      _openCategoryProducts(categoryId: actionValue, title: banner.title);
      return;
    }

    if (_isDiscountBanner(banner)) {
      _openSaleProducts();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('This banner is not a discount promotion.')),
    );
  }

  void _connectBannerRealtime() {
    _bannerSocket = io.io(
      ApiConfig.baseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableForceNew()
          .build(),
    );

    _bannerSocket?.on('banners:update', (payload) {
      final next = _parseSocketSlides(payload);
      if (next.isEmpty || !mounted) return;
      setState(() => _banners = next);
    });

    _bannerSocket?.connect();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      _productService.getCategories(),
      _productService.getProducts(forceRefresh: true),
      _productService.getHomeBanners(),
    ]);
    final categories = results[0] as List<Category>;
    final products = results[1] as List<Product>;
    final banners = results[2] as List<Map<String, dynamic>>;

    if (!mounted) return;
    setState(() {
      _categories = categories;
      _products = products;
      _banners = _toSlides(banners);
      _loading = false;
    });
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

  @override
  Widget build(BuildContext context) {
    final filtered = _selectedCategory == null
        ? _products
        : _products.where((p) => p.categoryId == _selectedCategory).toList();

    return Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: CustomScrollView(
                slivers: [
                  SliverAppBar(
                    floating: true,
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    title: const Text('KH Store'),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Column(
                        children: [
                          FeaturedBanner(
                            items: _banners,
                            onTap: _onBannerTap,
                          ),
                          const SizedBox(height: 16),
                          CategoryChips(
                            categories: _categories,
                            selectedId: _selectedCategory,
                            onSelect: (id) => setState(() => _selectedCategory = id),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final product = filtered[index];
                          return ProductCard(
                            product: product,
                            onTap: () => Navigator.pushNamed(
                              context,
                              ProductDetailScreen.routeName,
                              arguments: product,
                            ),
                          );
                        },
                        childCount: filtered.length,
                      ),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: 335,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
