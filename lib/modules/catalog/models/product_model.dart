class ProductVariant {
  final String id;
  final String size;
  final int stock;

  ProductVariant({
    required this.id,
    required this.size,
    required this.stock,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) => ProductVariant(
        id:    json['id'],
        size:  json['size'],
        stock: json['stock'] ?? 0,
      );
}

class ProductModel {
  final String id;
  final String name;
  final String? description;
  final double price;
  final int stock;
  final String? imageUrl;
  final bool isActive;
  final String categoryId;
  final String? categoryName; // ← ajouté
  final DateTime createdAt;
  final double averageRating;
  final int reviewCount;
  final List<ProductVariant> variants;

  ProductModel({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.stock,
    this.imageUrl,
    required this.isActive,
    required this.categoryId,
    this.categoryName, // ← ajouté
    required this.createdAt,
    this.averageRating = 0.0,
    this.reviewCount = 0,
    this.variants = const [],
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) => ProductModel(
        id:           json['id'],
        name:         json['name'],
        description:  json['description'],
        price:        double.parse(json['price'].toString()),
        stock:        json['stock'],
        imageUrl:     json['imageUrl'],
        isActive:     json['isActive'],
        categoryId:   json['categoryId'],
        categoryName: json['category']?['name'] ?? json['categoryName'], // ← ajouté
        createdAt:    DateTime.parse(json['createdAt']),
        averageRating: json['averageRating'] != null
            ? double.parse(json['averageRating'].toString())
            : 0.0,
        reviewCount: json['reviewCount'] != null
            ? int.parse(json['reviewCount'].toString())
            : 0,
        variants: (json['variants'] as List<dynamic>? ?? [])
            .map((v) => ProductVariant.fromJson(v))
            .toList(),
      );
}