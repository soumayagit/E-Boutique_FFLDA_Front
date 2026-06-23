class OrderModel {
  final String id;
  final String status;
  final String paymentStatus;
  final String paymentMethod;
  final double total;
  final double shippingCost;
  final DateTime createdAt;
  final List<OrderItemModel> items;
  final OrderAddress address;
  final String? customerName;

  OrderModel({
    required this.id,
    required this.status,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.total,
    required this.shippingCost,
    required this.createdAt,
    required this.items,
    required this.address,
    this.customerName,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) => OrderModel(
        id:            json['id'],
        status:        json['status'],
        paymentStatus: json['paymentStatus'] ?? 'PENDING',
        paymentMethod: json['paymentMethod'] ?? 'card',
        total:         double.parse(json['total'].toString()),
        shippingCost:  double.parse(json['shippingCost'].toString()),
        createdAt:     DateTime.parse(json['createdAt']),
        items:         (json['items'] as List<dynamic>? ?? [])
            .map((i) => OrderItemModel.fromJson(i))
            .toList(),
        address:      OrderAddress.fromJson(json['address'] ?? {}),
        customerName: json['user'] != null
            ? '${json['user']['firstName']} ${json['user']['lastName']}'
            : null,
      );
}

class OrderItemModel {
  final String id;
  final String productName;
  final String? size;
  final double price;
  final int quantity;
  final double subtotal;

  OrderItemModel({
    required this.id,
    required this.productName,
    this.size,
    required this.price,
    required this.quantity,
    required this.subtotal,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) => OrderItemModel(
        id:          json['id'],
        productName: json['productName'],
        size:        json['size'],
        price:       double.parse(json['price'].toString()),
        quantity:    json['quantity'],
        subtotal:    double.parse(json['subtotal'].toString()),
      );
}

class OrderAddress {
  final String firstName;
  final String lastName;
  final String address;
  final String city;
  final String postalCode;
  final String? phone;

  OrderAddress({
    required this.firstName,
    required this.lastName,
    required this.address,
    required this.city,
    required this.postalCode,
    this.phone,
  });

  factory OrderAddress.fromJson(Map<String, dynamic> json) => OrderAddress(
        firstName:  json['firstName'] ?? '',
        lastName:   json['lastName'] ?? '',
        address:    json['address'] ?? '',
        city:       json['city'] ?? '',
        postalCode: json['postalCode'] ?? '',
        phone:      json['phone'],
      );
}