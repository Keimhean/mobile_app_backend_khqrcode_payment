class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.categoryId,
    this.description = '',
    this.stock = 0,
    this.rating = 0,
    this.colors = const [],
    this.sizes = const [],
    this.isFeatured = false,
    this.isOnSale = false,
  });

  final String id;
  final String name;
  final double price;
  final String imageUrl;
  final String categoryId;
  final String description;
  final int stock;
  final double rating;
  final List<String> colors;
  final List<String> sizes;
  final bool isFeatured;
  final bool isOnSale;

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawStock = json['stock'];
    return Product(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: json['name'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      imageUrl: (json['imageUrl'] ?? json['image'] ?? '').toString(),
      categoryId: (json['categoryId'] ?? json['category'] ?? 'c1').toString(),
      description: json['description'] as String? ?? '',
      stock: rawStock is num ? rawStock.toInt() : int.tryParse('$rawStock') ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      colors:
          (json['colors'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      sizes:
          (json['sizes'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      isFeatured: json['isFeatured'] as bool? ?? false,
      isOnSale: json['isOnSale'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'price': price,
    'imageUrl': imageUrl,
    'categoryId': categoryId,
    'description': description,
    'stock': stock,
    'rating': rating,
    'colors': colors,
    'sizes': sizes,
    'isFeatured': isFeatured,
    'isOnSale': isOnSale,
  };
}

class Category {
  const Category({required this.id, required this.name, this.imageUrl});

  final String id;
  final String name;
  final String? imageUrl;

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: json['id'].toString(),
    name: json['name'] as String? ?? '',
    imageUrl: json['imageUrl'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'imageUrl': imageUrl,
  };
}
