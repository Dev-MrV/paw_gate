class Product {
  final String id;
  final String name;
  final String brand;
  final double price;
  final String description;
  final String category;
  final String image;
  final double rating;
  final int reviewCount;
  final int stock;        // quantity in stock (>0 = in stock)
  final bool inStock;
  final int discount;     // percentage e.g. 15 = 15% off
  final String? info;
  final String? shopUrl;  // legacy single link kept for backward-compat
  final String? amazonUrl;
  final String? flipkartUrl;

  const Product({
    required this.id,
    required this.name,
    this.brand = '',
    required this.price,
    required this.description,
    required this.category,
    required this.image,
    required this.rating,
    this.reviewCount = 0,
    this.stock = 10,
    this.inStock = true,
    this.discount = 0,
    this.info,
    this.shopUrl,
    this.amazonUrl,
    this.flipkartUrl,
  });

  double get discountedPrice =>
      discount > 0 ? price * (1 - discount / 100) : price;

  double get originalPrice => price;

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      brand: (json['brand'] as String?) ?? '',
      price: (json['price'] as num).toDouble(),
      description: json['description'] as String,
      category: json['category'] as String,
      image: (json['imageUrl'] as String?) ?? (json['image'] as String? ?? ''),
      rating: (json['rating'] as num).toDouble(),
      reviewCount: (json['reviews'] as int?) ?? (json['reviewCount'] as int? ?? 0),
      stock: json['stock'] is bool ? (json['stock'] == true ? 10 : 0) : (json['stock'] as int? ?? 10),
      inStock: json['stock'] is bool ? json['stock'] as bool : ((json['stock'] as int? ?? 1) > 0),
      discount: (json['discount'] as int?) ?? 0,
      info: json['info'] as String?,
      shopUrl: json['shopUrl'] as String?,
      amazonUrl: json['amazonUrl'] as String?,
      flipkartUrl: json['flipkartUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'brand': brand,
      'price': price,
      'description': description,
      'category': category,
      'image': image,
      'rating': rating,
      'reviewCount': reviewCount,
      'stock': stock,
      'inStock': inStock,
      'discount': discount,
      'info': info,
      'shopUrl': shopUrl,
      'amazonUrl': amazonUrl,
      'flipkartUrl': flipkartUrl,
    };
  }
}
