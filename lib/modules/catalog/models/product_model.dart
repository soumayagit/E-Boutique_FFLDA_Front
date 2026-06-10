class ProductModel {
  final String id;
  final String name;
  final String? description;
  final double price;
  final int stock;
  final String? imageUrl;
  final bool isActive;
  final String categoryId;
  final DateTime createdAt;

  ProductModel({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.stock,
    this.imageUrl,
    required this.isActive,
    required this.categoryId,
    required this.createdAt,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) => ProductModel(
        id: json['id'],
        name: json['name'],
        description: json['description'],
        price: double.parse(json['price'].toString()),
        stock: json['stock'],
        imageUrl: json['imageUrl'],
        isActive: json['isActive'],
        categoryId: json['categoryId'],
        createdAt: DateTime.parse(json['createdAt']),
      );
}