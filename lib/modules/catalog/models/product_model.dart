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
  final String? categoryName;
  final DateTime createdAt;
  final double averageRating;
  final int reviewCount;
  final List<ProductVariant> variants;
  final double? largeur;
  final double? longueur;
  final double? epaisseur;

  ProductModel({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.stock,
    this.imageUrl,
    required this.isActive,
    required this.categoryId,
    this.categoryName,
    required this.createdAt,
    this.averageRating = 0.0,
    this.reviewCount = 0,
    this.variants = const [],
    this.largeur,
    this.longueur,
    this.epaisseur,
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
        categoryName: json['category']?['name'] ?? json['categoryName'],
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
        largeur:   json['largeur'] != null
            ? double.parse(json['largeur'].toString())
            : null,
        longueur:  json['longueur'] != null
            ? double.parse(json['longueur'].toString())
            : null,
        epaisseur: json['epaisseur'] != null
            ? double.parse(json['epaisseur'].toString())
            : null,
      );

  bool get hasDimensions =>
      largeur != null && longueur != null && epaisseur != null;

  String get largeurDisplay =>
      largeur != null ? '${(largeur! / 100).toStringAsFixed(2)} m' : '—';

  String get longueurDisplay =>
      longueur != null ? '${(longueur! / 100).toStringAsFixed(2)} m' : '—';

  String get epaisseurDisplay =>
      epaisseur != null ? '${epaisseur!.toStringAsFixed(1)} cm' : '—';
}