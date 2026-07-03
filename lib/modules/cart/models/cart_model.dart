class ProductInCart {
  final String id;
  final String name;
  final double price;
  final String? imageUrl;
  final int stock;

  ProductInCart({
    required this.id,
    required this.name,
    required this.price,
    this.imageUrl,
    required this.stock,
  });

  factory ProductInCart.fromJson(Map<String, dynamic> json) {
    return ProductInCart(
      id:       json['id'] as String,
      name:     json['name'] as String,
      price:    (json['price'] as num).toDouble(),
      imageUrl: json['imageUrl'] as String?,
      stock:    json['stock'] as int? ?? 0,
    );
  }
}

class VariantInCart {
  final String id;
  final String size;
  final int stock;

  VariantInCart({
    required this.id,
    required this.size,
    required this.stock,
  });

  factory VariantInCart.fromJson(Map<String, dynamic> json) {
    return VariantInCart(
      id:    json['id'] as String,
      size:  json['size'] as String,
      stock: json['stock'] as int? ?? 0,
    );
  }
}

class CartItemModel {
  final String id;
  final int quantity;
  final ProductInCart product;
  final VariantInCart? variant;
  final double subtotal;

  // ── US338 : dimensions tapis sur-mesure ─────────────────────────
  final double? longueur;
  final double? largeur;
  final double? epaisseur;
  final String? planFileUrl;

  CartItemModel({
    required this.id,
    required this.quantity,
    required this.product,
    this.variant,
    required this.subtotal,
    this.longueur,
    this.largeur,
    this.epaisseur,
    this.planFileUrl,
  });

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    return CartItemModel(
      id:       json['id'] as String,
      quantity: json['quantity'] as int,
      product:  ProductInCart.fromJson(json['product']),
      variant:  json['variant'] != null
          ? VariantInCart.fromJson(json['variant'])
          : null,
      subtotal: (json['subtotal'] as num).toDouble(),
      longueur:    (json['longueur']  as num?)?.toDouble(),
      largeur:     (json['largeur']   as num?)?.toDouble(),
      epaisseur:   (json['epaisseur'] as num?)?.toDouble(),
      planFileUrl: json['planFileUrl'] as String?,
    );
  }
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

  factory CartModel.fromJson(Map<String, dynamic> json) {
    return CartModel(
      id:        json['id'] as String,
      itemCount: json['itemCount'] as int? ?? 0,
      items: (json['items'] as List<dynamic>? ?? [])
          .map((i) => CartItemModel.fromJson(i as Map<String, dynamic>))
          .toList(),
      total:             (json['total'] as num).toDouble(),
      shippingCost:      (json['shippingCost'] as num).toDouble(),
      totalWithShipping: (json['totalWithShipping'] as num).toDouble(),
    );
  }
}