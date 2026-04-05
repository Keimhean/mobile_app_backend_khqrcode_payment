import '../config/api_config.dart';
import '../data/mock_data.dart';
import '../models/models.dart';
import 'http_client.dart';

class ProductService {
  static final ProductService _instance = ProductService._();
  factory ProductService() => _instance;
  ProductService._();

  final HttpClient _client = HttpClient();
  List<Product>? _cache;

    static const String _defaultBannerTitle = 'Weekend Drop';
    static const String _defaultBannerSubtitle =
      'Up to 35% off selected essentials.';

  Future<List<Product>> _ensureCache({bool forceRefresh = false}) async {
    if (forceRefresh) _cache = null;
    if (_cache != null) return _cache!;
    try {
      const limit = 200;
      var page = 1;
      var total = 0;
      final rawItems = <dynamic>[];

      do {
        final data =
            await _client.getWithQuery(
                  ApiConfig.products,
                  query: {'page': '$page', 'limit': '$limit'},
                )
                as Map<String, dynamic>;

        final list =
            data['products'] as List<dynamic>? ??
            data['data'] as List<dynamic>? ??
            const [];
        rawItems.addAll(list);

        total = (data['total'] as num?)?.toInt() ?? rawItems.length;
        page++;
      } while (rawItems.length < total);

      final parsed = <Product>[];
      for (final item in rawItems) {
        if (item is! Map<String, dynamic>) continue;
        try {
          parsed.add(Product.fromJson(item));
        } catch (_) {
          // Skip malformed products instead of failing the whole list load.
        }
      }
      _cache = parsed;
    } catch (_) {
      _cache = List<Product>.from(mockProducts);
    }
    return _cache!;
  }

  Future<List<Product>> getProducts({
    String? categoryId,
    bool forceRefresh = false,
  }) async {
    final items = await _ensureCache(forceRefresh: forceRefresh);
    if (categoryId == null || categoryId.isEmpty) return List<Product>.from(items);
    return items.where((p) => p.categoryId == categoryId).toList();
  }

  Future<Product> getProduct(String id) async {
    final items = await _ensureCache();
    try {
      final data =
          await _client.get('${ApiConfig.products}/$id')
              as Map<String, dynamic>;
      final raw = data['product'];
      if (raw is Map<String, dynamic>) return Product.fromJson(raw);
      return Product.fromJson(data);
    } catch (_) {
      return items.firstWhere(
        (p) => p.id == id,
        orElse: () => items.first,
      );
    }
  }

  Future<List<Category>> getCategories() async {
    try {
      final data =
          await _client.get(ApiConfig.categories) as Map<String, dynamic>;
      return (data['categories'] as List<dynamic>? ?? const [])
          .map((e) => Category.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return mockCategories;
    }
  }

  Future<List<Map<String, dynamic>>> getHomeBanners() async {
    try {
      final data =
          await _client.get(ApiConfig.banners) as Map<String, dynamic>;
      final list = data['banners'] as List<dynamic>? ?? const [];
      final banners = list
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => {
              'title': (item['title'] ?? _defaultBannerTitle).toString(),
              'subtitle':
                  (item['subtitle'] ?? _defaultBannerSubtitle).toString(),
              'imageUrl': (item['imageUrl'] ?? '').toString(),
              'actionType': (item['actionType'] ?? '').toString(),
              'actionValue': (item['actionValue'] ?? '').toString(),
            },
          )
          .toList();
      if (banners.isNotEmpty) {
        return banners;
      }
    } catch (_) {}
    return [
      {
        'title': _defaultBannerTitle,
        'subtitle': _defaultBannerSubtitle,
        'imageUrl': '',
        'actionType': 'sale',
        'actionValue': 'open-sale',
      },
    ];
  }

  Future<List<Product>> getFeatured() async {
    final items = await _ensureCache();
    try {
      final data =
          await _client.get('${ApiConfig.products}/featured')
              as Map<String, dynamic>;
      final featured = (data['products'] as List<dynamic>? ?? const [])
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList();
      if (featured.isNotEmpty) {
        _cache = List<Product>.from(items)
          ..removeWhere((p) => featured.any((f) => f.id == p.id))
          ..addAll(featured);
        return featured;
      }
    } catch (_) {}

    return items.where((p) => p.isFeatured).toList();
  }

  Future<Product> createProduct(Product draft) async {
    final items = await _ensureCache();
    final normalized = Product(
      id: draft.id.isEmpty
          ? DateTime.now().millisecondsSinceEpoch.toString()
          : draft.id,
      name: draft.name,
      price: draft.price,
      imageUrl: draft.imageUrl,
      categoryId: draft.categoryId,
      description: draft.description,
      stock: draft.stock,
      rating: draft.rating,
      colors: draft.colors,
      sizes: draft.sizes,
      isFeatured: draft.isFeatured,
      isOnSale: draft.isOnSale,
    );

    final payload = {
      ...normalized.toJson(),
      'image': normalized.imageUrl,
    };
    final data = await _client.post(ApiConfig.products, body: payload)
        as Map<String, dynamic>;
    final raw = data['product'];
    final created = raw is Map<String, dynamic>
        ? Product.fromJson(raw)
        : Product.fromJson(data);
    _cache = List<Product>.from(items)..insert(0, created);
    return created;
  }

  Future<Product> updateProduct(Product product) async {
    final items = await _ensureCache();

    final payload = {
      ...product.toJson(),
      'image': product.imageUrl,
    };
    final data = await _client.put(
          '${ApiConfig.products}/${product.id}',
          body: payload,
        )
        as Map<String, dynamic>;
    final raw = data['product'];
    final updated = raw is Map<String, dynamic>
        ? Product.fromJson(raw)
        : Product.fromJson(data);
    _cache = items
        .map((p) => p.id == updated.id ? updated : p)
        .toList(growable: false);
    return updated;
  }

  Future<void> deleteProduct(String id) async {
    final items = await _ensureCache();
    await _client.delete('${ApiConfig.products}/$id');
    _cache = items.where((p) => p.id != id).toList(growable: false);
  }
}
