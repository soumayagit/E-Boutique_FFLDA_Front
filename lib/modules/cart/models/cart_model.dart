class CartVariant {
  final String id;
  final String size;
  final int stock;

  CartVariant({required this.id, required this.size, required this.stock});

  factory CartVariant.fromJson(Map<String, dynamic> json) => CartVariant(
        id:    json['id'],
        size:  json['size'],
        stock: json['stock'] ?? 0,
      );
}

class CartProduct {
  final String id;
  final String name;
  final double price;
  final String? imageUrl;
  final int stock;

  CartProduct({
    required this.id,
    required this.name,
    required this.price,
    this.imageUrl,
    required this.stock,
  });

  factory CartProduct.fromJson(Map<String, dynamic> json) => CartProduct(
        id:       json['id'],
        name:     json['name'],
        price:    double.parse(json['price'].toString()),
        imageUrl: json['imageUrl'],
        stock:    json['stock'] ?? 0,
      );
}

class CartItemModel {
  final String id;
  final int quantity;
  final CartProduct product;
  final CartVariant? variant;
  final double subtotal;

  CartItemModel({
    required this.id,
    required this.quantity,
    required this.product,
    this.variant,
    required this.subtotal,
  });

  factory CartItemModel.fromJson(Map<String, dynamic> json) => CartItemModel(
        id:       json['id'],
        quantity: json['quantity'],
        product:  CartProduct.fromJson(json['product']),
        variant:  json['variant'] != null
            ? CartVariant.fromJson(json['variant'])
            : null,
        subtotal: double.parse(json['subtotal'].toString()),
      );
}

class CartModel {
  final String id;
  final int itemCount;
  final List<CartItemModel> items;
  final double total;
  final double shippingCost;
  final double totalWithShipping;

  CartModel({
    required this.id,
    required this.itemCount,
    required this.items,
    required this.total,
    required this.shippingCost,
    required this.totalWithShipping,
  });

  factory CartModel.fromJson(Map<String, dynamic> json) => CartModel(
        id:                json['id'],
        itemCount:         json['itemCount'] ?? 0,
        items:             (json['items'] as List<dynamic>? ?? [])
            .map((i) => CartItemModel.fromJson(i))
            .toList(),
        total:             double.parse(json['total'].toString()),
        shippingCost:      double.parse(json['shippingCost'].toString()),
        totalWithShipping: double.parse(json['totalWithShipping'].toString()),
      );
}